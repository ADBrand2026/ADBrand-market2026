# Live security review — edge functions and exposed database API

Date: 2026-12-01

## Edge Function review

The following deployed functions were inspected in the live Supabase project:

- `send-sms-otpflow` (v7): Supabase Send SMS Auth Hook verifies the Standard Webhooks signature against `SEND_SMS_HOOK_SECRETS` before reading the phone/OTP payload. Provider API key is server-side. It validates Indian mobile and six-digit OTP format. The hook returns a generic delivery error and does not echo OTP values.
- `checkout-validate` (v7): `verify_jwt=false`, but the handler explicitly extracts the Bearer token and calls Supabase `auth.getUser(token)` before proceeding. It uses the service role only after authentication, validates product IDs and permits only a single `NON_FOOD` vertical.
- `courier-events` (v6): `verify_jwt=false`, but validates the configured `SHIPROCKET_WEBHOOK_SECRET` in the `x-api-key` header before service-role database writes.
- `courier-shiprocket-webhook` (v5): retired endpoint returns HTTP 410 and points to the configured courier-events endpoint.
- `ad-brand-private-admin` (v19): `verify_jwt=false`, but requires a Bearer token, validates it against Supabase Auth `/auth/v1/user`, then checks the matching profile is active and has the Admin role/flag before serving the operations dashboard.
- `lookup-indian-pincode` (v4): restricts browser CORS to the configured storefront/local origins, validates six-digit Indian PIN format, caches postal results for 30 days, and uses an 8-second upstream timeout. It is intentionally callable without a user session for address/PIN lookup. **Hardening follow-up:** no request/IP rate limiter was found in the deployed source; add server-side throttling before broad public traffic.

No secrets or OTP values are written in this report.

## Public database API review

A live privilege query found one anon-executable SECURITY DEFINER RPC:

- `get_public_marketplace_catalog_for_zone(text,text,text,text,text)`

This is intentional: it is the filtered public non-food catalogue endpoint. It restricts results to non-food seller/product verticals and optional city/state/pincode filters.

Other anon-executable routines in the query are trigger functions (not ordinary RPC entry points) or the non-sensitive ID generator. No additional anon-executable SECURITY DEFINER RPC was found.

## RLS-only internal tables

The following tables have RLS enabled, no policies, and no direct SELECT/INSERT/UPDATE/DELETE grants to anon or authenticated:

- `india_postal_pincode_cache`
- `order_delivery_otps`
- `product_vertical_registry`

This is intentional for the cache/OTP/vertical-registry tables; trusted server functions and controlled public catalogue RPCs access what they need.

## SECURITY DEFINER advisor warnings

The advisor reports 62 authenticated-executable SECURITY DEFINER routines. The admin routines sampled in this audit check the current `auth.uid()` against an active Admin profile before privileged writes. These warnings are not proof of a vulnerability; do not bulk revoke them because customer, seller and admin workflows rely on these RPCs. Review each routine as its body changes.

The advisor also reports:
- Leaked-password protection is disabled. This is an Auth dashboard setting and must be enabled by a project administrator.
- The public catalogue RPC warning is expected because anonymous users need to browse the public marketplace.

## Scope limits

This is source/permission review, not a live OTP delivery test, authenticated UI browser test, courier booking test, payment settlement test, or real customer/seller transaction. The PIN lookup rate-limiting follow-up remains open.
