-- =============================================================
-- Seed data: categories and default app settings (Phase 1)
-- Run after 001_initial_schema.sql.
-- =============================================================

insert into public.categories (name, slug, icon, image_url, sort_order) values
  ('Biryani',       'biryani',       'biryani',       null, 1),
  ('Curry',         'curry',         'curry',         null, 2),
  ('Rice',          'rice',          'rice',          null, 3),
  ('North Indian',  'north-indian',  'north-indian',  null, 4),
  ('South Indian',  'south-indian',  'south-indian',  null, 5),
  ('Chinese',       'chinese',       'chinese',       null, 6),
  ('Snacks',        'snacks',        'snacks',        null, 7),
  ('Desserts',      'desserts',      'desserts',      null, 8),
  ('Beverages',     'beverages',     'beverages',     null, 9)
on conflict (slug) do nothing;

insert into public.app_settings (key, value, description, is_public) values
  ('platform_name',            '"HomeFood"',   'Platform display name',                    true),
  ('currency_symbol',          '"₹"',           'Currency symbol',                          true),
  ('default_commission_rate',  '10',           'Default seller commission percentage',     false),
  ('delivery_enabled',         'true',         'Whether delivery is enabled platform-wide', true),
  ('cod_enabled',              'true',         'Cash on delivery enabled',                 true),
  ('min_order_amount',         '99',           'Minimum order value for delivery',         true),
  ('discovery_radius_km',      '10',           'Default discovery radius in km',           true),
  ('launch_region',            '"IN"',         'Launch region/country code',               true),
  ('fssai_required',           'false',        'Whether FSSAI license is required for sellers', false),
  ('home_delivery_fee_per_km', '10',           'Delivery fee per km',                      true)
on conflict (key) do nothing;
