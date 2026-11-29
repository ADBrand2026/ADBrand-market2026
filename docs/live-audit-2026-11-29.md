# AD Brand Market — live audit 2026-11-29

This is a point-in-time technical audit. It is not a production-readiness declaration.

## Confirmed project state
- Supabase project is ACTIVE_HEALTHY in ap-south-1.
- Production project has 95 public tables; RLS is enabled on all 95.
- At audit time, 2 Auth users existed, 1 phone-confirmed user, and 1 active admin profile.
- No seller, product, order or payment records existed at audit time.
- Courier providers were not enabled/health-checked and courier checkout readiness was false.
- Database order creation still blocks checkout until courier readiness is genuinely confirmed.
- COD is the only database checkout payment method presently allowed. No payment gateway or bank settlement integration was confirmed.
- The manual UPI payment verification table/policy exists, but a real QR/UPI collection flow is not activated or proven.

## Changes made 2026-11-29
- First-launch scope remains Non-Food only.
- Food delivery/pickup settings and food categories were disabled in production DB.
- Seller type constraint now allows only non_food.
- Anonymous execution of courier readiness RPC was revoked.
- checkout-validate Edge Function was updated and deployed as version 7; it now rejects all carts except NON_FOOD before checkout.
- Retired rider/delivery-boy, food-order and self-pickup RPCs were revoked from PUBLIC, anon and authenticated; a read-back confirmed all 20 targeted RPCs are no longer executable by anon/authenticated.
- GitHub Actions HTML, storefront and inline-JavaScript validation workflows passed on commit b4193a0e.
- GitHub Pages build and deploy jobs completed successfully for commit b4193a0e; public URL and live HTTP response still need independent verification.
- Retired rider/delivery-boy, food-order-stage and seller self-pickup/service-area RPC execute grants were revoked from PUBLIC, anon and authenticated. Remaining delivery_get_service_areas and delivery_set_service_areas RPCs were also revoked; functions were retained for audit/history.
- Disabled Mobile Phones and Computers/Laptops categories at database level; a private trigger blocks new products assigned to retired Food/Grocery, phone and laptop categories, even if someone reactivates a category.
- UPI was disabled in payment_methods until the owner supplies the real QR/UPI ID; COD remains configured, but order creation is still blocked until courier readiness is enabled.
- Added a narrow public-read RLS policy on platform_settings for only payment_methods and payment_upi_qr. Verified under the anon role that exactly those two rows are readable; all other settings remain private.
- Verified the product-scope trigger with rollback-only test inserts: Food, Mobile Phones and Computers/Laptops inserts were all rejected; no test product rows were retained.
- Updated the live storefront description to remove the phone promotion and added client-side removal of phone/laptop category options. HTML, storefront and inline-JS validation passed on commit 47b974db; Pages deployment for that commit is still being checked.
- GitHub source for checkout-validate was updated to match the deployed function.

## Security advisor findings to continue
- Three internal tables have RLS with no client policies: india_postal_pincode_cache, order_delivery_otps, product_vertical_registry. These appear intentionally service-only; verify Edge Function/service access.
- Public catalog RPC is SECURITY DEFINER and anon-callable. This is intentional only if it returns active public Non-Food catalogue data and no private seller/customer fields; inspect its complete body and test with anon role.
- 74 SECURITY DEFINER functions were previously flagged for authenticated EXECUTE. The warning alone does not prove exploitability: function bodies must enforce auth.uid ownership/role checks. Admin functions sampled include explicit active-admin checks. Seller functions sampled include active seller ownership checks. After retiring the rider/food/self-pickup RPC surface, the authenticated SECURITY DEFINER warning count dropped from 74 to 54.
- Leaked-password protection remains disabled; must be enabled in Supabase Auth dashboard.
- Security Advisor currently reports 52 authenticated SECURITY DEFINER RPC warnings, one intentional public catalogue SECURITY DEFINER RPC warning, and one leaked-password warning. The 52 authenticated functions were reviewed by class: admin functions require active admin; seller/order functions check auth identity and ownership; retired delivery/rider functions have no browser execute grants. Continue deeper per-function negative tests before launch.
- Do not globally revoke SECURITY DEFINER RPC grants without dependency review; doing so could break valid customer/seller/admin workflows.

## Launch blockers
1. Configure and verify courier account/KYC, wallet, pickup locations, API credentials, serviceability, live quotes, booking, AWB, tracking, cancellation, returns/RTO and reconciliation.
2. Verify phone OTP end-to-end on real customer and seller test accounts.
3. Finish the real prepaid UPI QR workflow only after owner supplies the exact QR/UPI ID; verify payment independently before marking paid. Do not treat screenshots as proof.
4. Decide COD remittance beneficiary and reconcile an actual test remittance.
5. Finish seller onboarding, verified pickup address, package dimensions, shipping agreement and payout beneficiary verification.
6. Create at least one approved seller and product, then run an end-to-end test.
7. Browser/device test all customer, seller and private admin controls, including negative permission tests.
8. Enable leaked-password protection and resolve remaining security advisor warnings.
9. Verify GitHub Pages deployment URL and deployed commit.

## Release decision
NOT READY FOR PUBLIC CUSTOMER LAUNCH. No real seller, product, order, payment or courier flow has passed end-to-end testing.
