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
- GitHub Actions HTML, storefront and inline-JavaScript checks passed for latest storefront commit 2b96536f. The later docs-only commit fde9696a also passed its checks. Latest GitHub Pages build and deployment job both completed successfully.
- robots.txt allows crawling and points to the repository sitemap; sitemap contains the canonical storefront URL. Successful Pages deployment does not itself prove Google indexing.
- Reviewed active Edge Function source for checkout validation, OTP Flow SMS hook, courier webhook and private admin portal. OTP hook verifies Supabase's signed Auth Hook payload before sending; no paid SMS was sent during this audit. Retired Shiprocket webhook endpoint returns HTTP 410; courier-events uses a configured x-api-key check.
- Final inventory query confirmed: zero active prohibited categories, zero active prohibited products, zero active verified sellers, zero active products, zero orders and zero payments. Payment methods remain COD=true, UPI=false, card=false.
- Tested unauthenticated RPC execution as the authenticated database role: admin courier configuration and customer cart calls both failed with "Sign in required". Tested public zone catalogue as anon: it returned an array response without exposing private account records.

## Security review
- All 95 public tables have RLS enabled.
- Three RLS-protected internal tables have no client policies: india_postal_pincode_cache, order_delivery_otps and product_vertical_registry. These are intentionally service-side only.
- Only one public SECURITY DEFINER function is anon-executable: get_public_marketplace_catalog_for_zone. Its output is restricted to active, verified Non-Food catalogue fields (product details, variants, public images, seller shop name/city/state and ratings); it does not return seller/customer phone numbers or street addresses.
- Supabase Security Advisor reports 52 authenticated SECURITY DEFINER warnings, one intentional public catalogue function warning, and one leaked-password protection warning. Static screening found auth.uid() checks in the authenticated callable functions; admin-prefixed functions also include an active-admin gate. This is not a substitute for a full per-function authorization and ownership test with real customer/seller/admin sessions. Do not globally revoke grants without dependency review.
- Leaked-password protection is still disabled and requires a project Auth security setting change.
- Performance Advisor reports unused indexes and multiple permissive policies. With no real seller/product/order traffic yet, unused-index warnings are expected and indexes must not be dropped without workload evidence. Multiple permissive policies are an optimization warning, not by themselves proof of a data leak.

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


## Additional authorization review — 2026-11-29 (read-only)
- Re-ran Supabase Security and Health Advisors after the production changes. Health Advisor returned no findings. Security Advisor still reports the expected 3 service-only RLS tables, 1 intentionally public catalogue SECURITY DEFINER RPC, 52 authenticated SECURITY DEFINER RPCs, and leaked-password protection disabled.
- Read-only catalog scan of all 52 authenticated-callable SECURITY DEFINER functions: all 52 have a fixed function-level search_path; none uses dynamic EXECUTE or FORMAT-based SQL construction.
- 50 of the 52 functions contain an auth.uid() identity check. The two exceptions are the public zone catalogue RPC (which intentionally serves anonymous storefront browsing) and get_courier_checkout_readiness(), which returns only a boolean readiness state and a generic message; it does not return provider credentials.
- All 19 authenticated-callable admin-prefixed functions contain an active-admin authorization gate. This was a static source check, not a substitute for negative tests using real non-admin and admin JWT sessions.
- No function grants were changed during this additional review. Broadly revoking authenticated EXECUTE would break customer, seller and admin workflows.
- Remaining limitation: real customer/seller/admin session tests, OTP end-to-end, live courier booking and payment tests still require real provider/account participation. Leaked-password protection still needs the Supabase Auth dashboard setting.


## Courier vendor due diligence — OneXShip (2026-11-29)
- Reviewed the provider's public pricing and integrations pages after the owner submitted a contact enquiry.
- The public Starter plan is ₹0/month and lists a COD facility, 50 shipments/month and 5 courier partners. The same pricing page lists "COD + Prepaid Remittance" and "API Support" under the ₹499/month Professional plan, not the free Starter plan. Therefore, do not assume the free plan provides AD Brand Market's required prepaid/COD settlement workflow or API integration.
- OneXShip's integrations page advertises a custom REST API, but plan-level entitlement must be confirmed in writing before implementation.
- Public pricing/integration pages do not establish that KYC is waived, that a minor can be the account holder, or that there is no mandatory identity/bank verification for COD settlement. Provider support must answer these questions explicitly.
- Contact enquiry submitted by the owner; no provider response or written confirmation received at audit time. No account was created, no recharge was made, and no credentials were obtained.
- Decision: OneXShip remains an unverified lead, not an approved courier integration. Keep checkout disabled; do not buy the ₹499 plan or recharge until KYC/age eligibility, COD settlement, prepaid handling, API entitlement, and all forward/RTO/return charges are confirmed.
- Public pages reviewed: https://www.onexship.in/pricing and https://www.onexship.in/integrations


