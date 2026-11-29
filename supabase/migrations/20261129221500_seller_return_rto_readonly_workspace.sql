-- Seller-scoped, read-only Return / RTO workspace.
-- This RPC intentionally does not approve returns, book reverse pickup, or issue refunds.
create or replace function public.seller_get_return_operations()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_profile public.profiles%rowtype;
  v_seller public.seller_profiles%rowtype;
  v_returns jsonb;
  v_rto jsonb;
begin
  if v_user is null then
    raise exception 'Sign in required';
  end if;

  select p.* into v_profile
  from public.profiles p
  where p.user_id = v_user
    and p.role = 'seller'
    and p.is_active is true
  limit 1;

  if v_profile.id is null then
    raise exception 'Active seller account required';
  end if;

  select s.* into v_seller
  from public.seller_profiles s
  where s.profile_id = v_profile.id
    and s.is_active is true
    and s.seller_type = 'non_food'
  limit 1;

  if v_seller.id is null then
    raise exception 'Active non-food seller profile required';
  end if;

  select coalesce(jsonb_agg(x.payload order by x.created_at desc), '[]'::jsonb)
  into v_returns
  from (
    select rr.created_at,
      jsonb_build_object(
        'return_request_id', rr.id,
        'order_id', o.id,
        'order_code', o.order_code,
        'product_name', pr.name,
        'variant_name', pv.variant_name,
        'quantity', oi.quantity,
        'reason', rr.reason,
        'status', rr.status,
        'review_note', rr.review_note,
        'created_at', rr.created_at,
        'reviewed_at', rr.reviewed_at
      ) as payload
    from public.return_requests rr
    join public.orders o on o.id = rr.order_id
    join public.order_items oi on oi.id = rr.order_item_id and oi.order_id = o.id
    join public.products pr on pr.id = oi.product_id
    left join public.product_variants pv on pv.id = oi.variant_id
    where oi.seller_profile_id = v_seller.id
    order by rr.created_at desc
    limit 100
  ) x;

  select coalesce(jsonb_agg(x.payload order by x.updated_at desc), '[]'::jsonb)
  into v_rto
  from (
    select es.updated_at,
      jsonb_build_object(
        'order_id', o.id,
        'order_code', o.order_code,
        'courier_name', es.courier_name,
        'awb_code', es.awb_code,
        'tracking_number', es.tracking_number,
        'shipment_status', es.shipment_status,
        'rto_charge', es.rto_charge,
        'reverse_charge', es.reverse_charge,
        'returned_at', es.returned_at,
        'last_tracking_status', es.last_tracking_status,
        'last_tracking_at', es.last_tracking_at
      ) as payload
    from public.external_shipments es
    join public.orders o on o.id = es.order_id
    where es.seller_profile_id = v_seller.id
      and (
        es.returned_at is not null
        or coalesce(es.shipment_status, '') ilike '%rto%'
        or coalesce(es.shipment_status, '') ilike '%return%'
      )
    order by es.updated_at desc
    limit 100
  ) x;

  return jsonb_build_object(
    'returns', v_returns,
    'rto_shipments', v_rto,
    'as_of', now()
  );
end;
$function$;

revoke all on function public.seller_get_return_operations() from public, anon;
grant execute on function public.seller_get_return_operations() to authenticated;
