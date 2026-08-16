-- =============================================================
-- Home Food Marketplace - Initial schema (Phase 1)
-- Run this file first in the Supabase SQL editor.
-- =============================================================

-- ---------- Extensions ----------
create extension if not exists "pgcrypto";
-- postgis is enabled on Supabase projects by default; uncomment only if needed
-- create extension if not exists "postgis";

-- =============================================================
-- ENUMS
-- =============================================================

create type public.order_status as enum (
  'PLACED', 'ACCEPTED', 'COOKING', 'READY',
  'PICKED_UP', 'OUT_FOR_DELIVERY', 'DELIVERED',
  'CANCELLED', 'REFUND_PENDING', 'REFUNDED'
);

create type public.order_type as enum ('PICKUP', 'DELIVERY');

create type public.payment_status as enum (
  'PENDING', 'PROCESSING', 'SUCCESS', 'FAILED', 'CANCELLED', 'REFUNDED', 'CASH_ON_DELIVERY'
);

create type public.payment_method as enum (
  'UPI', 'CARD', 'NETBANKING', 'WALLET', 'CASH_ON_DELIVERY', 'OTHER'
);

create type public.refund_status as enum ('PENDING', 'PROCESSED', 'FAILED');

create type public.delivery_flow_status as enum (
  'ASSIGNED', 'PICKED_UP', 'OUT_FOR_DELIVERY', 'DELIVERED', 'CANCELLED'
);

create type public.verification_status as enum ('PENDING', 'APPROVED', 'REJECTED');

create type public.review_status as enum ('PENDING', 'APPROVED', 'REJECTED');

create type public.coupon_type as enum ('PERCENT', 'FIXED');

create type public.complaint_type as enum ('ORDER', 'FOOD', 'SELLER', 'DELIVERY', 'PAYMENT', 'OTHER');

create type public.complaint_status as enum ('OPEN', 'IN_PROGRESS', 'RESOLVED', 'REJECTED');

create type public.referral_status as enum ('PENDING', 'REWARDED');

create type public.subscription_plan_type as enum ('DAILY', 'WEEKLY', 'MONTHLY');

create type public.subscription_status as enum ('ACTIVE', 'PAUSED', 'CANCELLED', 'EXPIRED');

-- =============================================================
-- CORE TABLES
-- =============================================================

create table public.roles (
  code        text primary key,
  label       text not null,
  description text,
  created_at  timestamptz not null default now()
);

insert into public.roles (code, label, description) values
  ('customer',         'Customer',         'Order food from home kitchens'),
  ('seller',           'Seller',           'Home cook or food seller'),
  ('delivery_partner', 'Delivery Partner', 'Delivers orders'),
  ('admin',            'Admin',            'Platform administrator');

create table public.profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  role          text not null default 'customer' references public.roles(code),
  full_name     text,
  email         text,
  phone         text,
  avatar_url    text,
  location_lat  double precision,
  location_lng  double precision,
  is_active     boolean not null default true,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index profiles_role_idx on public.profiles (role);
create index profiles_phone_idx on public.profiles (phone);

-- Create a profile automatically for every auth user.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, role, full_name, email, phone, avatar_url)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'role', 'customer'),
    coalesce(new.raw_user_meta_data ->> 'full_name', new.raw_user_meta_data ->> 'name'),
    new.email,
    new.raw_user_meta_data ->> 'phone',
    new.raw_user_meta_data ->> 'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

-- =============================================================
-- SELLERS
-- =============================================================

create table public.sellers (
  id                      uuid primary key default gen_random_uuid(),
  profile_id              uuid not null unique references public.profiles(id) on delete cascade,
  shop_name               text not null,
  description             text,
  phone                   text,
  address_line            text,
  city                    text,
  state                   text,
  pincode                 text,
  lat                     double precision,
  lng                     double precision,
  -- Food-business compliance fields (configurable per launch region).
  fssai_license_number    text,
  business_license_number text,
  compliance_documents_ok boolean not null default false,
  is_verified             boolean not null default false,
  is_active               boolean not null default true,
  commission_rate         numeric(5,2) not null default 10.00
                            check (commission_rate >= 0 and commission_rate <= 100),
  avg_rating              numeric(3,2) not null default 0,
  rating_count            integer not null default 0,
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now()
);