## Storefront visual and source review — 2026-11-29
- Added a lightweight motion-polish layer to the live storefront: hero entrance, product-card reveal/hover, shortcut and mobile navigation feedback, and a subtle primary-action sheen.
- The new effects respect prefers-reduced-motion: reduce; the change does not alter checkout, payment, auth or courier logic.
- Verified the motion stylesheet is placed immediately before the actual closing body tag, outside the legacy explanatory HTML comment.
- Static source scan found 853 HTML id attributes and 107 inline onclick attributes. Three duplicate-id matches are generated template strings used for runtime rendering, not three confirmed duplicate static DOM IDs. The 50 inline handler function names scanned all have a matching declared function/window assignment.
- The public launch cleanup hides/removes the Food, in-house delivery-boy and self-pickup surfaces and legacy demo modules. Older code for these retired modules remains in the large single-file source; it is not being treated as deleted. Continue to enforce the backend non-food-only guard and never rely on CSS hiding as authorization.
- GitHub Actions for the corrected motion commit a36bd9f11c400a4b76e67496c9cb788da66856d6: HTML validation, storefront HTML/JS validation and inline-JavaScript syntax validation all passed. The later Pages deployment run 46283263356 also completed successfully: build, build-status report and deploy jobs all succeeded.
- Manual browser click-through on real mobile/desktop devices has not been performed. Static checks do not prove every user journey works.
- Performance Advisor currently reports 13 RLS init-plan warnings, 75 unused-index notices and 33 multiple-permissive-policy notices. No indexes or policies were changed: removing them without workload and authorization analysis could degrade or break production.


## Final check — 2026-11-29
- Confirmed GitHub Pages workflow run 46283263356 has completed successfully. Its build, report-build-status and deploy jobs all have conclusion=success.
- The Pages URL could not be independently fetched by the available external HTTP inspection service during this audit. Therefore, deployment success is confirmed at GitHub Actions level, but a successful public-browser response is not claimed.
- No further storefront code was blindly changed in this final pass: the GitHub connector returned the current index.html blob metadata but no file body, so editing a large production single-file app without being able to inspect the exact source would risk breaking customer/seller flows.
- Final release status remains NOT READY FOR PUBLIC CUSTOMER LAUNCH until the remaining launch blockers above are completed and real-device/live-provider tests pass.


## Final feature-gap and India marketplace compliance checklist — 2026-11-29
This section separates required marketplace capabilities from what has actually been verified. A requirement listed here is not a claim that the current storefront already implements it.

### Customer-facing capabilities to verify before opening orders
- Product discovery: keyword search, category navigation, relevant filters, price/rating sorting, clear empty states and pagination or load-more.
- Product detail: multiple images, accurate title/description, variant selection, available stock, seller identity, total price and delivery estimate/serviceability, country of origin, warranty/guarantee and return eligibility.
- Shopping: persistent cart, quantity updates, remove/save-for-later, wishlist, clear item/quantity/price/delivery/tax total before confirmation, explicit final order confirmation (no preselected consent).
- Account: phone OTP sign-up/login, logout, session expiry, profile, saved addresses, address edit/delete/default selection, account data access/deletion request channel.
- Orders: confirmation/receipt, order list/details, shipment/AWB tracking, cancellation eligibility, return/replacement/refund request, status history and customer support.
- Trust/support: visible customer-care contact, grievance officer contact, complaint form/reference number, privacy notice, terms, shipping, cancellation, returns/refunds, payment and seller policies.
- Do not display a payment mode as available unless it is actually configured and tested. Current state remains COD enabled in settings but checkout is blocked; UPI and card are disabled.

