-- =============================================================
-- Home Food Marketplace - Seller dashboard (Phase 4)
-- Run this after 001_initial_schema.sql, 002_seed.sql, 003_orders_checkout.sql.
-- =============================================================

-- ---------------------------------------------------------------------------
-- Fix: sellers must be able to read the items of their own orders.
-- The Phase 1 policy only allowed the customer / admin to read order_items.
-- ---------------------------------------------------------------------------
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
        )
    )
  );

-- =============================================================
-- seller_update_order_status: moves an order forward through the
-- kitchen lifecycle. Only the owning seller may call it, and only
-- legal transitions are allowed (state machine enforced here).
--
--   PLACED    -> ACCEPTED
--   ACCEPTED  -> COOKING
--   COOKING   -> READY
--   READY     -> DELIVERED   (PICKUP orders only; delivery orders hand
--                              over to a delivery partner in Phase 5)
-- =============================================================
create or replace function public.seller_update_order_status(
  p_order_id    uuid,
  p_new_status  public.order_status
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seller_profile uuid;
  v_status         public.order_status;
  v_order_type     public.order_type;
  v_delivered_at   timestamptz;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select s.profile_id, o.status, o.order_type
    into v_seller_profile, v_status, v_order_type
  from public.orders o
  join public.sellers s on s.id = o.seller_id
  where o.id = p_order_id;

  if v_seller_profile is null then
    raise exception 'Order not found';
  end if;
  if v_seller_profile <> auth.uid() then
    raise exception 'Permission denied';
  end if;

  if (v_status = 'PLACED' and p_new_status = 'ACCEPTED')
     or (v_status = 'ACCEPTED' and p_new_status = 'COOKING')
     or (v_status = 'COOKING' and p_new_status = 'READY') then
    null;
  elsif (v_status = 'READY' and p_new_status = 'DELIVERED'
         and v_order_type = 'PICKUP') then
    v_delivered_at := now();
  else
    raise exception 'Invalid status transition from % to %', v_status, p_new_status;
  end if;

  update public.orders
  set status = p_new_status,
      delivered_at = coalesce(v_delivered_at, delivered_at)
  where id = p_order_id;
end;
$$;

-- =============================================================
-- seller_cancel_order: lets a seller reject an order they cannot
-- fulfil. Stock is restored and payments handled the same way as a
-- customer cancellation (paid orders become REFUND_PENDING + refund row).
-- =============================================================
create or replace function public.seller_cancel_order(
  p_order_id uuid,
  p_reason   text default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seller_profile uuid;
  v_status         public.order_status;
  v_pay_status     public.payment_status;
  v_total          numeric;
  v_payment_id     uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select s.profile_id, o.status, o.payment_status, o.total
    into v_seller_profile, v_status, v_pay_status, v_total
  from public.orders o
  join public.sellers s on s.id = o.seller_id
  where o.id = p_order_id;

  if v_seller_profile is null then
    raise exception 'Order not found';
  end if;
  if v_seller_profile <> auth.uid() then
    raise exception 'Permission denied';
  end if;
  if v_status not in ('PLACED', 'ACCEPTED') then
    raise exception 'Only unfulfilled orders can be cancelled';
  end if;

  -- Give stock back.
  update public.foods f
  set available_quantity = f.available_quantity + oi.quantity
  from public.order_items oi
  where oi.food_id = f.id and oi.order_id = p_order_id;

  if v_pay_status = 'SUCCESS' then
    update public.orders
    set status = 'CANCELLED', payment_status = 'REFUND_PENDING',
        cancellation_reason = coalesce(p_reason, 'Cancelled by seller'),
        cancelled_by = auth.uid()
    where id = p_order_id;

    select id into v_payment_id from public.payments where order_id = p_order_id limit 1;
    insert into public.refunds (payment_id, order_id, amount, status, reason)
    values (v_payment_id, p_order_id, v_total, 'PENDING',
            coalesce(p_reason, 'Cancelled by seller'));
  else
    update public.orders
    set status = 'CANCELLED', payment_status = 'CANCELLED',
        cancellation_reason = coalesce(p_reason, 'Cancelled by seller'),
        cancelled_by = auth.uid()
    where id = p_order_id;

    update public.payments set status = 'CANCELLED' where order_id = p_order_id;
  end if;
end;
$$;

grant execute on function public.seller_update_order_status(uuid, public.order_status) to authenticated;
grant execute on function public.seller_cancel_order(uuid, text) to authenticated;
