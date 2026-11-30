# AD Brand Market — additional marketplace hardening (2026-11-30)

This follow-up records the latest production changes made after the catalogue access review.

## Product creation scope

- Strengthened `private.enforce_launch_product_scope()`.
- Product writes now reject food, inactive categories, electronics, mobile phones and computers/laptops at the database trigger boundary.
- Product category must exist and be active, including writes performed by privileged RPCs.

## Owner RLS performance

- Updated 13 customer, seller, profile, support, notification and delivery owner policies to use scalar `(select auth.uid())`.
- Verified policy definitions now use the scalar subquery form.
- The Supabase performance warning for per-row auth.uid() initialization plans no longer appears. Remaining performance warning category is multiple permissive policies; those include intentional owner + admin or public + admin read paths and were not blindly merged.

## Remaining security notices

- One anonymous SECURITY DEFINER warning remains for `get_public_marketplace_catalog_for_zone`. It is intentionally public for storefront browsing; it returns only filtered non-food catalogue fields and seller public shop/city/state fields. The underlying base catalogue function itself is not executable by anon.
- Leaked-password protection remains disabled in Supabase Auth and needs the dashboard setting enabled.
- 62 authenticated SECURITY DEFINER function notices remain in the linter. These functions support app RPC workflows; do not revoke them wholesale. Admin RPCs require active admin checks, and customer/seller RPCs require identity/ownership checks. Continue targeted review.

## Launch readiness remains blocked

- Courier readiness is false because provider account, wallet, pickup locations and live API health are not confirmed.
- UPI QR remains unconfigured. COD setting alone does not permit checkout.
- No verified sellers, products or orders are present, so seller onboarding, product upload, checkout, courier booking, payout and return workflows still require real end-to-end testing.
- No frontend HTML was changed in this audit.
