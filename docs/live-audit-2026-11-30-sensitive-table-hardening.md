# AD Brand Market — sensitive table access hardening (2026-11-30)

## Production change applied and verified

Direct access to sensitive customer/order/seller/payout tables was broader than necessary at the PostgreSQL GRANT layer. RLS policies were already present, but the API roles still had table-level privileges.

Applied in production:
- Revoked all table privileges from `anon` on: orders, order items, order status/progress history, package details, cancellations, address changes, express orders, seller profiles, seller payout settings, seller settlements, settlement items, and seller verifications.
- Revoked direct INSERT/UPDATE/DELETE (and other mutation privileges) from `authenticated` on those same tables.
- Kept authenticated SELECT privileges; existing RLS policies continue to determine which rows are visible.
- Re-queried effective privileges after commit: anon SELECT/INSERT false across all 13 tables; authenticated SELECT true and authenticated INSERT/UPDATE/DELETE false across all 13 tables.
- Existing business operations are expected to use the guarded RPC functions rather than direct table mutations.

## Admin function review

Reviewed all 20 public `admin_*` SECURITY DEFINER functions executable by authenticated users. Each inspected function source included an `auth.uid()`-bound lookup against active profiles and an explicit admin-role / is_admin check with an administrator-required failure path. All had fixed empty search_path configuration.

Supabase linter still reports SECURITY DEFINER functions executable by authenticated users; this is expected for role-gated admin RPCs and seller/customer business RPCs. Do not blanket-revoke these functions without reviewing the frontend workflow and function-level authorization.

## Remaining Supabase warnings

- One anonymous SECURITY DEFINER function, `get_public_marketplace_catalog_for_zone`, is the intentional public storefront catalogue endpoint. Its source returns only public product fields, verified active Non-Food seller shop name/city/state, active variants, images, and public ratings; it excludes phone, address, payout and customer data. It uses a fixed empty search_path and delegates to the public catalogue filter.
- Leaked-password protection remains disabled in Auth settings. This should be reviewed in dashboard; no password-auth change was made because the product intends phone OTP.
- Health checks returned no findings.

## Important limitations

- This is a database permission hardening change, not an end-to-end checkout or seller UI test.
- Current live snapshot still has zero active verified Non-Food sellers, zero active Non-Food products, zero orders and zero seller settlements.
- Courier integration and checkout readiness remain disabled.
- Seller UI gaps remain: multiple image upload and full variants UI, seller payout UPI form, and accurate earnings rendering.
- Complete storefront HTML still cannot be retrieved through the current GitHub file-content connector, so no blind rewrite was made.