create index sellers_city_idx on public.sellers (city);
create index sellers_verified_idx on public.sellers (is_verified) where is_verified;

create table public.seller_verifications (
  id            uuid primary key default gen_random_uuid(),
  seller_id     uuid not null references public.sellers(id) on delete cascade,
  document_type text not null, -- 'FSSAI', 'GST', 'AADHAAR', 'BANK', 'OTHER'
  document_url  text,
  status        public.verification_status not null default 'PENDING',
  admin_note    text,
  reviewed_by   uuid references public.profiles(id) on delete set null,
  reviewed_at   timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index seller_verifications_status_idx on public.seller_verifications (status);

-- =============================================================
-- DELIVERY PARTNERS
-- =============================================================

create table public.delivery_partners (
  id                      uuid primary key default gen_random_uuid(),
  profile_id              uuid not null unique references public.profiles(id) on delete cascade,
  vehicle_type            text,
  vehicle_number          text,
  driving_license_number  text,
  is_verified             boolean not null default false,
  is_active               boolean not null default true,
  is_online               boolean not null default false,
  lat                     double precision,
  lng                     double precision,
  avg_rating              numeric(3,2) not null default 0,
  created_at              timestamptz not null default now(),
  updated_at              timestamptz not null default now()
);

create index delivery_partners_online_idx on public.delivery_partners (is_online) where is_online;

-- =============================================================
-- ADDRESSES
-- =============================================================

create table public.addresses (
  id            uuid primary key default gen_random_uuid(),
  profile_id    uuid not null references public.profiles(id) on delete cascade,
  label         text not null default 'Home',
  contact_name  text,
  contact_phone text,
  address_line  text not null,
  city          text not null,
  state         text,
  pincode       text,
  lat           double precision,
  lng           double precision,
  is_default    boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index addresses_profile_idx on public.addresses (profile_id);

-- =============================================================
-- CATEGORIES
-- =============================================================

create table public.categories (
  id         uuid primary key default gen_random_uuid(),
  name       text not null unique,
  slug       text not null unique,
  icon       text,
  image_url  text,
  is_active  boolean not null default true,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- =============================================================
-- FOODS
-- =============================================================

create table public.foods (
  id                    uuid primary key default gen_random_uuid(),
  seller_id             uuid not null references public.sellers(id) on delete cascade,
  category_id           uuid references public.categories(id) on delete set null,
  name                  text not null,
  description           text,
  price                 numeric(10,2) not null check (price > 0),
  available_quantity    integer not null default 0 check (available_quantity >= 0),
  prep_minutes          integer not null default 30 check (prep_minutes >= 1),
  is_vegetarian         boolean not null default false,
  is_available          boolean not null default true,
  is_available_now      boolean not null default false,
  pickup_available      boolean not null default true,
  delivery_available    boolean not null default false,
  avg_rating            numeric(3,2) not null default 0,
  rating_count          integer not null default 0,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

create index foods_seller_idx on public.foods (seller_id);
create index foods_category_idx on public.foods (category_id);
create index foods_availability_idx on public.foods (is_available, is_available_now);

create table public.food_images (
  id         uuid primary key default gen_random_uuid(),
  food_id    uuid not null references public.foods(id) on delete cascade,
  image_url  text not null,
  sort_order integer not null default 0,
  created_at timestamptz not null default now(),
  unique (food_id, sort_order)
);

create index food_images_food_idx on public.food_images (food_id);

create table public.food_availability (
  id                  uuid primary key default gen_random_uuid(),
  food_id             uuid not null references public.foods(id) on delete cascade,
  day_of_week         smallint check (day_of_week between 0 and 6), -- 0 = Sunday
  start_time          time,
  end_time            time,
  pre_order_deadline  timestamptz,
  is_active           boolean not null default true,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now()
);

create index food_availability_food_idx on public.food_availability (food_id);

-- =============================================================
-- COUPONS (created before orders because orders references coupons)
-- =============================================================

create table public.coupons (
  id               uuid primary key default gen_random_uuid(),
  code             text not null unique,
  type             public.coupon_type not null default 'PERCENT',
  value            numeric(10,2) not null check (value > 0),
  min_order_value  numeric(10,2) not null default 0,
  max_discount     numeric(10,2),
  starts_at        timestamptz,
  expires_at       timestamptz,
  usage_limit      integer,
  per_user_limit   integer not null default 1,
  used_count       integer not null default 0,
  seller_id        uuid references public.sellers(id) on delete cascade, -- null = platform-wide
  is_active        boolean not null default true,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now()
);

create index coupons_active_idx on public.coupons (is_active) where is_active;

-- =============================================================
-- CARTS
-- =============================================================

create table public.carts (
  id         uuid primary key default gen_random_uuid(),
  profile_id uuid not null unique references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.cart_items (
  id         uuid primary key default gen_random_uuid(),
  cart_id    uuid not null references public.carts(id) on delete cascade,
  food_id    uuid not null references public.foods(id) on delete cascade,
  quantity   integer not null check (quantity > 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (cart_id, food_id)
);

create index cart_items_cart_idx on public.cart_items (cart_id);

-- =============================================================
-- ORDERS
-- =============================================================

create table public.orders (
  id                   uuid primary key default gen_random_uuid(),
  order_number         text not null unique,
  customer_id          uuid not null references public.profiles(id) on delete restrict,
  seller_id            uuid not null references public.sellers(id) on delete restrict,
  address_id           uuid references public.addresses(id) on delete set null,
  order_type           public.order_type not null default 'PICKUP',
  status               public.order_status not null default 'PLACED',
  payment_status       public.payment_status not null default 'PENDING',
  payment_method       public.payment_method,
  subtotal             numeric(10,2) not null check (subtotal >= 0),
  delivery_fee         numeric(10,2) not null default 0 check (delivery_fee >= 0),
  discount             numeric(10,2) not null default 0 check (discount >= 0),
  coupon_id            uuid references public.coupons(id) on delete set null,
  total                numeric(10,2) not null check (total >= 0),
  cancellation_reason  text,
  cancelled_by         uuid references public.profiles(id) on delete set null,
  scheduled_at         timestamptz, -- pre-order pickup/delivery time
  delivered_at         timestamptz,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  check (total = subtotal + delivery_fee - discount)
);

create index orders_customer_idx on public.orders (customer_id);
create index orders_seller_idx on public.orders (seller_id);
create index orders_status_idx on public.orders (status);
create index orders_created_idx on public.orders (created_at desc);

create table public.order_items (
  id             uuid primary key default gen_random_uuid(),
  order_id       uuid not null references public.orders(id) on delete cascade,
  food_id        uuid references public.foods(id) on delete set null,
  food_name      text not null,
  food_image_url text,
  price          numeric(10,2) not null check (price >= 0),
  quantity       integer not null check (quantity > 0),
  created_at     timestamptz not null default now()
);

create index order_items_order_idx on public.order_items (order_id);

-- =============================================================
-- PAYMENTS / REFUNDS
-- =============================================================

create table public.payments (
  id                   uuid primary key default gen_random_uuid(),
  order_id             uuid not null references public.orders(id) on delete cascade,
  razorpay_order_id    text,
  razorpay_payment_id  text,
  razorpay_signature   text,
  amount               numeric(10,2) not null check (amount >= 0),
  method               public.payment_method,
  status               public.payment_status not null default 'PENDING',
  provider             text not null default 'RAZORPAY',
  metadata             jsonb,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now()
);

create index payments_order_idx on public.payments (order_id);
create index payments_razorpay_order_idx on public.payments (razorpay_order_id);

create table public.refunds (
  id                 uuid primary key default gen_random_uuid(),
  payment_id         uuid references public.payments(id) on delete cascade,
  order_id           uuid not null references public.orders(id) on delete cascade,
  amount             numeric(10,2) not null check (amount >= 0),
  status             public.refund_status not null default 'PENDING',
  provider_refund_id text,
  reason             text,
  processed_at       timestamptz,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create index refunds_order_idx on public.refunds (order_id);

-- =============================================================
-- DELIVERY
-- =============================================================

create table public.delivery_assignments (
  id                    uuid primary key default gen_random_uuid(),
  order_id              uuid not null unique references public.orders(id) on delete cascade,
  delivery_partner_id   uuid references public.delivery_partners(id) on delete set null,
  status                public.delivery_flow_status not null default 'ASSIGNED',
  pickup_lat            double precision,
  pickup_lng            double precision,
  drop_lat              double precision,
  drop_lng              double precision,
  distance_km           numeric(6,2),
  delivery_fee          numeric(10,2) not null default 0,
  accepted_at           timestamptz,
  picked_up_at          timestamptz,
  delivered_at          timestamptz,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

create index delivery_assignments_partner_idx on public.delivery_assignments (delivery_partner_id);
create index delivery_assignments_status_idx on public.delivery_assignments (status);

-- Live GPS location snapshots; supports realtime tracking when added.
create table public.delivery_status (
  id                      uuid primary key default gen_random_uuid(),
  delivery_assignment_id  uuid not null references public.delivery_assignments(id) on delete cascade,
  status                  public.delivery_flow_status not null,
  lat                     double precision,
  lng                     double precision,
  note                    text,
  created_at              timestamptz not null default now()
);

create index delivery_status_assignment_idx on public.delivery_status (delivery_assignment_id, created_at);

-- =============================================================
-- FAVOURITES / REVIEWS
-- =============================================================

create table public.favourites (
  id         uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  food_id    uuid references public.foods(id) on delete cascade,
  seller_id  uuid references public.sellers(id) on delete cascade,
  created_at timestamptz not null default now(),
  constraint favourites_target_check check (food_id is not null or seller_id is not null),
  unique (profile_id, food_id),
  unique (profile_id, seller_id)
);

create index favourites_profile_idx on public.favourites (profile_id);

create table public.reviews (
  id                   uuid primary key default gen_random_uuid(),
  order_id             uuid not null references public.orders(id) on delete cascade,
  order_item_id        uuid references public.order_items(id) on delete set null,
  customer_id          uuid not null references public.profiles(id) on delete cascade,
  food_id              uuid references public.foods(id) on delete set null,
  seller_id            uuid references public.sellers(id) on delete set null,
  delivery_partner_id  uuid references public.delivery_partners(id) on delete set null,
  rating               smallint not null check (rating between 1 and 5),
  comment              text,
  status               public.review_status not null default 'PENDING',
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  constraint reviews_target_check check (
    food_id is not null or seller_id is not null or delivery_partner_id is not null
  )
);

create unique index reviews_order_item_unique on public.reviews (order_item_id) where order_item_id is not null;
create index reviews_food_idx on public.reviews (food_id);

-- =============================================================
-- COUPON USAGE
-- =============================================================

create table public.coupon_usage (
  id              uuid primary key default gen_random_uuid(),
  coupon_id       uuid not null references public.coupons(id) on delete cascade,
  order_id        uuid not null unique references public.orders(id) on delete cascade,
  profile_id      uuid not null references public.profiles(id) on delete cascade,
  discount_amount numeric(10,2) not null default 0,
  created_at      timestamptz not null default now()
);

create index coupon_usage_profile_idx on public.coupon_usage (profile_id);
create index coupon_usage_coupon_idx on public.coupon_usage (coupon_id);

-- =============================================================
-- NOTIFICATIONS / COMPLAINTS
-- =============================================================

create table public.notifications (
  id         uuid primary key default gen_random_uuid(),
  profile_id uuid not null references public.profiles(id) on delete cascade,
  title      text not null,
  body       text,
  type       text not null default 'GENERAL',
  data       jsonb,
  is_read    boolean not null default false,
  created_at timestamptz not null default now()
);

create index notifications_profile_idx on public.notifications (profile_id, created_at desc);

create table public.complaints (
  id              uuid primary key default gen_random_uuid(),
  reporter_id     uuid not null references public.profiles(id) on delete cascade,
  order_id        uuid references public.orders(id) on delete set null,
  food_id         uuid references public.foods(id) on delete set null,
  seller_id       uuid references public.sellers(id) on delete set null,
  type            public.complaint_type not null default 'OTHER',
  subject         text not null,
  description     text,
  status          public.complaint_status not null default 'OPEN',
  resolution_note text,
  created_at      timestamptz not null default now(),
  updated_at      timestamptz not null default now()
);

create index complaints_status_idx on public.complaints (status);
create index complaints_reporter_idx on public.complaints (reporter_id);

-- =============================================================
-- REFERRALS / REWARDS / SUBSCRIPTIONS (future-ready)
-- =============================================================

create table public.referrals (
  id                    uuid primary key default gen_random_uuid(),
  referrer_id           uuid not null references public.profiles(id) on delete cascade,
  referred_profile_id   uuid references public.profiles(id) on delete cascade,
  referral_code         text not null unique,
  status                public.referral_status not null default 'PENDING',
  reward_amount         numeric(10,2) not null default 0,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

create index referrals_referrer_idx on public.referrals (referrer_id);

create table public.rewards (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  points      integer not null default 0,
  source      text,
  source_id   uuid,
  description text,
  created_at  timestamptz not null default now()
);

create index rewards_profile_idx on public.rewards (profile_id);

create table public.subscriptions (
  id          uuid primary key default gen_random_uuid(),
  profile_id  uuid not null references public.profiles(id) on delete cascade,
  plan_type   public.subscription_plan_type not null,
  plan_name   text not null,
  price       numeric(10,2) not null check (price >= 0),
  start_date  date not null,
  end_date    date not null,
  status      public.subscription_status not null default 'ACTIVE',
  payment_id  uuid references public.payments(id) on delete set null,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  check (end_date >= start_date)
);

create index subscriptions_profile_idx on public.subscriptions (profile_id, status);

-- =============================================================
-- APP SETTINGS
-- =============================================================

create table public.app_settings (
  key         text primary key,
  value       jsonb not null,
  description text,
  is_public   boolean not null default false,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

-- =============================================================
-- UPDATED_AT TRIGGERS
-- =============================================================

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

do $$
declare
  t text;
begin
  foreach t in array array[
    'profiles','sellers','seller_verifications','delivery_partners','addresses',
    'categories','foods','food_availability','carts','cart_items','orders',
    'payments','refunds','delivery_assignments','favourites','reviews',
    'coupons','coupon_usage','complaints','referrals','subscriptions','app_settings'
  ]
  loop
    execute format('create trigger trg_%I_updated_at before update on public.%I for each row execute function public.set_updated_at();', t, t);
  end loop;
end $$;

-- =============================================================
-- HELPER FUNCTIONS FOR RLS
-- =============================================================

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.is_seller()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'seller'
  );
$$;

create or replace function public.is_delivery_partner()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'delivery_partner'
  );
$$;

create or replace function public.is_customer()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'customer'
  );
$$;

create or replace function public.user_is_order_seller(p_order_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.orders o
    join public.sellers s on s.id = o.seller_id
    where o.id = p_order_id and s.profile_id = auth.uid()
  );
$$;

create or replace function public.user_is_assigned_delivery_partner(p_order_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.orders o
    join public.delivery_assignments da on da.order_id = o.id
    join public.delivery_partners dp on dp.id = da.delivery_partner_id
    where o.id = p_order_id and dp.profile_id = auth.uid()
  );
$$;

-- Used by the reviews insert policy so users can only review what they
-- actually purchased and received.
create or replace function public.user_purchased_review_target(p_food_id uuid, p_seller_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.orders o
    join public.order_items oi on oi.order_id = o.id
    where o.customer_id = auth.uid()
      and o.status in ('DELIVERED', 'PICKED_UP', 'READY')
      and (
        (p_food_id is not null and oi.food_id = p_food_id)
        or (p_seller_id is not null and o.seller_id = p_seller_id)
      )
  );
$$;

-- =============================================================
-- ROW LEVEL SECURITY
-- =============================================================

alter table public.roles                enable row level security;
alter table public.profiles             enable row level security;
alter table public.sellers              enable row level security;
alter table public.seller_verifications enable row level security;
alter table public.delivery_partners    enable row level security;
alter table public.addresses            enable row level security;
alter table public.categories           enable row level security;
alter table public.foods                enable row level security;
alter table public.food_images          enable row level security;
alter table public.food_availability    enable row level security;
alter table public.carts                enable row level security;
alter table public.cart_items           enable row level security;
alter table public.orders               enable row level security;
alter table public.order_items          enable row level security;
alter table public.payments             enable row level security;
alter table public.refunds              enable row level security;
alter table public.delivery_assignments enable row level security;
alter table public.delivery_status      enable row level security;
alter table public.favourites           enable row level security;
alter table public.reviews              enable row level security;
alter table public.coupons              enable row level security;
alter table public.coupon_usage         enable row level security;
alter table public.notifications        enable row level security;
alter table public.complaints           enable row level security;
alter table public.referrals            enable row level security;
alter table public.rewards              enable row level security;
alter table public.subscriptions        enable row level security;
alter table public.app_settings         enable row level security;

-- ---- roles ----
create policy "roles are public"
  on public.roles for select using (true);

-- ---- profiles ----
create policy "profiles are viewable by owner or admin"
  on public.profiles for select
  using (id = auth.uid() or public.is_admin());

create policy "users can insert own profile"
  on public.profiles for insert
  with check (id = auth.uid());

create policy "profiles are updatable by owner or admin"
  on public.profiles for update
  using (id = auth.uid() or public.is_admin())
  with check (id = auth.uid() or public.is_admin());

-- ---- sellers ----
create policy "sellers are publicly viewable"
  on public.sellers for select using (true);

create policy "sellers can create own seller record"
  on public.sellers for insert
  with check (profile_id = auth.uid() and public.is_seller());

create policy "sellers can update own record; admins manage all"
  on public.sellers for update
  using (profile_id = auth.uid() or public.is_admin());

create policy "admins can delete sellers"
  on public.sellers for delete
  using (public.is_admin());

-- ---- seller_verifications ----
create policy "sellers view own verification documents; admins view all"
  on public.seller_verifications for select
  using (
    public.is_admin()
    or exists (
      select 1 from public.sellers s
      where s.id = seller_id and s.profile_id = auth.uid()
    )
  );

create policy "sellers can submit own verification documents"
  on public.seller_verifications for insert
  with check (
    exists (
      select 1 from public.sellers s
      where s.id = seller_id and s.profile_id = auth.uid()
    )
  );

create policy "only admins update or delete verifications"
  on public.seller_verifications for update
  using (public.is_admin());

create policy "only admins delete verifications"
  on public.seller_verifications for delete
  using (public.is_admin());

-- ---- delivery_partners ----
create policy "delivery partners view own record; admins view all"
  on public.delivery_partners for select
  using (profile_id = auth.uid() or public.is_admin());

create policy "delivery partners can create own record"
  on public.delivery_partners for insert
  with check (profile_id = auth.uid() and public.is_delivery_partner());

create policy "delivery partners update own record; admins manage all"
  on public.delivery_partners for update
  using (profile_id = auth.uid() or public.is_admin());

create policy "admins can delete delivery partners"
  on public.delivery_partners for delete
  using (public.is_admin());

-- ---- addresses ----
create policy "users manage own addresses"
  on public.addresses for all
  using (profile_id = auth.uid())
  with check (profile_id = auth.uid());

-- ---- categories ----
create policy "categories are publicly viewable"
  on public.categories for select using (true);

create policy "only admins modify categories"
  on public.categories for all
  using (public.is_admin())
  with check (public.is_admin());

-- ---- foods ----
create policy "foods are publicly viewable"
  on public.foods for select using (true);

create policy "sellers can add foods to own shop"
  on public.foods for insert
  with check (
    exists (
      select 1 from public.sellers s
      where s.id = seller_id and s.profile_id = auth.uid()
    )
  );

create policy "sellers update own foods; admins manage all"
  on public.foods for update
  using (
    public.is_admin()
    or exists (
      select 1 from public.sellers s
      where s.id = seller_id and s.profile_id = auth.uid()
    )
  );

create policy "sellers delete own foods; admins manage all"
  on public.foods for delete
  using (
    public.is_admin()
    or exists (
      select 1 from public.sellers s
      where s.id = seller_id and s.profile_id = auth.uid()
    )
  );

-- ---- food_images ----
create policy "food images are publicly viewable"
  on public.food_images for select using (true);

create policy "sellers manage images of own foods"
  on public.food_images for all
  using (
    public.is_admin()
    or exists (
      select 1
      from public.foods f
      join public.sellers s on s.id = f.seller_id
      where f.id = food_id and s.profile_id = auth.uid()
    )
  )
  with check (
    public.is_admin()
    or exists (
      select 1
      from public.foods f
      join public.sellers s on s.id = f.seller_id
      where f.id = food_id and s.profile_id = auth.uid()
    )
  );

-- ---- food_availability ----
create policy "availability is publicly viewable"
  on public.food_availability for select using (true);

create policy "sellers manage availability of own foods"
  on public.food_availability for all
  using (
    public.is_admin()
    or exists (
      select 1
      from public.foods f
      join public.sellers s on s.id = f.seller_id
      where f.id = food_id and s.profile_id = auth.uid()
    )
  )
  with check (
    public.is_admin()
    or exists (
      select 1
      from public.foods f
      join public.sellers s on s.id = f.seller_id
      where f.id = food_id and s.profile_id = auth.uid()
    )
  );

-- ---- carts ----
create policy "users manage own cart"
  on public.carts for all
  using (profile_id = auth.uid())
  with check (profile_id = auth.uid());

-- ---- cart_items ----
create policy "users manage items in own cart"
  on public.cart_items for all
  using (
    exists (
      select 1 from public.carts c
      where c.id = cart_id and c.profile_id = auth.uid()
    )
  )
  with check (
    exists (
      select 1 from public.carts c
      where c.id = cart_id and c.profile_id = auth.uid()
    )
  );

-- ---- orders ----
create policy "orders visible to customer, seller and admin"
  on public.orders for select
  using (
    customer_id = auth.uid()
    or public.user_is_order_seller(id)
    or public.is_admin()
  );

create policy "customers can place orders"
  on public.orders for insert
  with check (customer_id = auth.uid());

create policy "orders updatable by customer, seller or admin"
  on public.orders for update
  using (
    customer_id = auth.uid()
    or public.user_is_order_seller(id)
    or public.is_admin()
  )
  with check (
    customer_id = auth.uid()
    or public.user_is_order_seller(id)
    or public.is_admin()
  );

create policy "only admins delete orders"
  on public.orders for delete
  using (public.is_admin());

-- ---- order_items ----
create policy "order items visible with their order"
  on public.order_items for select
  using (
    exists (
      select 1 from public.orders o
      where o.id = order_id
        and (o.customer_id = auth.uid() or public.is_admin())
    )
  );

create policy "order items created and managed server-side"
  on public.order_items for all
  using (public.is_admin());

-- ---- payments ----
create policy "payments visible to the paying customer and admin"
  on public.payments for select
  using (
    public.is_admin()
    or exists (
      select 1 from public.orders o
      where o.id = order_id and o.customer_id = auth.uid()
    )
  );

create policy "payments managed server-side"
  on public.payments for all
  using (public.is_admin());

-- ---- refunds ----
create policy "refunds visible to the customer and admin"
  on public.refunds for select
  using (
    public.is_admin()
    or exists (
      select 1 from public.orders o
      where o.id = order_id and o.customer_id = auth.uid()
    )
  );

create policy "refunds managed server-side"
  on public.refunds for all
  using (public.is_admin());

-- ---- delivery_assignments ----
create policy "deliveries visible to involved parties and admin"
  on public.delivery_assignments for select
  using (
    public.is_admin()
    or public.user_is_assigned_delivery_partner(order_id)
    or public.user_is_order_seller(order_id)
    or exists (
      select 1 from public.orders o
      where o.id = order_id and o.customer_id = auth.uid()
    )
  );

create policy "assignments created server-side"
  on public.delivery_assignments for insert
  with check (public.is_admin());

create policy "delivery partners and admins update assignments"
  on public.delivery_assignments for update
  using (
    public.is_admin()
    or public.user_is_assigned_delivery_partner(order_id)
  );

create policy "only admins delete assignments"
  on public.delivery_assignments for delete
  using (public.is_admin());

-- ---- delivery_status ----
create policy "delivery status visible to involved parties and admin"
  on public.delivery_status for select
  using (
    public.is_admin()
    or exists (
      select 1
      from public.delivery_assignments da
      where da.id = delivery_assignment_id
        and (da.delivery_partner_id in (
              select id from public.delivery_partners where profile_id = auth.uid()
            )
          or public.user_is_order_seller(da.order_id)
          or exists (
            select 1 from public.orders o
            where o.id = da.order_id and o.customer_id = auth.uid()
          )
        )
    )
  );

create policy "delivery partners and admins record delivery status"
  on public.delivery_status for insert
  with check (
    public.is_admin()
    or exists (
      select 1
      from public.delivery_assignments da
      where da.id = delivery_assignment_id
        and da.delivery_partner_id in (
          select id from public.delivery_partners where profile_id = auth.uid()
        )
    )
  );

-- ---- favourites ----
create policy "users manage own favourites"
  on public.favourites for all
  using (profile_id = auth.uid())
  with check (profile_id = auth.uid());

-- ---- reviews ----
create policy "approved reviews are public; own reviews always visible"
  on public.reviews for select
  using (
    status = 'APPROVED'
    or customer_id = auth.uid()
    or public.is_admin()
  );

create policy "customers can review food they purchased"
  on public.reviews for insert
  with check (
    customer_id = auth.uid()
    and public.user_purchased_review_target(food_id, seller_id)
  );

create policy "authors can edit own reviews; admins moderate"
  on public.reviews for update
  using (customer_id = auth.uid() or public.is_admin());

create policy "only admins delete reviews"
  on public.reviews for delete
  using (public.is_admin());

-- ---- coupons ----
create policy "active coupons are publicly viewable"
  on public.coupons for select using (true);

create policy "admins and sellers create coupons"
  on public.coupons for insert
  with check (
    public.is_admin()
    or (
      seller_id is not null
      and exists (
        select 1 from public.sellers s
        where s.id = seller_id and s.profile_id = auth.uid()
      )
    )
  );

create policy "admins manage coupons; sellers manage own"
  on public.coupons for update
  using (
    public.is_admin()
    or exists (
      select 1 from public.sellers s
      where s.id = seller_id and s.profile_id = auth.uid()
    )
  );

create policy "only admins delete coupons"
  on public.coupons for delete
  using (public.is_admin());

-- ---- coupon_usage ----
create policy "coupon usage visible to user and admin"
  on public.coupon_usage for select
  using (profile_id = auth.uid() or public.is_admin());

create policy "coupon usage recorded server-side"
  on public.coupon_usage for all
  using (public.is_admin());

-- ---- notifications ----
create policy "users view own notifications"
  on public.notifications for select
  using (profile_id = auth.uid());

create policy "users can mark own notifications as read"
  on public.notifications for update
  using (profile_id = auth.uid());

create policy "users can delete own notifications"
  on public.notifications for delete
  using (profile_id = auth.uid());

-- ---- complaints ----
create policy "reporters and admins view complaints"
  on public.complaints for select
  using (reporter_id = auth.uid() or public.is_admin());

create policy "users can file complaints"
  on public.complaints for insert
  with check (reporter_id = auth.uid());

create policy "only admins update complaints"
  on public.complaints for update
  using (public.is_admin());

create policy "only admins delete complaints"
  on public.complaints for delete
  using (public.is_admin());

-- ---- referrals ----
create policy "users view own referrals; admins view all"
  on public.referrals for select
  using (referrer_id = auth.uid() or public.is_admin());

create policy "referrals recorded server-side"
  on public.referrals for all
  using (public.is_admin());

-- ---- rewards ----
create policy "users view own rewards; admins view all"
  on public.rewards for select
  using (profile_id = auth.uid() or public.is_admin());

create policy "rewards managed server-side"
  on public.rewards for all
  using (public.is_admin());

-- ---- subscriptions ----
create policy "users view own subscriptions; admins view all"
  on public.subscriptions for select
  using (profile_id = auth.uid() or public.is_admin());

create policy "users can create subscriptions"
  on public.subscriptions for insert
  with check (profile_id = auth.uid());

create policy "users update own subscriptions; admins manage all"
  on public.subscriptions for update
  using (profile_id = auth.uid() or public.is_admin());

create policy "only admins delete subscriptions"
  on public.subscriptions for delete
  using (public.is_admin());

-- ---- app_settings ----
create policy "public settings are viewable; admins view all"
  on public.app_settings for select
  using (is_public or public.is_admin());

create policy "only admins modify app settings"
  on public.app_settings for all
  using (public.is_admin())
  with check (public.is_admin());

-- Realtime: publish order status changes (customer + seller feeds).
alter publication supabase_realtime add table public.orders;
alter publication supabase_realtime add table public.delivery_assignments;
alter publication supabase_realtime add table public.delivery_status;
