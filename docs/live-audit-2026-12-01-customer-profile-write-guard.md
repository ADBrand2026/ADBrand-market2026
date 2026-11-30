# Live audit — customer profile write guard

Date: 2026-12-01

Direct table writes were revoked from `authenticated` on `public.customer_profiles`.

Live verification:
- SELECT: allowed
- INSERT/UPDATE/DELETE: denied
- `customer_update_profile(text,text)`: authenticated EXECUTE allowed
- `customer_save_address(...)`: authenticated EXECUTE allowed

This preserves read access through owner/admin RLS and routes profile edits through the existing RPC that checks the signed-in active customer account. The address RPC can create the customer's profile row when it is missing.

This is a database permission check, not an end-to-end storefront test. UI flows still need real authenticated account testing.
