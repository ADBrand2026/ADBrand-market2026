-- Keep public product-variant reads aligned with the Non-Food-only storefront.
-- Prevents legacy Food/open-seller rows from leaking through the variants endpoint.
drop policy if exists product_variants_active_catalog_read on public.product_variants;

create policy product_variants_active_catalog_read
on public.product_variants
for select
to anon, authenticated
using (
  is_active is true
  and exists (
    select 1
    from public.products p
    join public.seller_profiles s on s.id = p.seller_profile_id
    where p.id = product_variants.product_id
      and p.is_active is true
      and coalesce(p.is_food, false) is false
      and s.is_active is true
      and s.is_verified is true
      and s.seller_type = 'non_food'
  )
);
