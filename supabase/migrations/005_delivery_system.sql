-- =============================================================
-- Home Food Marketplace - Delivery partner system (Phase 5)
-- Run this after 001_initial_schema.sql, 002_seed.sql,
-- 003_orders_checkout.sql and 004_seller_dashboard.sql.
-- =============================================================

-- =============================================================
-- RLS adjustments
--
-- 1. order_items: delivery partners must read the items of orders
--    they are assigned to (their own deliveries). The order detail
--    screen loads `orders(*, order_items(*))`.
-- 2. addresses: a delivery partner needs the drop address of an
--    assigned order. Only the address used by that order is exposed.
-- =============================================================

drop policy if exists "order items visible with their order" on public.order_items;

create policy "order items visible with their order"
  on public.order_items for select
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id
        and (
          o.customer_id = auth.uid()
          or public.is_admin()
          or public.user_is_order_seller(order_id)
          or public.user_is_assigned_delivery_partner(order_id)
        )
    )
  );

create policy "delivery partners read drop address of assigned orders"
  on public.addresses for select
  using (
    exists (
      select 1
      from public.delivery_assignments da
      join public.delivery_partners dp on dp.id = da.delivery_partner_id
      join public.orders o on o.id = da.order_id
      where o.address_id = addresses.id and dp.profile_id = auth.uid()
    )
  );

-- =============================================================
-- delivery_available_orders: the "open pool" a delivery partner
-- sees while online. Only DELIVERY orders that are READY and not
-- yet claimed. Runs as definer so the pool logic lives server-side.
-- =============================================================

create or replace function public.delivery_available_orders()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_partner_id uuid;
  v_result     jsonb := '[]'::jsonb;
  r            record;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not public.is_delivery_partner() then
    raise exception 'Permission denied';
  end if;

  select id into v_partner_id
  from public.delivery_partners
  where profile_id = auth.uid();

  if v_partner_id is null then
    raise exception 'Complete your delivery profile first';
  end if;

  for r in
    select o.id, o.order_number, o.subtotal, o.delivery_fee, o.total,
           o.created_at,
           s.shop_name, s.city, s.lat, s.lng,
           coalesce(jsonb_agg(
             jsonb_build_object(
               'food_id', oi.food_id,
               'name',    oi.food_name,
               'price',   oi.price,
               'quantity',oi.quantity
             ) order by oi.created_at
           ) filter (where oi.id is not null), '[]'::jsonb) as items
    from public.orders o
    join public.sellers s on s.id = o.seller_id
    left join public.order_items oi on oi.order_id = o.id
    where o.order_type = 'DELIVERY'
      and o.status = 'READY'
      and not exists (
        select 1 from public.delivery_assignments da
        where da.order_id = o.id
      )
    group by o.id, s.shop_name, s.city, s.lat, s.lng
    order by o.created_at asc
  loop
    v_result := v_result || jsonb_build_object(
      'order_id',     r.id,
      'order_number', r.order_number,
      'subtotal',     r.subtotal,
      'delivery_fee', r.delivery_fee,
      'total',        r.total,
      'created_at',   r.created_at,
      'shop_name',    r.shop_name,
      'city',         r.city,
      'pickup_lat',   r.lat,
      'pickup_lng',   r.lng,
      'items',        r.items
    );
  end loop;

  return v_result;
end;
$$;

-- =============================================================
-- delivery_claim_order: a partner (online, with a delivery profile)
-- claims a READY DELIVERY order. The order row is locked so two
-- partners can never claim the same order. Returns the assignment id.
-- =============================================================

