-- Retire in-house delivery/rider, food-order and self-pickup RPC entry points.
-- Functions remain in place for audit/history but cannot be invoked by browser roles.
do $$
declare f record;
begin
  for f in
    select p.oid::regprocedure as signature
    from pg_proc p
    join pg_namespace n on n.oid=p.pronamespace
    where n.nspname='public'
      and (
        p.proname like 'rider\\_%' escape '\\'
        or p.proname in (
          'seller_mark_self_pickup_ready',
          'seller_record_pickup_cod_collection',
          'seller_set_service_areas',
          'seller_update_food_order_stage',
          'seller_update_self_pickup_order_stage'
        )
      )
  loop
    execute format('revoke execute on function %s from public, anon, authenticated', f.signature);
  end loop;
end $$;
