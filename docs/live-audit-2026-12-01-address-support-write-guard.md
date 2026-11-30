# Live audit — customer address and support write permissions

Date: 2026-12-01

## Change applied and verified

Direct table write privileges were revoked from the `authenticated` role on:

- `public.customer_addresses`
- `public.support_tickets`
- `public.support_messages`

Authenticated users retain SELECT permission, still filtered by the existing RLS policies.

Writes are intended to go through the existing SECURITY DEFINER RPC endpoints, which validate the signed-in user and resource ownership:

- Address save: `customer_save_address`
- Address delete: `customer_delete_address`
- Customer support ticket creation: `customer_create_support_ticket`
- Seller support ticket creation: `seller_create_support_ticket`
- Admin support ticket status/priority update: `admin_update_support_ticket`

The live database was changed first and then verified: SELECT=true; INSERT/UPDATE/DELETE/TRUNCATE=false for all three tables for `authenticated`.

## Important boundaries

- This does not test the storefront's full address or support UI end-to-end.
- It does not alter payment verification, courier readiness, seller payouts, or checkout.
- The existing Supabase security advisor still reports leaked-password protection disabled. Enable it in Supabase Auth settings.
- SECURITY DEFINER function exposure warnings remain and must be reviewed function-by-function; do not bulk revoke required customer/seller/admin RPCs.