### Seller-facing capabilities to verify before onboarding real sellers
- Seller registration and approval state, identity/business details collected only as legally and operationally required, seller terms and policy acceptance, support contact.
- Shop profile and public seller identity; pickup/return address and serviceable PIN codes; bank/payout details handled securely and verified before settlement.
- Product create/edit/draft/submit, image upload, category validation, price/MRP/discount history, stock/inventory, SKU, variants, parcel weight/dimensions, country of origin, warranty and return eligibility.
- Seller order queue, order detail, accept/decline rules, packing/ready-to-ship handoff, courier/AWB/tracking, cancellation, return/RTO handling, payout ledger and reconciliation.
- Seller dashboard must not expose another seller's products, orders, customer addresses, phone numbers or payout details.

### Private admin capabilities to verify
- Private admin-only access (no public admin registration or navigation), active-admin authorization on every privileged operation.
- Seller approval/suspension; product moderation/category controls; complaint/dispute queue; order/refund oversight; courier configuration and webhook health; payment/COD reconciliation; payout reconciliation; audit log and role management.
- Ability to suspend fraudulent listings/sellers and retain a reason/history; never edit customer payment status merely from a screenshot or client-side claim.
- Operational alerting for failed OTP, failed checkout, courier webhook errors, COD remittance mismatch and refund SLA breach.

### India marketplace compliance work due before 1 January 2027
The Consumer Protection (E-Commerce) (Amendment) Rules, 2026 are notified and come into force on 1 January 2027. Official PIB summary and Gazette were checked during this audit. Before public marketplace operation, obtain appropriate legal review and implement the provisions that apply to this business model:
- Clearly display the platform's legal name, principal business address, website details, customer-care contact and grievance-officer contact.
- Grievance officer workflow: acknowledge within 48 hours, provide the complainant a copy of the recorded complaint, and redress within one month; join the National Consumer Helpline convergence process as required by the amendment.
- Seller details and product disclosures: business name, geographic address, customer-care contact and other required seller details; returns/refunds/exchange/warranty, delivery/shipment, payment modes and other product facts; imported goods require importer/country-of-origin disclosures as applicable.
- Explain the main ranking parameters in plain language; do not manipulate search results; label sponsored listings clearly.
- If a discount is advertised, retain price history and show the prior price (lowest price in the preceding 30 days) alongside the reduced price.
- Seller name must be clearly shown on invoices at the same font size as the platform name.
- Perform annual dark-pattern self-audit and display the required certificate; avoid deceptive urgency, hidden charges, forced add-ons, preselected consent and obstructive cancellation/returns.
- Review restrictions on marketplace use of consumer information and bundled unrelated fees; obtain express affirmative consent where required.
- DPDP Rules 2025 have phased commencement; build clear purpose-specific privacy notices, data minimisation, secure retention/deletion and user-rights workflows ahead of the applicable commencement dates. Confirm exact applicability and dates with qualified Indian counsel.

### Evidence and limits of this Google/web review
- Search results returned official 2026 amendment material and the official Gazette; they did not return a usable indexed copy of the AD Brand Market storefront. Direct external page retrieval also failed in the available inspection service. This is not proof that Google has de-indexed the site.
- The connected GitHub file reader returned the current index.html blob SHA but an empty file body in this session. Therefore, this pass did not certify the presence or absence of each individual customer/seller button, and no speculative edit was made to the large production HTML/JS file.
- The GitHub Pages deployment job was verified successful. That proves deployment job success, not that every live browser interaction works.
- Treat the customer, seller and admin lists above as the final acceptance-test checklist, not as a claim that each feature is implemented. The release decision remains NOT READY FOR PUBLIC CUSTOMER LAUNCH until live-device and provider end-to-end tests pass.


