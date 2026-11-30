# Live audit — PIN lookup hardening and marketplace readiness (2026-11-30)

## Change applied to production

- Added `private.pin_lookup_rate_limits`, keyed by a SHA-256 digest of the client IP combined with the server-only Supabase service key. Raw IP addresses are not stored.
- Added `public.consume_pin_lookup_rate_limit(text)`; service-role only, fixed ten-minute buckets, maximum 12 attempts per client key, and stale rows older than two hours are pruned during requests.
- Updated and deployed `lookup-indian-pincode` Edge Function to check the shared database limit before cache/upstream work. It returns HTTP 429 after the threshold and fails closed with 503 if the rate-limit check or trusted IP extraction is unavailable.
- Edge Function deployment: version 6, active.
- Production migration history records:
  - `20261130165640_add_durable_pin_lookup_rate_limit`
  - `20261130165647_use_jwt_role_claim_for_pin_rate_limit_guard`
- GitHub source synced under `supabase/functions/lookup-indian-pincode/index.ts` and matching timestamped migration files.

## Verification

- Production table and function exist.
- `private` schema usage is denied to `anon` and `authenticated`, granted to `service_role`.
- Rate-limit function EXECUTE is denied to `anon` and `authenticated`, granted to `service_role`.
- A direct SQL test from the administrative SQL runner was denied by the service-role-only guard, as intended; an end-to-end HTTP test through the deployed Edge Function is still required to prove trusted gateway IP headers and service-role JWT claim propagation in the live runtime.
- No checkout, seller product upload, OTP verification, courier booking, payment settlement, or refund end-to-end test is claimed.

## Marketplace / seller-panel benchmark review

Meesho's published supplier onboarding describes product/catalog upload, inventory and order management, shipping, and bank settlements; its public guide says payments are deposited on a seven-day cycle after delivery. That is a benchmark, not a setting copied into AD Brand Market. AD Brand Market must not promise a payout cycle until the platform has a verified settlement ledger, bank verification, and a tested payment process.

For clothing and footwear, the seller workflow should support multiple product photos, size/colour variants, SKU-level stock and price, low-stock/out-of-stock states, order acceptance/packing, shipping label/tracking, cancellations, returns/RTO, support tickets, and a settlement statement. The backend contains many seller RPCs, but the live seller UI remains unverified/incomplete until the full `index.html` can be inspected and browser-tested.

## India compliance items to finish before broad public launch

The official 2026 amendment announcement says the amended Consumer Protection (E-Commerce) Rules come into force on **1 January 2027**. It highlights seller/product disclosure, return/refund/warranty/delivery/payment details, search-result transparency, clear sponsored-listing labels, 30-day prior-price disclosure for announced discounts, invoice seller-name visibility, dark-pattern compliance and annual self-audit, plus National Consumer Helpline convergence.

Before public launch, AD Brand Market still needs its real legal/platform name and principal address, customer-care and grievance-officer contact details, seller business/address/contact disclosures, visible return/refund/shipping/payment policies, seller grievance details, and a documented process for complaint acknowledgement within 48 hours and resolution within one month. Do not publish invented legal identity, address, officer, or support contacts. Customer sign-in can remain phone-first; statutory platform support contact details are a separate matter.

## Still blocked / not certified

- Seller frontend integration and browser button testing: blocked by incomplete retrieval of the 1.1 MB `index.html`.
- OTP: deployed hook exists, but the website verification-to-account flow is not end-to-end verified.
- Courier: all providers remain disabled/not checkout-ready; keep checkout blocked until a provider account, KYC, pickup address, prepaid/COD, reverse pickup, webhooks and test shipment are genuinely working.
- UPI QR: not configured; manual payment verification must remain explicit.
- Payout: no automatic bank/UPI transfer; payout estimates are not actual transfers.
- Auth leaked-password protection: still requires enabling in Supabase Auth settings.
- PIN rate-limit: database permissions and deployed code are verified, but a live HTTP threshold test is pending.

## References reviewed

- Meesho supplier onboarding and panel overview: https://supplier.int.meeshogcp.in/how-it-works
- Government of India / PIB announcement of the 2026 E-Commerce Rules amendment and 1 January 2027 commencement: https://www.pib.gov.in/PressReleasePage.aspx?PRID=2308759&lang=2&reg=48
- Consumer Protection (E-Commerce) Rules, 2020 text: https://thc.nic.in/Central%20Governmental%20Rules/Consumer%20Protection%20%28E-Commerce%29%20Rules%2C%202020.pdf
