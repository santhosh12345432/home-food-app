# External Configuration Guide

This app talks to external services. **None of them work until you create
accounts and provide keys.** Keys are read from `.env` (git-ignored) or from
`--dart-define`. Never commit real keys.

## Required now (Phase 1)

### 1. Supabase (required)

1. Create a free project at <https://supabase.com> -> **New project**.
2. Open **Project Settings -> API**. You need:
   - `Project URL` (e.g. `https://abcxyz.supabase.co`)
   - `anon public` key (safe to ship in the app)
3. In **Project Settings -> Database**, note the database password (needed to
   run migrations from a SQL client if not using the dashboard).
4. Open **SQL Editor**, create a new query and paste the contents of:
   - `supabase/migrations/001_initial_schema.sql`
   - then `supabase/migrations/002_seed.sql`
5. In **Authentication -> Providers -> Email**: enable Email. Under
   **Authentication -> URL Configuration** set the Site URL to your app URL
   (e.g. `http://localhost:3000` during development) and add redirect URLs.
   The default 6-digit OTP confirmation works out of the box for email.
5. Copy the relevant keys and pass them at build time with `--dart-define`
   (values are baked in at compile time and never stored in the repo):
   ```
   flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_PUBLIC_KEY
   ```

Until these two values are provided, the app boots to a "Configuration
required" screen instead of crashing.

## Needed for later phases (do NOT create fake implementations now)

### 2. Razorpay (payments - Phase 3)

- Create an account at <https://razorpay.com> (live or test mode).
- **Settings -> API Keys**: `Key ID` and `Key Secret`.
- **Migrate the database first** - Phase 3 orders/checkout depend on migration
  `003_orders_checkout.sql` (orders, order_items, payments, coupons,
  `preview_order` / `create_order` / `cancel_order` / `set_default_address`
  RPCs). Run it in the Supabase SQL Editor the same way as 001/002.
- **Deploy the Razorpay Edge Function** (payment processing happens
  server-side; the key secret must never ship in the app):
  ```
  cd supabase
  supabase login
  supabase link --project-ref YOUR_PROJECT_REF
  supabase functions deploy razorpay --no-verify-jwt
  ```
  Then set the function secrets in **Project Settings -> Edge Functions ->
  Secrets** (or `supabase secrets set`):
  - `RAZORPAY_KEY_ID` - the public key ID
  - `RAZORPAY_KEY_SECRET` - used to call the Razorpay API (server-only)
  - `RAZORPAY_WEBHOOK_SECRET` - generated in the Razorpay dashboard webhook page
  - `SUPABASE_URL` - your project URL
  - `SUPABASE_ANON_KEY` - your anon public key
  - `SUPABASE_SERVICE_ROLE_KEY` - from Project Settings -> API (server-only)
- **Configure the Razorpay webhook** (Dashboard -> Settings -> Webhooks),
  pointing to your Edge Function URL
  `https://YOUR_PROJECT_REF.supabase.co/functions/v1/razorpay` with events
  `payment.captured`, `payment.failed`, `refund.processed`.
- Pass `RAZORPAY_KEY_ID` via `--dart-define` when the payment UI needs it
  (used only as the checkout `key`; no secrets in the app):
  ```
  flutter run --dart-define=RAZORPAY_KEY_ID=rzp_test_YOUR_KEY_ID ...
  ```
- Flow: the app calls the `create_order` RPC (server validates + prices), then
  the `razorpay` function `create-order` action to mint a Razorpay order, opens
  the Razorpay checkout, and calls `verify-payment` (HMAC + capture check) or
  trusts the `payment.captured` webhook. **Cash on Delivery skips Razorpay
  entirely** and works with just migration 003.

### 2b. Seller dashboard (Phase 4)

- Run migration `004_seller_dashboard.sql` in the SQL Editor after 003. It:
  - fixes the Phase 1 `order_items` SELECT policy so sellers can read their
    own order items (previously customer/admin only);
  - adds `seller_update_order_status(order_id, status)` enforcing the state
    machine `PLACED -> ACCEPTED -> COOKING -> READY`, and `READY -> DELIVERED`
    for pickups only;
  - adds `seller_cancel_order(order_id, reason)` (PLACED/ACCEPTED only) which
    restores stock and flags successful payments for refund.
