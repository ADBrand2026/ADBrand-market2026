-- Defense-in-depth product launch scope guard.
-- Reject food, inactive categories, electronics, phones and laptops at the
-- database trigger boundary, including privileged/RPC product writes.

create or replace function private.enforce_launch_product_scope()
returns trigger
language plpgsql
set search_path = ''
as $function$
declare
  v_slug text;
  v_category_active boolean;
begin
  if coalesce(new.is_food,false) then
    raise exception 'Food products are not enabled in this launch';
  end if;

  select c.slug,c.is_active
    into v_slug,v_category_active
  from public.categories c
  where c.id=new.category_id;

  if v_slug is null or v_category_active is not true then
    raise exception 'Choose an active product category';
  end if;

  if v_slug = any(array[
    'food','veg-food','non-veg-food','tea','snacks','pizza-burgers',
    'sweets-bakery','beverages','groceries','electronics',
    'mobile-phones','computers-laptops'
  ]) then
    raise exception 'This product category is not enabled for the current launch';
  end if;

  return new;
end;
$function$;
