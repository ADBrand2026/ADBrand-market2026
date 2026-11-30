-- Keep the initial marketplace focused on non-food, non-electronics goods.
-- Phones and laptops are intentionally excluded from the launch category set.

update public.categories
set is_active = false
where slug = 'electronics';

-- The public catalogue RPC is callable without authentication. Keep the
-- category excluded here as a second line of defence, including any legacy
-- product rows that might remain under an inactive category.
create or replace function public.get_public_marketplace_catalog(
  p_search text default null,
  p_category_slug text default null
)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $function$
 with matches as (
  select pr.id,pr.product_code,pr.name,pr.description,pr.price,pr.sale_price,pr.stock,
   pr.is_food,pr.created_at,c.slug as category_slug,c.name as category_name,
   s.id as seller_id,s.shop_name as seller_name,s.seller_type,
   s.city as seller_city,s.state as seller_state
  from public.products pr
  join public.seller_profiles s on s.id=pr.seller_profile_id
  left join public.categories c on c.id=pr.category_id
  where pr.is_active is true
   and coalesce(pr.stock,0)>0
   and s.is_active is true
   and s.is_verified is true
   and s.seller_type='non_food'
   and coalesce(pr.is_food,false)=false
   and coalesce(c.slug,'') <> all(array[
    'food','veg-food','non-veg-food','tea','snacks','pizza-burgers',
    'sweets-bakery','beverages','groceries','electronics'
   ])
   and coalesce(p_category_slug,'') <> '__food__'
   and (p_category_slug is null or c.slug=p_category_slug)
   and (p_search is null or length(trim(p_search))=0 or
    (pr.name ilike '%'||left(trim(p_search),100)||'%'
     or coalesce(pr.description,'') ilike '%'||left(trim(p_search),100)||'%'
     or c.name ilike '%'||left(trim(p_search),100)||'%'
     or s.shop_name ilike '%'||left(trim(p_search),100)||'%'))
  order by pr.created_at desc
  limit 300
 )
 select coalesce(jsonb_agg(jsonb_build_object(
  'id',m.id,'product_code',m.product_code,'name',m.name,'description',m.description,
  'price',m.price,'sale_price',m.sale_price,'stock',m.stock,'is_food',false,
  'category_slug',m.category_slug,'category_name',m.category_name,'seller_id',m.seller_id,
  'seller_name',m.seller_name,'seller_type','non_food','seller_city',m.seller_city,'seller_state',m.seller_state,
  'variants',coalesce((select jsonb_agg(jsonb_build_object('id',pv.id,'variant_name',pv.variant_name,
   'price',pv.price,'sale_price',pv.sale_price,'stock',pv.stock,'attributes',pv.attributes)
   order by pv.variant_name) from public.product_variants pv
   where pv.product_id=m.id and pv.is_active is true),'[]'::jsonb),
  'images',coalesce((select jsonb_agg(pi.image_url order by pi.sort_order)
   from public.product_images pi where pi.product_id=m.id),'[]'::jsonb),
  'rating',(select round(avg(rv.rating)::numeric,1) from public.product_reviews rv
   where rv.product_id=m.id and rv.is_visible is true),
  'rating_count',(select count(*) from public.product_reviews rv
   where rv.product_id=m.id and rv.is_visible is true)
 ) order by m.created_at desc),'[]'::jsonb)
 from matches m
$function$;