## Follow-up marketplace feature implementation — 2026-11-29
- Recovered the exact 989 KB storefront source from its Git blob after the file-content wrapper returned an empty body. Reviewed customer/seller markup, active catalogue logic, seller order rendering, return-request RPCs and legacy UI cleanup before editing.
- Added a Seller Studio **Returns & RTO Operations** section with a manual refresh action. It shows the seller's own customer return requests (order code, product/variant, quantity, reason, status and Admin note) and courier RTO/returned shipment status, AWB and reported RTO/reverse charges.
- Added the seller-scoped RPC `seller_get_return_operations()`. It requires a signed-in active Seller profile and active Non-Food seller profile; the query is filtered by the seller's own `order_items.seller_profile_id` / shipment seller profile. It returns no customer phone number, street address, bank data or other seller's records.
- RPC security: `SECURITY DEFINER` with empty fixed search_path; EXECUTE revoked from PUBLIC and anon, granted only to authenticated. Read-back confirmed anon cannot execute and authenticated can. An unauthenticated invocation test returned the expected “Sign in required” rejection. Real seller JWT / row-isolation test remains pending because production currently has zero active verified sellers.
- The seller Returns/RTO panel is deliberately read-only. It does not approve a return, schedule reverse pickup, confirm returned goods or issue a refund. Those actions require Admin review and a verified courier/payment process.
- Added source-controlled SQL at `supabase/migrations/20261129221500_seller_return_rto_readonly_workspace.sql` matching the applied database function.
- Strengthened the storefront's first-launch category guard to remove phone/smartphone/computer/laptop categories by both category slug and visible option label, rather than relying only on exact slug matches. This does not remove mobile accessories.
- Re-ran Supabase Security Advisor: existing service-only RLS and public catalogue warnings remain; authenticated SECURITY DEFINER count is now 55 because of the new seller RPCs. Both new functions are intentionally authenticated-only, require an active Non-Food seller profile, and use fixed empty search_path. Health Advisor returned no findings.
- GitHub source commits: storefront update `f54bbfad7363fdd25a8da3609c9c4f3af965b7cc`, category guard correction `959dd4580541acde2ee517cc7ffc45e0178be240`; SQL migration file commit `754c4118e55c1b17f731138e43b030327801211e`.
- GitHub Actions checks for these newest commits were not yet available at the time this note was written; do not claim deployment or browser verification until those checks complete.
- Launch status remains NOT READY: no verified seller, products, orders, payments or live courier integration exists yet, and no full customer/seller/admin live-session test has passed.


## Seller support centre follow-up — 2026-11-29
- Added a Seller Studio Support Centre with ticket creation, category selection, and read-only ticket/message history so sellers can see Admin responses and status.
- Added `seller_create_support_ticket(...)` and `seller_get_support_workspace()`. Both require a signed-in active Seller profile and active Non-Food seller profile. Optional order references are ownership-checked against the seller's own order. Ticket history is filtered by the current auth user; message output includes role and text only.
- Both RPCs use SECURITY DEFINER with an empty fixed search_path; EXECUTE is revoked from PUBLIC/anon and granted to authenticated only. Read-back confirmed anon cannot execute and authenticated can. Unauthenticated invocation of the workspace RPC was rejected with “Sign in required.” No seller JWT session or live ticket submission test is possible yet because there are no active sellers.
- Added source-controlled SQL at `supabase/migrations/20261129223500_seller_support_ticket_workspace.sql` matching the applied database functions.
- Supabase Security Advisor after both seller RPC additions: 3 intentional service-only RLS tables, 1 intentional public catalogue SECURITY DEFINER warning, 55 authenticated SECURITY DEFINER warnings (all require per-function authorization review; do not treat the count alone as proof of a vulnerability), and leaked-password protection disabled. Health Advisor returned no findings.
- Latest storefront source commit for the Returns/RTO + Seller Support UI: `13c4876d620a6fa13f5fc03d342115675ffd083d`; seller support SQL migration file commit: `4c71a71939738fca6778c3f45e00f9d4bfdc3b4e`.
- GitHub Actions status for the newest push commits is not yet visible through the connected status endpoint; public deployment and real-device interaction are not claimed.


