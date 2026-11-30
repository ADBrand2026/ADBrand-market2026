-- Public catalogue must exclude every inactive category, not just food/electronics.
do $migration$
declare
 v_def text;
 v_old text;
 v_new text;
begin
 v_def:=pg_get_functiondef('public.get_public_marketplace_catalog(text,text)'::regprocedure);
 v_old:='and s.seller_type=''non_food''';
 v_new:=v_old||E'\n   and c.is_active is true';
 if position(v_old in v_def)=0 then
  raise exception 'Catalogue category-active anchor not found; no function change made';
 end if;
 v_def:=replace(v_def,v_old,v_new);
 execute v_def;
end
$migration$;
