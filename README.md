# Home Food Marketplace

A production-ready marketplace where local home cooks, small food sellers, customers, and delivery partners interact through one platform.

- **Mobile app:** Flutter
- **Backend:** Supabase (PostgreSQL + Auth + Realtime + Storage)
- **Payments:** Razorpay
- **Push notifications:** Firebase Cloud Messaging
- **Maps/location:** Google Maps Platform

## Status

| Phase | Scope | Status |
|-------|-------|--------|
| 1 | Project setup, theme, navigation, authentication, database foundation | In progress (scaffolded) |
| 2 | Customer UI, food discovery, food details, cart | In progress (scaffolded) |
| 3 | Orders, checkout, payment | In progress (scaffolded - needs migration 003 + Edge Function deploy) |
| 4 | Seller dashboard | In progress (scaffolded - needs migration 004; shop record must exist) |
| 5 | Delivery partner system | In progress (scaffolded - needs migration 005; partner profile must exist) |
| 6 | Admin dashboard | In progress (scaffolded - needs migration 006; admin role must be granted) |
| 7 | Notifications, reviews, coupons | Pending |
| 8 | Analytics, referral, subscription architecture | Pending |
| 9 | AI recommendation architecture | Pending |
| 10 | Testing, security review, production build | Pending |

## Quick start

1. Install the Flutter SDK and Git.
2. Create a Supabase project and run the SQL migrations in `supabase/migrations/` in order (see `docs/CONFIGURATION.md`).
3. `flutter pub get`
4. Run with your keys passed at build time (never hard-coded):
   ```
   flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_PUBLIC_KEY
   ```
5. `.env.example` documents every key the app reads.

## Project structure

```
lib/
  core/        config, theme, router, errors, constants
  models/      data models
  services/    supabase, location, preferences
  repositories/ auth, profile, ... (data access)
  state/       riverpod providers + controllers
  screens/     per-role UI
  widgets/     reusable UI components
  utils/       validators, formatters
supabase/
  migrations/  SQL schema + RLS
docs/          architecture + configuration guides
```

## Roles

Customer, Seller/Home Cook, Delivery Partner, Admin. Role-based access is enforced by Supabase Row Level Security and the app router.

## Configuration

External services (Supabase, Razorpay, Firebase, Google Maps) require accounts and keys. See `docs/CONFIGURATION.md` for exactly what to create and where to put it. Secrets never live in source code.