create or replace function public.delivery_claim_order(p_order_id uuid)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_partner_id   uuid;
  v_is_online    boolean;
  v_order_status public.order_status;
  v_order_type   public.order_type;
  v_order_fee    numeric;
  v_address_id   uuid;
  v_seller_lat   double precision;
  v_seller_lng   double precision;
  v_addr_lat     double precision;
  v_addr_lng     double precision;
  v_dist         double precision;
  v_assignment   uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not public.is_delivery_partner() then
    raise exception 'Permission denied';
  end if;

  select id, is_online into v_partner_id, v_is_online
  from public.delivery_partners
  where profile_id = auth.uid();

  if v_partner_id is null then
    raise exception 'Complete your delivery profile first';
  end if;
  if not v_is_online then
    raise exception 'Go online to accept deliveries';
  end if;

  select status, order_type, delivery_fee, address_id
    into v_order_status, v_order_type, v_order_fee, v_address_id
  from public.orders
  where id = p_order_id
  for update; -- serialise claims on this order

  if v_order_status is null then
    raise exception 'Order not found';
  end if;
  if v_order_status <> 'READY' or v_order_type <> 'DELIVERY' then
    raise exception 'This order is not available for delivery';
  end if;
  if exists (select 1 from public.delivery_assignments where order_id = p_order_id) then
    raise exception 'This order has already been claimed';
  end if;

  select s.lat, s.lng into v_seller_lat, v_seller_lng
  from public.sellers s
  where s.id = (select seller_id from public.orders where id = p_order_id);

  select a.lat, a.lng into v_addr_lat, v_addr_lng
  from public.addresses a where a.id = v_address_id;

  if v_seller_lat is not null and v_seller_lng is not null
     and v_addr_lat is not null and v_addr_lng is not null then
    v_dist := public.haversine_km(v_seller_lat, v_seller_lng, v_addr_lat, v_addr_lng);
  end if;

  insert into public.delivery_assignments (
    order_id, delivery_partner_id, status,
    pickup_lat, pickup_lng, drop_lat, drop_lng,
    distance_km, delivery_fee, accepted_at
  ) values (
    p_order_id, v_partner_id, 'ASSIGNED',
    v_seller_lat, v_seller_lng, v_addr_lat, v_addr_lng,
    round(v_dist, 2), v_order_fee, now()
  )
  returning id into v_assignment;

  return v_assignment;
end;
$$;

-- =============================================================
-- delivery_pickup / delivery_start / delivery_complete:
-- the partner drives the delivery forward. Each step validates
-- ownership and the current state, then records a delivery_status
-- snapshot for live tracking. Completing a COD order records the
-- cash collection as SUCCESS.
-- =============================================================

