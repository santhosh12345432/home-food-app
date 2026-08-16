-- =============================================================
-- Home Food Marketplace - category descriptions
-- =============================================================

alter table public.categories
  add column description text;

-- Keep the category cards lightweight.
create index categories_active_idx on public.categories (is_active) where is_active;
