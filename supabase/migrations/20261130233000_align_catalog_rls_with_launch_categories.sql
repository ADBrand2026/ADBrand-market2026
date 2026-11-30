-- Public REST table reads must enforce the same launch filters as the
-- public catalogue RPC. Otherwise clients could query products/images/variants
-- directly and bypass inactive category and electronics filtering.

drop policy if exists products_active_catalog_read on public.products;
create policy products_active_catalog_read
on public.products for select to anon, authenticated
using (
 is_active is true
 and coalesce(is_food,false) is false
 and exists (
  select 1 from public.seller_profiles s
  where s.id=products.seller_profile_id
   and s.is_active is true and s.is_verified is true
   and s.seller_type='non_food'
 )
 and exists (
  select 1 from public.categories c
  where c.id=products.category_id and c.is_active is true
   and c.slug <> 'electronics'
 )
);

drop policy if exists product_images_active_catalog_read on public.product_images;
create policy product_images_active_catalog_read
on public.product_images for select to anon, authenticated
using (
 exists (
  select 1 from public.products p
  join public.seller_profiles s on s.id=p.seller_profile_id
  join public.categories c on c.id=p.category_id
  where p.id=product_images.product_id
   and p.is_active is true and coalesce(p.is_food,false) is false
   and s.is_active is true and s.is_verified is true and s.seller_type='non_food'
   and c.is_active is true and c.slug <> 'electronics'
 )
);

drop policy if exists product_variants_active_catalog_read on public.product_variants;
create policy product_variants_active_catalog_read
on public.product_variants for select to anon, authenticated
using (
 is_active is true
 and exists (
  select 1 from public.products p
  join public.seller_profiles s on s.id=p.seller_profile_id
  join public.categories c on c.id=p.category_id
  where p.id=product_variants.product_id
   and p.is_active is true and coalesce(p.is_food,false) is false
   and s.is_active is true and s.is_verified is true and s.seller_type='non_food'
   and c.is_active is true and c.slug <> 'electronics'
 )
);