## Admin after-sales review queue — 2026-11-29
- Inspected the actual separate Private Admin Edge Function portal (not the public storefront). It already had Returns/Refunds/Complaints/Support queues and the Admin review RPC actions; this was confirmed in its deployed HTML and code. A duplicate Admin panel briefly added to the storefront was removed so there is only one real Admin portal.
- Updated the actual Private Admin portal to Non-Food-only operations: removed visible Food zone/rider dispatch, legacy rider COD handover, delivery incident and rider penalty cards; limited applications and verification to Non-Food sellers; limited the account directory to Customers and Non-Food Sellers; limited the product inventory view to non-food products; and excluded legacy in-house-food/self-pickup orders from the live operations list.
- Existing Admin actions remain in the private portal: return approve/reject/mark received/queue refund review/close; support status/priority updates with an optional Admin reply. The UI explicitly warns that return approval does not book reverse pickup and refund review does not transfer money.
- The underlying Admin RPCs were inspected: both require an active Admin profile (role admin or is_admin), are SECURITY DEFINER with fixed empty search_path, and cannot be executed by anon. Negative unauthenticated invocation checks for both RPCs were rejected as expected. This does not replace testing with a real Admin JWT session.
- Private Admin Edge Function `ad-brand-private-admin` deployed successfully as version 18 (verify_jwt remains false because the function performs its own bearer-session and active-admin verification). Admin HTML inline script passed a compile-only JavaScript syntax check before deployment.
- Seller navigation now has direct Returns/RTO and Support shortcuts. Seller payout overview already existed as a read-only estimate; its current RPC explicitly says illustrative 5% commission only, no settlement creation and no money movement. Do not present that estimate as an actual payout.
- JavaScript syntax validation of all 47 inline script blocks in the latest index.html passed using a compile-only check. No runtime/browser interaction or Pages deployment is claimed.
- Latest storefront commit: `c718af3340941cef6535c2c3993614de74fa0c97`. Latest index.html blob: `b5910903327f547f4cfcd7dc3b69799f1e494266`. The duplicate Admin panel was removed; Seller Returns/RTO and Support navigation shortcuts remain.
- Launch remains NOT READY until actual customer/seller/admin sessions, provider-backed courier booking and tracking, verified payment flows, refunds, and mobile/desktop end-to-end tests pass.


## Private Admin Non-Food-only cleanup — 2026-11-29
- Deployed `ad-brand-private-admin` Edge Function version 17 and then version 18 successfully. Version 18 is the active deployed version at the end of this pass.
- Admin portal now shows only Non-Food Seller applications and verification, Customer/Non-Food Seller account directory, non-food product inventory, external courier shipments, manual UPI verification, live orders excluding legacy in-house-food and self-pickup fulfillment, and existing returns/refunds/complaints/support queues.
- Removed the visible Admin cards for Food service zones/rider dispatch, legacy COD cash handover for food rider/self-pickup, delivery incidents/customer waiting, and rider cancellation penalties. These legacy database functions/tables were not dropped; removing old database objects without a dependency audit would risk breaking unrelated historical records.
- Seller application review now filters requested_role=seller and seller_type=non_food. Seller verification queue filters non_food. Account directory filters customer/seller. Product inventory filters is_food=false and seller_type=non_food.
- Admin HTML JavaScript passed compile-only syntax validation before deployment. Actual Admin OTP sign-in and live UI action testing remain pending.


## Seller settlement visibility in Private Admin — 2026-11-29
- Deployed Private Admin Edge Function version 19 (active). Added a read-only Seller Settlements & Payout Readiness section to the actual separate Admin portal.
- The section lists settlement period, gross, commission, refund adjustments, net settlement record, settlement status, paid_at and seller payout method/verification status. It intentionally does not select or display payout_details/bank account/UPI identifiers.
- No create-settlement, approve-payment, mark-paid or bank-transfer action was added. A stored `paid` status is not proof of a bank transfer; Admin must reconcile separately against the actual bank statement.
- `seller_get_payout_overview` remains an illustrative read-only estimate, not a real payable balance; its hard-coded 5% is explicitly illustrative only. No payout settings, payout rates or seller funds were changed.
- Admin HTML script passed compile-only syntax validation before version 19 deployment. Live Admin login and real settlement rows remain untested; currently there are no live orders or settlement records.


## Final production-state snapshot — 2026-11-29
- Direct read-only Supabase query: 2 active customer profiles; 0 active verified Non-Food sellers; 0 active Non-Food products; 0 orders; 0 payment records; 0 seller settlement records.
- Courier provider config: Shiprocket, NimbusPost and Delhivery One are all disabled, never health-checked and not checkout-ready.
- Payment settings: COD flag is true, UPI false, cards false. UPI ID, account name and QR image are unset. Checkout remains blocked by courier readiness, so the COD flag alone does not mean customers can place COD orders.
- Latest storefront source compile-only check: all 46 inline script blocks compiled without syntax errors. Latest index.html blob `b5910903327f547f4cfcd7dc3b69799f1e494266`.
- Private Admin Edge Function version 19 is ACTIVE; its inline dashboard script also passed compile-only syntax validation.
- GitHub Pages public URL could not be verified with the available public fetch, and the latest Pages deployment workflow result was not available from the connected status endpoint. No live browser or phone-device testing is claimed.


