-- =============================================================
-- Home Food Marketplace - Orders & checkout (Phase 3)
-- Run this after 001_initial_schema.sql and 002_seed.sql.
-- =============================================================

-- ---------- Distance helper ----------

create or replace function public.haversine_km(
  lat1 double precision,
  lng1 double precision,
  lat2 double precision,
  lng2 double precision
) returns double precision
language sql
immutable
as $$
  select 6371 * 2 * asin(sqrt(
    power(sin(radians(lat2 - lat1) / 2), 2)
    + cos(radians(lat1)) * cos(radians(lat2)) * power(sin(radians(lng2 - lng1) / 2), 2)
  ));
$$;

-- =============================================================
-- preview_order: validates the cart and recalculates every amount
-- server-side. Read-only: never writes. create_order reuses it.
-- =============================================================

create or replace function public.preview_order(
  p_cart_id      uuid,
  p_address_id   uuid default null,
  p_order_type   public.order_type default 'PICKUP',
  p_coupon_code  text default null
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile_id    uuid;
  v_seller_id     uuid;
  v_subtotal      numeric := 0;
  v_delivery_fee  numeric := 0;
  v_discount      numeric := 0;
  v_total         numeric;
  v_coupon_id     uuid;
  v_base_fee      numeric := 20;
  v_per_km        numeric := 0;
  v_dist          double precision;
  v_items         jsonb := '[]'::jsonb;
  v_seller_lat    double precision;
  v_seller_lng    double precision;
  v_addr_lat      double precision;
  v_addr_lng      double precision;
  v_used_count    integer;
  r               record;
  c               record;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select profile_id into v_profile_id
  from public.carts
  where id = p_cart_id;

  if v_profile_id is null or v_profile_id <> auth.uid() then
    raise exception 'Cart not found';
  end if;

  -- Delivery fee settings come from app_settings (server-owned).
  select (value->>'value')::numeric into v_base_fee
  from public.app_settings where key = 'delivery_base_fee';
  v_base_fee := coalesce(v_base_fee, 20);

  select (value->>'value')::numeric into v_per_km
  from public.app_settings where key = 'delivery_fee_per_km';
  v_per_km := coalesce(v_per_km, 0);

  -- Validate every item; prices are read from the DB, never the client.
  for r in
    select f.id as food_id, f.name, f.price, f.is_available,
           f.available_quantity, f.delivery_available, f.pickup_available,
           f.seller_id, ci.quantity
    from public.cart_items ci
    join public.foods f on f.id = ci.food_id
    where ci.cart_id = p_cart_id
    order by ci.created_at
  loop
    if v_seller_id is null then
      v_seller_id := r.seller_id;
    elsif v_seller_id <> r.seller_id then
      raise exception 'Cart contains items from different sellers. Please order from one seller at a time.';
    end if;

    if not r.is_available then
      raise exception 'Dish "%" is no longer available.', r.name;
    end if;
    if r.available_quantity < r.quantity then
      raise exception 'Only % left of "%". Please reduce the quantity.', r.available_quantity, r.name;
    end if;
    if p_order_type = 'DELIVERY' and not r.delivery_available then
      raise exception '"%" does not offer delivery.', r.name;
    end if;
    if p_order_type = 'PICKUP' and not r.pickup_available then
      raise exception '"%" is not available for pickup.', r.name;
    end if;

    v_subtotal := v_subtotal + (r.price * r.quantity);
    v_items := v_items || jsonb_build_object(
      'food_id', r.food_id,
      'name', r.name,
      'price', r.price,
      'quantity', r.quantity
    );
  end loop;

  if v_subtotal = 0 then
    raise exception 'Cart is empty';
  end if;

  -- Delivery fee: base + per-km when we can compute distance.
  if p_order_type = 'DELIVERY' and p_address_id is not null then
    v_delivery_fee := v_base_fee;
    if v_per_km > 0 then
      select s.lat, s.lng into v_seller_lat, v_seller_lng
      from public.sellers s where s.id = v_seller_id;
      select a.lat, a.lng into v_addr_lat, v_addr_lng
      from public.addresses a where a.id = p_address_id;
      if v_seller_lat is not null and v_seller_lng is not null
         and v_addr_lat is not null and v_addr_lng is not null then
        v_dist := public.haversine_km(v_seller_lat, v_seller_lng, v_addr_lat, v_addr_lng);
        v_delivery_fee := v_base_fee + (v_per_km * ceil(greatest(v_dist, 0.5)));
      end if;
    end if;
  end if;

  -- Coupon validation (row lock prevents races on used_count).
  if p_coupon_code is not null and trim(p_coupon_code) <> '' then
    select c.id, c.type, c.value, c.min_order_value, c.max_discount,
           c.starts_at, c.expires_at, c.usage_limit, c.used_count,
           c.per_user_limit, c.seller_id
      into c
    from public.coupons c
    where c.code = upper(trim(p_coupon_code)) and c.is_active
    for update;

    if c.id is null then
      raise exception 'Invalid coupon code';
    end if;
    if c.starts_at is not null and now() < c.starts_at then
      raise exception 'Coupon is not active yet';
    end if;
    if c.expires_at is not null and now() > c.expires_at then
      raise exception 'Coupon has expired';
    end if;
    if v_subtotal < c.min_order_value then
      raise exception 'Minimum order value of ₹% required for this coupon.', c.min_order_value;
    end if;
    if c.usage_limit is not null and c.used_count >= c.usage_limit then
      raise exception 'Coupon usage limit has been reached';
    end if;
    if c.seller_id is not null and c.seller_id <> v_seller_id then
      raise exception 'Coupon is not valid for this seller';
    end if;

    select count(*) into v_used_count
    from public.coupon_usage
    where coupon_id = c.id and profile_id = auth.uid();
    if c.per_user_limit > 0 and v_used_count >= c.per_user_limit then
      raise exception 'You have already used this coupon';
    end if;

    if c.type = 'PERCENT' then
      v_discount := v_subtotal * c.value / 100;
    else
      v_discount := c.value;
    end if;
    if c.max_discount is not null then
      v_discount := least(v_discount, c.max_discount);
    end if;
    v_discount := greatest(least(v_discount, v_subtotal), 0);
    v_coupon_id := c.id;
  end if;

  v_total := v_subtotal + v_delivery_fee - v_discount;

  return jsonb_build_object(
    'subtotal',      v_subtotal,
    'delivery_fee',  v_delivery_fee,
    'discount',      v_discount,
    'total',         v_total,
    'coupon_id',     v_coupon_id,
    'seller_id',     v_seller_id,
    'items',         v_items
  );
end;
$$;

-- =============================================================
-- create_order: validates via preview_order, then writes the
-- order, snapshots items, decrements stock and clears the cart.
-- =============================================================

create or replace function public.create_order(
  p_cart_id        uuid,
  p_address_id     uuid default null,
  p_order_type     public.order_type default 'PICKUP',
  p_payment_method public.payment_method default 'UPI',
  p_coupon_code    text default null,
  p_scheduled_at   timestamptz default null
) returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_preview       jsonb;
  v_subtotal      numeric;
  v_delivery_fee  numeric;
  v_discount      numeric;
  v_total         numeric;
  v_seller_id     uuid;
  v_coupon_id     uuid;
  v_items         jsonb;
  v_order_id      uuid;
  v_payment_id    uuid;
  v_order_number  text;
  v_pay_status    public.payment_status;
  r               record;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  -- All validation and pricing happens in preview_order.
  v_preview := public.preview_order(p_cart_id, p_address_id, p_order_type, p_coupon_code);
  v_subtotal     := (v_preview->>'subtotal')::numeric;
  v_delivery_fee := (v_preview->>'delivery_fee')::numeric;
  v_discount     := (v_preview->>'discount')::numeric;
  v_total        := (v_preview->>'total')::numeric;
  v_seller_id    := (v_preview->>'seller_id')::uuid;
  v_coupon_id    := (v_preview->>'coupon_id')::uuid;
  v_items        := v_preview->'items';

  v_order_number := 'HF' || to_char(now(), 'YYMMDD') || '-'
                    || lpad((floor(random() * 899999) + 100000)::int::text, 6, '0');

  insert into public.orders (
    order_number, customer_id, seller_id, address_id, order_type,
    payment_method, subtotal, delivery_fee, discount, coupon_id, total, scheduled_at
  ) values (
    v_order_number, auth.uid(), v_seller_id, p_address_id, p_order_type,
    p_payment_method, v_subtotal, v_delivery_fee, v_discount, v_coupon_id, v_total, p_scheduled_at
  )
  returning id into v_order_id;

  -- Snapshot items and decrement stock (already quantity-checked in preview).
  for r in
    select (item->>'food_id')::uuid as food_id,
           item->>'name'            as name,
           (item->>'price')::numeric as price,
           (item->>'quantity')::int  as quantity
    from jsonb_array_elements(v_items) as t(item)
  loop
    insert into public.order_items (order_id, food_id, food_name, price, quantity)
    values (v_order_id, r.food_id, r.name, r.price, r.quantity);

    update public.foods
    set available_quantity = available_quantity - r.quantity
    where id = r.food_id;
  end loop;

  -- Record coupon usage.
  if v_coupon_id is not null then
    update public.coupons
    set used_count = used_count + 1
    where id = v_coupon_id;

    insert into public.coupon_usage (coupon_id, order_id, profile_id, discount_amount)
    values (v_coupon_id, v_order_id, auth.uid(), v_discount);
  end if;

  v_pay_status := case
    when p_payment_method = 'CASH_ON_DELIVERY' then 'CASH_ON_DELIVERY'::public.payment_status
    else 'PENDING'::public.payment_status
  end;

  insert into public.payments (order_id, amount, method, status)
  values (v_order_id, v_total, p_payment_method, v_pay_status)
  returning id into v_payment_id;

  -- Clear the cart (items were already consumed into the order).
  delete from public.cart_items where cart_id = p_cart_id;

  return jsonb_build_object(
    'order_id',       v_order_id,
    'order_number',   v_order_number,
    'payment_id',     v_payment_id,
    'payment_status', v_pay_status,
    'subtotal',       v_subtotal,
    'delivery_fee',   v_delivery_fee,
    'discount',       v_discount,
    'total',          v_total
  );
end;
$$;

-- =============================================================
-- cancel_order: customers can cancel only while the order is still
-- in PLACED status. Stock is restored; paid orders are queued for
-- refund (REFUND_PENDING) and a refund row is created.
-- =============================================================

create or replace function public.cancel_order(
  p_order_id uuid,
  p_reason   text default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_customer_id  uuid;
  v_status       public.order_status;
  v_pay_status   public.payment_status;
  v_total        numeric;
  v_payment_id   uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select customer_id, status, payment_status, total
    into v_customer_id, v_status, v_pay_status, v_total
  from public.orders
  where id = p_order_id;

  if v_customer_id is null then
    raise exception 'Order not found';
  end if;
  if v_customer_id <> auth.uid() then
    raise exception 'Permission denied';
  end if;
  if v_status <> 'PLACED' then
    raise exception 'Only newly placed orders can be cancelled';
  end if;

  -- Give stock back.
  update public.foods f
  set available_quantity = f.available_quantity + oi.quantity
  from public.order_items oi
  where oi.food_id = f.id and oi.order_id = p_order_id;

  if v_pay_status = 'SUCCESS' then
    update public.orders
    set status = 'CANCELLED', payment_status = 'REFUND_PENDING',
        cancellation_reason = p_reason, cancelled_by = auth.uid()
    where id = p_order_id;

    select id into v_payment_id from public.payments where order_id = p_order_id limit 1;
    insert into public.refunds (payment_id, order_id, amount, status, reason)
    values (v_payment_id, p_order_id, v_total, 'PENDING', coalesce(p_reason, 'Customer cancelled'));
  else
    update public.orders
    set status = 'CANCELLED', payment_status = 'CANCELLED',
        cancellation_reason = p_reason, cancelled_by = auth.uid()
    where id = p_order_id;

    update public.payments set status = 'CANCELLED' where order_id = p_order_id;
  end if;
end;
$$;

grant execute on function public.preview_order(uuid, uuid, public.order_type, text) to authenticated;
grant execute on function public.create_order(uuid, uuid, public.order_type, public.payment_method, text, timestamptz) to authenticated;
grant execute on function public.cancel_order(uuid, text) to authenticated;

-- =============================================================
-- set_default_address: makes one address the user's only default.
-- =============================================================

create or replace function public.set_default_address(p_address_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  if not exists (
    select 1 from public.addresses
    where id = p_address_id and profile_id = auth.uid()
  ) then
    raise exception 'Address not found';
  end if;

  update public.addresses
  set is_default = (id = p_address_id)
  where profile_id = auth.uid();
end;
$$;

grant execute on function public.set_default_address(uuid) to authenticated;
