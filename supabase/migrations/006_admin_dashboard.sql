-- =============================================================
-- Home Food Marketplace - Admin dashboard (Phase 6)
-- Run this after 001..005.
-- =============================================================

-- =============================================================
-- admin_dashboard_stats: aggregate numbers for the overview tab.
-- Everything is computed from real tables by a security-definer
-- function so no client value is ever trusted.
-- =============================================================

create or replace function public.admin_dashboard_stats()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_users               integer;
  v_active_users        integer;
  v_sellers             integer;
  v_verified_sellers    integer;
  v_partners            integer;
  v_verified_partners   integer;
  v_orders              integer;
  v_orders_today        integer;
  v_delivered_orders    integer;
  v_revenue             numeric;
  v_pending_verifs      integer;
  v_open_complaints     integer;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not public.is_admin() then
    raise exception 'Permission denied';
  end if;

  select count(*) into v_users from public.profiles;
  select count(*) into v_active_users from public.profiles where is_active;
  select count(*) into v_sellers from public.sellers;
  select count(*) into v_verified_sellers from public.sellers where is_verified;
  select count(*) into v_partners from public.delivery_partners;
  select count(*) into v_verified_partners from public.delivery_partners where is_verified;
  select count(*) into v_orders from public.orders;
  select count(*) into v_orders_today
  from public.orders
  where created_at >= date_trunc('day', now());
  select count(*) into v_delivered_orders
  from public.orders where status = 'DELIVERED';
  select coalesce(sum(amount), 0) into v_revenue
  from public.payments where status = 'SUCCESS';
  select count(*) into v_pending_verifs
  from public.seller_verifications where status = 'PENDING';
  select count(*) into v_open_complaints
  from public.complaints where status = 'OPEN';

  return jsonb_build_object(
    'users',                v_users,
    'active_users',         v_active_users,
    'sellers',              v_sellers,
    'verified_sellers',     v_verified_sellers,
    'delivery_partners',    v_partners,
    'verified_delivery_partners', v_verified_partners,
    'orders',               v_orders,
    'orders_today',         v_orders_today,
    'delivered_orders',     v_delivered_orders,
    'revenue',              v_revenue,
    'pending_verifications', v_pending_verifs,
    'open_complaints',      v_open_complaints
  );
end;
$$;

-- =============================================================
-- admin_update_profile_role: change a user's role. An admin can
-- never change their own role (prevents accidental lockouts).
-- =============================================================

create or replace function public.admin_update_profile_role(
  p_profile_id uuid,
  p_role       text
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not public.is_admin() then
    raise exception 'Permission denied';
  end if;
  if p_role not in ('customer', 'seller', 'delivery_partner', 'admin') then
    raise exception 'Invalid role';
  end if;
  if p_profile_id = auth.uid() then
    raise exception 'You cannot change your own role';
  end if;

  update public.profiles
  set role = p_role
  where id = p_profile_id;
end;
$$;

-- =============================================================
-- admin_review_seller_verification: approve/reject a seller's
-- verification documents and keep the seller record in sync.
-- =============================================================

create or replace function public.admin_review_seller_verification(
  p_verification_id uuid,
  p_status          public.verification_status,
  p_note            text default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_seller_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not public.is_admin() then
    raise exception 'Permission denied';
  end if;

  select seller_id into v_seller_id
  from public.seller_verifications
  where id = p_verification_id;

  if v_seller_id is null then
    raise exception 'Verification not found';
  end if;

  update public.seller_verifications
  set status = p_status,
      admin_note = p_note,
      reviewed_by = auth.uid(),
      reviewed_at = now()
  where id = p_verification_id;

  update public.sellers
  set is_verified = (p_status = 'APPROVED')
  where id = v_seller_id;
end;
$$;

-- =============================================================
-- admin_update_complaint_status: resolve/triage a complaint.
-- =============================================================

create or replace function public.admin_update_complaint_status(
  p_complaint_id uuid,
  p_status       public.complaint_status,
  p_note         text default null
) returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;
  if not public.is_admin() then
    raise exception 'Permission denied';
  end if;

  update public.complaints
  set status = p_status,
      resolution_note = coalesce(p_note, resolution_note)
  where id = p_complaint_id;
end;
$$;

grant execute on function public.admin_dashboard_stats() to authenticated;
grant execute on function public.admin_update_profile_role(uuid, text) to authenticated;
grant execute on function public.admin_review_seller_verification(uuid, public.verification_status, text) to authenticated;
grant execute on function public.admin_update_complaint_status(uuid, public.complaint_status, text) to authenticated;
