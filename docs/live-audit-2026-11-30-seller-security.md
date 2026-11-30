# AD Brand Market — seller and catalog security follow-up (2026-11-30)

This is a focused follow-up to the 2026-11-29 live audit. It records the production checks and one policy correction made in the connected Supabase project.

## Production correction applied

- Found that `products_active_catalog_read` and `product_images_active_catalog_read` both required active, verified Non-Food sellers and excluded Food products.
- Found that `product_variants_active_catalog_read` was looser: it allowed variants when a seller was Non-Food OR marked open, and did not explicitly exclude Food products.
- Replaced that policy so public variant reads now require: active variant, active product, `is_food=false`, active seller, verified seller, and `seller_type='non_food'`.
- Re-read `pg_policies` after the change and confirmed the exact policy predicate.
- Confirmed RLS is enabled on `products`, `product_variants`, and `product_images`.
- Added matching source-controlled migration: `supabase/migrations/20261130220000_nonfood_variant_catalog_rls.sql`.

## Seller payout and access review

- `seller_get_payout_overview(date,date)` is a read-only statement. It counts delivered external-courier Non-Food orders and recorded seller courier charges. It deliberately returns null commission and null net-payable estimate; automatic payout is false.
- `seller_save_payout_upi(text,text)` accepts UPI ID and account-holder name only for a verified, active Non-Food seller. Saving creates a pending-verification destination; it does not transfer money or guarantee settlement.
- Both functions are SECURITY DEFINER with an empty fixed search_path. Anon EXECUTE is false; authenticated EXECUTE is true.
- Seller Returns/RTO and Support RPCs also remain authenticated-only, SECURITY DEFINER with fixed empty search_path; anon EXECUTE is false.
- Seller payout settings and settlement rows have owner/admin SELECT policies only; no anon read policy was found.

## Current production readiness

- Active verified Non-Food sellers: 0.
- Active Non-Food products: 0.
- Orders: 0.
- Seller settlements: 0.
- Courier providers remain disabled / not verified according to the prior 2026-11-30 production snapshot.
- COD setting is enabled, but checkout remains blocked by courier readiness. UPI and cards remain disabled; QR/UPI details are not configured.
- The storefront `index.html` body could not be retrieved through the current GitHub file-content connector (empty body for the current blob). No speculative storefront replacement was made.
- This pass does not claim a real seller login, payout UI, customer checkout, courier booking, or mobile/desktop browser flow was tested.

## Required before public orders

1. Retrieve and inspect the complete current storefront source before changing seller UI.
2. Test seller onboarding and Admin approval with real accounts.
3. Add and test seller payout destination UI; retain pending-verification state and never imply that saving UPI details sends money.
4. Reconcile the seller earnings UI with the actual RPC response; no commission or net payout can be shown until an approved rate and settlement process exist.
5. Complete real courier setup and end-to-end COD/prepaid tests before opening checkout.
6. Complete real customer/seller/admin session tests, returns/refunds, and phone/mobile browser tests.
