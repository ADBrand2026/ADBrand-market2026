# AD Brand Market — customer profile/address/support API grants (2026-11-30)

Applied production hardening and verified effective privileges:
- Revoked all `anon` table privileges on `customer_profiles`, `customer_addresses`, `support_tickets`, and `support_messages`.
- Existing authenticated RLS policies remain intact. Customer profile/address owner access remains scoped to the signed-in user's own profile; support ticket ownership and admin visibility policies remain unchanged.
- Effective privilege re-check: anon SELECT/INSERT/UPDATE are false for all four tables.
- Added matching source-controlled migration: `supabase/migrations/20261130224000_revoke_anon_customer_support_access.sql`.

Also reviewed support ticket RPC definitions:
- Customer support ticket creation checks active customer role and verifies any referenced order belongs to that customer.
- Seller support ticket creation checks active Non-Food seller and verifies any referenced order belongs to that seller and uses external courier fulfillment.
- Both RPCs require `auth.uid()`, validate subject/description/category, and use fixed empty search_path.

No customer data, order data, or payout data was changed. This is a privilege hardening only, not an end-to-end support UI test.
