create schema if not exists private;

create table if not exists private.pin_lookup_rate_limits (
  client_key text not null,
  window_started_at timestamptz not null,
  request_count integer not null default 0 check (request_count >= 0),
  updated_at timestamptz not null default now(),
  primary key (client_key, window_started_at)
);

revoke all on schema private from public, anon, authenticated;
grant usage on schema private to service_role;
revoke all on table private.pin_lookup_rate_limits from public, anon, authenticated;
grant select, insert, update, delete on table private.pin_lookup_rate_limits to service_role;

create or replace function public.consume_pin_lookup_rate_limit(p_client_key text)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_window timestamptz;
  v_count integer;
begin
  if coalesce(current_setting('request.jwt.claim.role', true), '') <> 'service_role' then
    raise exception 'not_allowed' using errcode = '42501';
  end if;
  if p_client_key is null or length(p_client_key) <> 64
     or p_client_key !~ '^[0-9a-f]{64}$' then
    raise exception 'invalid_client_key' using errcode = '22023';
  end if;
  v_window := date_trunc('minute', now())
    - make_interval(mins => (extract(minute from now())::integer % 10));
  insert into private.pin_lookup_rate_limits(client_key, window_started_at, request_count, updated_at)
  values (p_client_key, v_window, 1, now())
  on conflict (client_key, window_started_at)
  do update set request_count = private.pin_lookup_rate_limits.request_count + 1,
                updated_at = now()
  returning request_count into v_count;
  delete from private.pin_lookup_rate_limits
  where window_started_at < now() - interval '2 hours';
  return v_count <= 12;
end;
$$;

revoke all on function public.consume_pin_lookup_rate_limit(text) from public, anon, authenticated;
grant execute on function public.consume_pin_lookup_rate_limit(text) to service_role;