## Seller workspace server-side Non-Food boundary hardening — 2026-11-29
- Updated `seller_get_workspace()` with server-side checks requiring an active Non-Food seller profile; its product payload excludes `is_food=true` products and its order payload includes only `fulfillment_mode='external_courier'` orders. This avoids relying solely on storefront-side filtering for legacy Food/Self Pickup data.
- Updated `seller_update_catalog_product(...)` to require an active Non-Food seller profile and to match only that seller's non-food product (`is_food=false`) before editing. Existing ownership check remains.
- Both SQL migrations applied successfully. Read-back verification confirms SECURITY DEFINER remains enabled with fixed empty search_path on both functions and the Non-Food guards are present.
- Storefront seller workspace also filters food products and shows only external-courier orders. Updated `index.html` blob `3c8f5f3c7bf775f9c114ea2086459d458f0eb0f2`, commit `8269bfdb2c7a32d9a10230f5e908543bee147831`. All 46 inline scripts passed compile-only syntax validation.
- No live seller JWT or actual order data exists to exercise the new guards end-to-end; zero active verified sellers/products/orders remain the current production snapshot.


## Additional seller RPC boundary hardening — 2026-11-29
- Applied further SQL migrations to `seller_update_catalog_variant`, `seller_set_shop_open`, and `seller_get_payout_overview`: each now requires an active Non-Food seller profile; variant edits match only that seller's `is_food=false` product; payout estimate counts only external-courier delivered orders and their external-courier shipping costs.
- Applied migrations to `seller_get_return_operations` so customer returns and RTO rows are restricted to external-courier Non-Food seller orders, and to `seller_create_support_ticket` so any linked order must be that seller's external-courier order.
- Read-back check confirms these seller RPCs are SECURITY DEFINER with fixed empty search_path, anon cannot execute them, and authenticated execution is retained. Non-Food seller guards are present on all relevant seller workspace/product/variant/shop/payout/returns/support functions.
- No live seller JWT or live shipment/return/payout records are available for end-to-end action tests; no settlement or transfer was initiated.


## Final seller workflow hardening addendum — 2026-11-29
- Further migrations applied successfully: `seller_update_catalog_variant` now requires Non-Food seller and only edits that seller's non-food product; `seller_set_shop_open` is restricted to active Non-Food sellers; `seller_get_payout_overview` only calculates illustrative delivered totals/courier charges for external-courier Non-Food orders.
- `seller_get_return_operations` now returns only external-courier, non-food order returns and external-courier RTO records. `seller_create_support_ticket` only permits linking the seller's external-courier order.
- Read-back privilege checks: anon EXECUTE=false and authenticated EXECUTE=true for seller workspace, product/variant updates, shop toggle, payout estimate, return operations and support ticket creation. All remain SECURITY DEFINER with fixed empty search_path.
- This is defense-in-depth on top of the client-side Seller workspace filter. It does not constitute a live customer/seller test because there are currently no verified sellers or orders.


## Phone-only checkout and payment-setting enforcement — 2026-11-30
- Removed the checkout email input and all storefront references to `adCheckoutEmail`; checkout now validates verified mobile, name, complete street/house/area address, city, state and six-digit PIN without asking for email.
- Updated `checkout_marketplace_order_v2`: email is optional if ever supplied, not a checkout prerequisite. `customer_addresses.email` is nullable. Function remains SECURITY DEFINER with fixed empty search_path; anon EXECUTE is denied and authenticated EXECUTE is retained. Verified-mobile match and active-customer checks remain.
- Added server-side checks against `platform_settings.payment_methods`: COD is accepted only when `cod=true`; UPI QR only when `upi=true`, and existing QR/UPI-ID configuration checks still apply. Storefront payment options now read both settings and disable methods when off or when settings cannot be loaded (fail-closed).
- Current production payment settings remain COD=true, UPI=false, Cards=false; QR/UPI ID/account name are not configured. This does not enable live checkout because courier readiness is still false.

