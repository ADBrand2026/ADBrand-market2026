-- Seller-only support tickets and read-only ticket/message history.
create or replace function public.seller_get_support_workspace()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_profile public.profiles%rowtype;
  v_seller public.seller_profiles%rowtype;
  v_tickets jsonb;
begin
  if v_user is null then raise exception 'Sign in required'; end if;

  select p.* into v_profile
  from public.profiles p
  where p.user_id=v_user and p.role='seller' and p.is_active is true
  limit 1;
  if v_profile.id is null then raise exception 'Active seller account required'; end if;

  select s.* into v_seller
  from public.seller_profiles s
  where s.profile_id=v_profile.id and s.is_active is true and s.seller_type='non_food'
  limit 1;
  if v_seller.id is null then raise exception 'Active non-food seller profile required'; end if;

  select coalesce(jsonb_agg(x.payload order by x.created_at desc),'[]'::jsonb)
  into v_tickets
  from (
    select t.created_at,
      jsonb_build_object(
        'id',t.id,'ticket_code',t.ticket_code,'subject',t.subject,
        'description',t.description,'category',t.category,'priority',t.priority,
        'status',t.status,'created_at',t.created_at,'updated_at',t.updated_at,
        'messages',coalesce((
          select jsonb_agg(jsonb_build_object(
            'message',m.message,'created_at',m.created_at,
            'sender_role',coalesce(p.role,'unknown')
          ) order by m.created_at)
          from public.support_messages m
          left join public.profiles p on p.id=m.sender_profile_id
          where m.ticket_id=t.id
        ),'[]'::jsonb)
      ) as payload
    from public.support_tickets t
    where t.profile_id=v_user
    order by t.created_at desc
    limit 20
  ) x;

  return jsonb_build_object('tickets',v_tickets,'as_of',now());
end;
$function$;

create or replace function public.seller_create_support_ticket(
  p_subject text,
  p_description text,
  p_category text default 'other',
  p_order_id uuid default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_user uuid := (select auth.uid());
  v_profile public.profiles%rowtype;
  v_seller public.seller_profiles%rowtype;
  v_order public.orders%rowtype;
  v_ticket uuid;
  v_code text;
  v_category text := coalesce(nullif(lower(trim(p_category)),''),'other');
begin
  if v_user is null then raise exception 'Sign in required'; end if;
  if length(trim(coalesce(p_subject,'')))<3 or length(trim(coalesce(p_subject,'')))>180 then
    raise exception 'Subject must be 3-180 characters';
  end if;
  if length(trim(coalesce(p_description,'')))<5 or length(trim(coalesce(p_description,'')))>3000 then
    raise exception 'Description must be 5-3000 characters';
  end if;
  if v_category not in ('order','delivery','payment','product','return_refund','seller','other') then
    raise exception 'Invalid support category';
  end if;

  select p.* into v_profile
  from public.profiles p
  where p.user_id=v_user and p.role='seller' and p.is_active is true
  limit 1;
  if v_profile.id is null then raise exception 'Active seller account required'; end if;

  select s.* into v_seller
  from public.seller_profiles s
  where s.profile_id=v_profile.id and s.is_active is true and s.seller_type='non_food'
  limit 1;
  if v_seller.id is null then raise exception 'Active non-food seller profile required'; end if;

  if p_order_id is not null then
    select o.* into v_order from public.orders o
    where o.id=p_order_id and o.seller_profile_id=v_seller.id
    limit 1;
    if v_order.id is null then raise exception 'Order reference is not one of your seller orders'; end if;
  end if;

  v_code:='SUP-'||upper(substr(replace(gen_random_uuid()::text,'-',''),1,10));
  insert into public.support_tickets(ticket_code,profile_id,subject,description,category,priority,status)
  values(v_code,v_user,left(trim(p_subject),180),left(trim(p_description),3000),v_category,'normal','open')
  returning id into v_ticket;

  insert into public.support_messages(ticket_id,sender_profile_id,message)
  values(v_ticket,v_profile.id,left(trim(p_description),3000));

  return jsonb_build_object('ok',true,'ticket_id',v_ticket,'ticket_code',v_code,'status','open');
end;
$function$;

revoke all on function public.seller_get_support_workspace() from public, anon;
revoke all on function public.seller_create_support_ticket(text,text,text,uuid) from public, anon;
grant execute on function public.seller_get_support_workspace() to authenticated;
grant execute on function public.seller_create_support_ticket(text,text,text,uuid) to authenticated;
