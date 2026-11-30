-- Checkout must independently enforce category availability.
-- The product ID may be submitted directly, so hiding an inactive category
-- in the storefront is not sufficient.

do $migration$
declare
  v_def text;
  v_old text;
  v_new text;
begin
  v_def := pg_get_functiondef(
    'public.checkout_marketplace_order_v2(jsonb,jsonb,text,text,text)'::regprocedure
  );

  v_old := 'select c.slug into v_category_slug from public.categories c where c.id=v_product.category_id and c.is_active=true;';
  v_new := v_old || E'\n   if v_category_slug is null then raise exception ''This product category is inactive or unavailable''; end if;\n   if v_category_slug=''electronics'' then raise exception ''Electronics, phones and laptops are not available at launch''; end if;';

  if position(v_old in v_def)=0 then
    raise exception 'Checkout category validation anchor not found; migration stopped without changing the function';
  end if;

  v_def := replace(v_def,v_old,v_new);
  execute v_def;
end
$migration$;