## Seller onboarding simplification and PIN lookup cache — 2026-11-30
- Seller onboarding now forces `seller_type='non_food'`. Business registration number, GSTIN, business proof, shop photo and shop address proof are optional; applications still remain pending until private Admin review/approval. Seller name, mobile, address, city, state and six-digit service PIN remain required. No automatic seller approval was added.
- Updated seller wizard step labels and validation so the two optional shop proof uploads no longer block submission.
- Deployed `lookup-indian-pincode` Edge Function v4 (ACTIVE). It reuses verified postal-directory cache records for 30 days before calling the upstream postal directory, reducing repeated external requests. Existing service-only cache table remains inaccessible to anon/authenticated roles.
- Latest storefront source commits: `662c7a7a2c46d9ef468401a7070f650aff1cd546` (optional seller documents), `89db90f915b65241ffc20fbee5735ab36b177bca` (phone-only checkout), and `1cc5eea89da98e34e5ed0743b7e4c6fa49fe71de` (payment settings synced to UI). Latest `index.html` blob: `1df0b8f44329139957e7eecf3658f4ee97b8f511`; all 46 inline script blocks compile successfully.
- GitHub combined commit status for the latest seller onboarding commit returned no status checks. The Pages URL could not be verified through the available browser check; do not treat these source commits as proof that the live Pages deployment has updated. No live browser/device test was performed.

## Security Advisor review — 2026-11-30
- Security Advisor currently reports 3 RLS-enabled tables with no policies: `india_postal_pincode_cache`, `order_delivery_otps`, and `product_vertical_registry`. This is intentional service-only access: checked table privileges show anon and authenticated have no SELECT/INSERT/UPDATE access on these tables.
- Security Advisor reports one anon-callable SECURITY DEFINER function: `get_public_marketplace_catalog_for_zone`. It is the intentionally public catalogue endpoint; its output is filtered to verified Non-Food products and zone data, without seller phone/street address. The underlying broad `get_public_marketplace_catalog` RPC is not executable by anon or authenticated roles.
- Security Advisor also reports 55 authenticated-callable SECURITY DEFINER functions and leaked-password protection disabled. These warnings require per-function authorization review and the Auth setting still needs dashboard attention; they were not mass-revoked because customer/seller/admin workflows depend on authenticated RPCs. Prior targeted checks retained fixed search_path and ownership/admin guards.
- Performance Advisor still reports 13 RLS init-plan notices, 75 unused-index notices and 33 multiple-permissive-policy notices. No broad index/policy changes were made without query-plan and workload evidence.
- PostgreSQL logs for 2026-11-30 (00:00–20:49 IST) contained 2,995 events and zero error/fatal-like event messages; this is not a substitute for browser or Edge Function end-to-end tests.


## Latest source and production snapshot — 2026-11-30
- Final source correction removes the stale notice that incorrectly said Self Pickup was available. Storefront now states external courier delivery only and that orders remain closed until live courier booking/tracking are enabled. Commit: `22115cb9e6e7b45e3c1639d72527b91cf051d480`; latest `index.html` blob: `69a20e9b45c872fa28a6e2f9bfb2bceeae5fe8b9`.
- Final read-back verification: all 46 inline scripts compile with zero syntax errors; no `adCheckoutEmail` UI references remain; the old Self Pickup-available notice is absent. Checkout RPC read-back confirms optional email, COD/UPI settings gates, verified-phone requirement, courier-readiness gate, fixed search_path, anon EXECUTE denied and authenticated EXECUTE retained.
- `platform_settings` public SELECT policies expose only the `payment_methods` and `payment_upi_qr` rows; this was verified so the checkout UI can read the same flags enforced by the database.
- Latest production snapshot: 2 active customers; 0 active verified Non-Food sellers; 0 active Non-Food products; 0 orders; 0 payment rows; 0 seller settlement rows. Shiprocket, NimbusPost and Delhivery One are all disabled and not health-checked. COD setting is true, UPI and cards are false; QR/UPI ID/account name are unset. Checkout remains blocked by courier readiness and seller pickup readiness.
- Latest GitHub commit combined status returned no CI status checks. Public GitHub Pages deployment and real mobile/desktop browser interactions remain unverified. Do not call the site launch-ready.
