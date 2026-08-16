# Architecture

## Layering

```
screens/          UI only - widgets + navigation, no business logic
state/            Riverpod providers and controllers (state + orchestration)
repositories/     Data access for each domain (auth, profile, ...)
services/         Third-party SDK wrappers (supabase, location, prefs, ...)
models/           Plain Dart models (UserRole, Profile, AppUser, AuthState)
core/             config, theme, router, errors, constants
widgets/          Reusable UI components
utils/            Validators, formatters
```

Dependency direction: screens -> state -> repositories -> services/models.
Business rules live in repositories/services and controllers, never in widgets.

## State management

- `flutter_riverpod` for dependency injection and state.
- `authControllerProvider` (AsyncNotifier) owns the whole auth lifecycle:
  session restore, sign up, login, OTP verification, sign out.
- `AuthState` is a sealed class: `AuthInitial`, `AuthLoading`,
  `AuthAuthenticated`, `AuthUnauthenticated`.

## Navigation

- `go_router` with a single `routerProvider`.
- A `refreshListenable` bridges Riverpod auth state into GoRouter so the
  redirect guard re-evaluates without recreating the router.
- `_redirect` in `lib/state/providers.dart`:
  - unauthenticated -> auth screens only, everything else goes to `/login`
  - authenticated -> `/home` (customer), `/seller`, `/delivery`, `/admin`
    depending on role. Users cannot reach another role's landing screen.

## Authentication flow

- Sign up: email + password + role. A Postgres trigger
  (`handle_new_user`) creates the `profiles` row from user metadata.
- Email confirmation: OTP flow (`/otp-verification`).
- Login: password, or email OTP (passwordless).
- The app never trusts the role from the client alone: the server profile is
  authoritative and RLS is the enforcement layer.

## Database

- Normalized PostgreSQL schema in `supabase/migrations/001_initial_schema.sql`.
- Row Level Security enabled on every table with role-based policies backed by
  `security definer` helper functions (`is_admin`, `is_seller`, ...).
- Sensitive data (payments, refunds, verifications) is only readable by the
  owner and admins. Food listings/categories are public.
- Realtime publication is enabled for `orders`, `delivery_assignments` and
  `delivery_status` for live order tracking.

## Security rules followed

- Prices, quantities, discounts and payments are recalculated server-side;
  client values are never trusted.
- No secrets in source code (compile-time `--dart-define`, see
  `docs/CONFIGURATION.md`).
- Safe, user-friendly error messages (`AppException.friendly`).

## Phases

1. Setup, theme, navigation, auth, database foundation (current)
2. Customer UI: discovery, food details, cart
3. Orders, checkout, payment (Razorpay + server verification)
4. Seller dashboard
5. Delivery partner system
6. Admin dashboard
7. Notifications (FCM), reviews, coupons
8. Analytics, referral, subscription architecture
9. AI recommendation architecture
10. Testing, security review, performance, production build