create or replace function public.delivery_pickup(p_assignment_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_partner  uuid;
  v_a_status public.delivery_flow_status;
  v_order_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select dp.id, da.status, da.order_id into v_partner, v_a_status, v_order_id
  from public.delivery_assignments da
  join public.delivery_partners dp on dp.id = da.delivery_partner_id
  where da.id = p_assignment_id;

  if v_partner is null then
    raise exception 'Assignment not found';
  end if;
  if v_partner <> (select id from public.delivery_partners where profile_id = auth.uid()) then
    raise exception 'Permission denied';
  end if;
  if v_a_status <> 'ASSIGNED' then
    raise exception 'Invalid status transition';
  end if;

  update public.delivery_assignments
  set status = 'PICKED_UP', picked_up_at = now()
  where id = p_assignment_id;

  update public.orders
  set status = 'PICKED_UP'
  where id = v_order_id and status = 'READY';

  insert into public.delivery_status (delivery_assignment_id, status)
  values (p_assignment_id, 'PICKED_UP');
end;
$$;

create or replace function public.delivery_start(p_assignment_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_partner  uuid;
  v_a_status public.delivery_flow_status;
  v_order_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select dp.id, da.status, da.order_id into v_partner, v_a_status, v_order_id
  from public.delivery_assignments da
  join public.delivery_partners dp on dp.id = da.delivery_partner_id
  where da.id = p_assignment_id;

  if v_partner is null then
    raise exception 'Assignment not found';
  end if;
  if v_partner <> (select id from public.delivery_partners where profile_id = auth.uid()) then
    raise exception 'Permission denied';
  end if;
  if v_a_status <> 'PICKED_UP' then
    raise exception 'Invalid status transition';
  end if;

  update public.delivery_assignments
  set status = 'OUT_FOR_DELIVERY'
  where id = p_assignment_id;

  update public.orders
  set status = 'OUT_FOR_DELIVERY'
  where id = v_order_id and status = 'PICKED_UP';

  insert into public.delivery_status (delivery_assignment_id, status)
  values (p_assignment_id, 'OUT_FOR_DELIVERY');
end;
$$;

create or replace function public.delivery_complete(p_assignment_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_partner    uuid;
  v_a_status   public.delivery_flow_status;
  v_order_id   uuid;
  v_pay_status public.payment_status;
  v_pay_method public.payment_method;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select dp.id, da.status, da.order_id into v_partner, v_a_status, v_order_id
  from public.delivery_assignments da
  join public.delivery_partners dp on dp.id = da.delivery_partner_id
  where da.id = p_assignment_id;

  if v_partner is null then
    raise exception 'Assignment not found';
  end if;
  if v_partner <> (select id from public.delivery_partners where profile_id = auth.uid()) then
    raise exception 'Permission denied';
  end if;
  if v_a_status <> 'OUT_FOR_DELIVERY' then
    raise exception 'Invalid status transition';
  end if;

  update public.delivery_assignments
  set status = 'DELIVERED', delivered_at = now()
  where id = p_assignment_id;

  update public.orders
  set status = 'DELIVERED', delivered_at = now()
  where id = v_order_id and status = 'OUT_FOR_DELIVERY';

  -- Cash on delivery: the cash has now been collected.
  select payment_status, payment_method into v_pay_status, v_pay_method
  from public.orders where id = v_order_id;

  if v_pay_status = 'CASH_ON_DELIVERY' or v_pay_method = 'CASH_ON_DELIVERY' then
    update public.payments set status = 'SUCCESS'
    where order_id = v_order_id;
    update public.orders set payment_status = 'SUCCESS'
    where id = v_order_id;
  end if;

  insert into public.delivery_status (delivery_assignment_id, status)
  values (p_assignment_id, 'DELIVERED');
end;
$$;

-- =============================================================
-- delivery_release: before pickup, a partner can release an order
-- back to the pool. The assignment row is removed so the order can
-- be claimed again (order_id is unique in delivery_assignments).
-- =============================================================

create or replace function public.delivery_release(p_assignment_id uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_partner  uuid;
  v_a_status public.delivery_flow_status;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select dp.id, da.status into v_partner, v_a_status
  from public.delivery_assignments da
  join public.delivery_partners dp on dp.id = da.delivery_partner_id
  where da.id = p_assignment_id;

  if v_partner is null then
    raise exception 'Assignment not found';
  end if;
  if v_partner <> (select id from public.delivery_partners where profile_id = auth.uid()) then
    raise exception 'Permission denied';
  end if;
  if v_a_status <> 'ASSIGNED' then
    raise exception 'This delivery cannot be released';
  end if;

  delete from public.delivery_assignments where id = p_assignment_id;
end;
$$;

-- =============================================================
-- delivery_partner_earnings: derived numbers for the partner's
-- profile. Always computed from real delivered assignments.
-- =============================================================

create or replace function public.delivery_partner_earnings()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_partner_id uuid;
  v_completed  integer := 0;
  v_earned     numeric := 0;
  v_trips      integer := 0;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select id into v_partner_id
  from public.delivery_partners
  where profile_id = auth.uid();

  if v_partner_id is not null then
    select count(*) into v_completed
    from public.delivery_assignments
    where delivery_partner_id = v_partner_id and status = 'DELIVERED';

    select coalesce(sum(delivery_fee), 0) into v_earned
    from public.delivery_assignments
    where delivery_partner_id = v_partner_id and status = 'DELIVERED';

    select count(*) into v_trips
    from public.delivery_assignments
    where delivery_partner_id = v_partner_id;
  end if;

  return jsonb_build_object(
    'completed_count', v_completed,
    'total_earned',    v_earned,
    'total_trips',     v_trips
  );
end;
$$;

grant execute on function public.delivery_available_orders() to authenticated;
grant execute on function public.delivery_claim_order(uuid) to authenticated;
grant execute on function public.delivery_pickup(uuid) to authenticated;
grant execute on function public.delivery_start(uuid) to authenticated;
grant execute on function public.delivery_complete(uuid) to authenticated;
grant execute on function public.delivery_release(uuid) to authenticated;
grant execute on function public.delivery_partner_earnings() to authenticated;
