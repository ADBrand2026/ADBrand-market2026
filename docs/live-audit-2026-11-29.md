# AD Brand Market — live audit 2026-11-29

Point-in-time audit of the connected production Supabase project and GitHub Pages source. This is not a launch approval.

## Production state
- Supabase project: ACTIVE_HEALTHY, Mumbai region (ap-south-1).
- 95 public tables; RLS enabled on all 95.
- 2 Auth users, 1 phone-confirmed user, 1 active admin profile, 2 customer profiles.
- No seller profiles, products, orders or payment records exist yet.
- Shiprocket, NimbusPost and Delhivery One are disabled; none has a successful health check.
- Courier checkout readiness returns ready=false. Database order creation stays blocked until courier setup is verified.
- COD setting is enabled. UPI and card are disabled. UPI QR config has no QR image, UPI ID or account name.

## Changes applied and verified on 2026-11-29
- Disabled Food, grocery, Mobile Phones and Computers/Laptops categories in production.
- Seller type constraint permits only non_food.
- Added a private database trigger that rejects Food and retired high-cost phone/laptop categories on product insert/update, even if a category is reactivated. Rollback-only test inserts confirmed all three categories are rejected and no test products were retained.
- Disabled UPI in payment_methods until the owner provides the real QR/UPI ID.
- Added a narrow RLS read policy on platform_settings for only payment_methods and payment_upi_qr. Tested under anon role: exactly those two rows are visible; other platform settings remain private.
- Revoked browser execute grants on legacy rider/food/self-pickup and delivery service-area RPCs. Read-back confirmed the targeted legacy functions are not executable by anon/authenticated.
- Revoked anon access to get_courier_checkout_readiness; authenticated callers can only read the readiness boolean/message.
- Deployed checkout-validate Edge Function version 7; it rejects every cart except NON_FOOD.
- Updated storefront to remove phone promotion and remove phone/laptop category options. Food and delivery-partner UI is removed/hidden by the live launch-scope cleanup.
- GitHub Actions HTML, storefront and inline-JavaScript checks passed for latest commit 2b96536f. GitHub Pages build succeeded and deployment was in progress at last check.
- robots.txt allows crawling and points to the repository sitemap; sitemap contains the canonical storefront URL.

## Security review
- All 95 public tables have RLS enabled.
- Three RLS-protected internal tables have no client policies: india_postal_pincode_cache, order_delivery_otps and product_vertical_registry. These are intentionally service-side only.
- Only one public SECURITY DEFINER function is anon-executable: get_public_marketplace_catalog_for_zone. Its output is restricted to active, verified Non-Food catalogue fields (product details, variants, public images, seller shop name/city/state and ratings); it does not return seller/customer phone numbers or street addresses.
- Supabase Security Advisor reports 52 authenticated SECURITY DEFINER warnings, one intentional public catalogue function warning, and one leaked-password protection warning. Admin-prefixed functions sampled require active admin; seller/order functions sampled bind operations to the authenticated owner. Retired delivery/rider functions have no browser execute grants. Full negative testing of every remaining RPC is still required; do not globally revoke grants without dependency review.
- Leaked-password protection is still disabled and requires a project Auth security setting change.

## Remaining launch blockers
1. Courier account/KYC, wallet, pickup locations, API credentials, PIN serviceability, live quote, booking, AWB, tracking, cancellation, returns/RTO and COD remittance tests.
2. Real customer and seller OTP registration/login test. No paid OTP was sent during this audit.
3. Owner must supply the exact UPI QR image and UPI ID/account name before UPI can be enabled; independently verify UTR/bank receipt before marking payments paid.
4. Create and approve at least one real seller and product; verify pickup address, parcel measurements, payout beneficiary and seller workflow.
5. Complete end-to-end customer order, courier, payment, delivery tracking, cancellation and return tests.
6. Test all customer/seller/private-admin controls on mobile and desktop, including unauthorized-user attempts.
7. Enable leaked-password protection and complete the remaining RPC security review.
8. Independently confirm the deployed public Pages URL over HTTP and check search indexing separately.

## Release decision
NOT READY FOR PUBLIC CUSTOMER LAUNCH. No seller/product/order/payment/courier flow has passed a complete real-world end-to-end test. Keep checkout disabled until courier readiness is verified.