- The seller app shows a first-time setup form until a row in `sellers`
  (owned by the signed-in profile) exists, then switches to the
  Orders / Menu / Shop dashboard.

### 2c. Delivery partner system (Phase 5)

- Run migration `005_delivery_system.sql` in the SQL Editor after 004. It:
  - lets delivery partners read the items and drop address of orders they
    are assigned to (RLS additions);
  - adds the RPCs `delivery_available_orders`, `delivery_claim_order`,
    `delivery_pickup`, `delivery_start`, `delivery_complete`,
    `delivery_release` and `delivery_partner_earnings` (claiming is atomic -
    the order row is locked so two partners can never claim the same order);
  - completes COD orders by marking the payment `SUCCESS` when cash is
    collected.
- Delivery partner flow: onboarding form creates the `delivery_partners` row,
  the partner goes online, claims a READY delivery order from the pool, then
  drives it through picked up -> out for delivery -> delivered.
- Requires delivery orders to reach `READY` first - i.e. the seller must
  accept and cook them (Phase 4 + migration 004).

### 2d. Admin dashboard (Phase 6)

- Run migration `006_admin_dashboard.sql` in the SQL Editor after 005. It adds
  four `security definer` RPCs that re-check `is_admin()` on every call, so
  client-side values are never trusted:
  - `admin_dashboard_stats()` - all overview numbers (users, sellers, partners,
    orders, delivered orders, revenue from `payments` with status `SUCCESS`,
    pending verifications, open complaints) computed in SQL;
  - `admin_update_profile_role(profile_id, role)` - refuses to change your own
    role so an admin can never lock themselves out;
  - `admin_review_seller_verification(verification_id, status, note)` -
    keeps `sellers.is_verified` in sync with the document review;
  - `admin_update_complaint_status(complaint_id, status, note)`.
- Grant an admin role to yourself in the SQL editor, for example:
  ```sql
  update profiles set role = 'admin' where email = 'you@example.com';
  ```
  (an admin can then manage everyone else's role from the Users tab).
- Admin tabs: Overview, Users (activate/block + change role), Sellers
  (approve/reject verification docs + activate), Partners (verify/activate),
  Orders (read-only across the platform), Complaints (triage + resolve).
- RLS already lets admins read everything (Phase 1 policies); the RPCs above
  centralise the few writes that need `security definer` authority.


### 3. Google Maps Platform (maps/location - Phase 2/3)

- Create a Google Cloud project at <https://console.cloud.google.com>.
- Enable **Maps SDK for Android** and **Maps SDK for iOS**.
- **APIs & Services -> Credentials -> Create credentials -> API key**.
- Restrict the key to the maps APIs and your app package.
- Pass `GOOGLE_MAPS_API_KEY` via `--dart-define`.
- Note: Google Maps SDK requires a billing account.

### 4. Firebase Cloud Messaging (push notifications - Phase 7)

- Create a Firebase project at <https://console.firebase.google.com>.
- Add the Android app (package `com.example.food_marketplace` or your own) and
  download `google-services.json` into `android/app/`.
- Add the iOS app and download `GoogleService-Info.plist` into `ios/Runner/`.
- **Project settings -> Cloud Messaging** for the server key (FCM legacy) or
  use the OAuth 2.0 service account.
- Pass `FIREBASE_WEB_API_KEY` via `--dart-define`; `FCM_SERVER_KEY` is
  server-side only (never in the app).

### 5. SMS provider for phone OTP (optional)

- Supabase phone auth requires a provider (Twilio or MessageBird). Email OTP
  does not require this. Configure in **Authentication -> Providers -> Phone**.

## How keys are resolved

All configuration is compile-time via `--dart-define`:

    flutter run --dart-define=KEY=value ...

`lib/core/config/env_config.dart` reads each key with
`String.fromEnvironment(key)`. `.env.example` lists every supported key but is
documentation only - `.env` files are not bundled and are never loaded by the
app.

## Server-side secrets

`SUPABASE_URL` and `SUPABASE_ANON_KEY` are public by design (Supabase RLS is
the real gate). Secrets such as `RAZORPAY_KEY_SECRET` and `FCM_SERVER_KEY` must
never be used from the Flutter app; they belong in server-side code (Supabase
Edge Functions / a backend) for payment verification and webhooks.
