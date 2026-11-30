# Product catalogue access hardening (2026-11-30)

## Finding

The public product, image, and variant tables had table-level write grants to anon/authenticated, but no direct INSERT/UPDATE/DELETE policies. RLS therefore blocked direct row writes; however, the grants were unnecessarily broad and made the boundary harder to reason about.

The three public catalogue SELECT policies also did not enforce active category / launch category restrictions consistently. This could let direct table reads expose products, variants, or image URLs that the filtered public catalogue RPC intentionally excluded.

## Production changes

1. Rebuilt public SELECT policies for `products`, `product_images`, and `product_variants` to require:
   - active product and active category,
   - non-food product,
   - active, verified Non-Food seller,
   - category is not `electronics`.
2. Revoked all table privileges from `anon` on `products`, `product_images`, `product_variants`, `product_stock_movements`, and `product_change_log`.
3. Revoked direct INSERT/UPDATE/DELETE/TRUNCATE/REFERENCES/TRIGGER from `authenticated` on those five tables. Authenticated SELECT remains subject to RLS.
4. Seller/admin catalogue changes must go through protected RPCs; the seller product, image, variant, and payout functions remain authenticated-only.

## Verification

Effective privileges were re-queried after changes:
- anon SELECT/INSERT false on all five tables;
- authenticated SELECT true on all five tables;
- authenticated INSERT/UPDATE false on all five tables.

The public zone catalogue RPC remains intentionally executable by anon; it returns filtered catalogue JSON and is the public browsing entry point. Product image delivery remains through the dedicated public product-image storage bucket.

## Limits

No UI source was changed. No real seller, product, or order exists yet, so a full seller upload and customer purchase test remains unavailable.
