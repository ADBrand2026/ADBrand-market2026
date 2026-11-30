# AD Brand Market — launch category and checkout guard audit (2026-11-30)

## Changes applied in production

1. Disabled the `electronics` category for the initial launch. `mobile-accessories` remains active; this does not enable phone/laptop listings.
2. Updated `get_public_marketplace_catalog` to exclude electronics and every inactive category. The zone-based public catalogue RPC delegates to this filtered catalogue.
3. Updated `checkout_marketplace_order_v2` so a direct product-ID submission cannot order an item from an inactive category, and explicitly rejects electronics with a launch-scope error.
4. Verified the deployed function definition contains both new checkout rejection checks.
5. Verified category state: electronics inactive; mobile-accessories active.

## Payment and courier readiness snapshot

- COD setting is enabled in platform settings.
- UPI and card settings remain disabled; receiving UPI QR is not configured.
- Shiprocket, NimbusPost and Delhivery One are all disabled and not checkout-ready.
- `get_courier_checkout_readiness()` returns ready=false.
- Checkout RPC independently checks courier readiness and refuses to create orders until Shiprocket is enabled, health-checked within 24 hours, and checkout-ready.
- Therefore, even though the COD configuration flag is on, orders cannot currently be placed. No customer should be told checkout is live.

## Production data snapshot

- Active verified Non-Food sellers: 0
- Active Non-Food products: 0
- Orders: 0

## Validation limits

- New database functions/policies were verified by querying their live definitions and effective privileges.
- GitHub HTML/JavaScript validation workflows passed for the earlier checkout-block commit. The latest Pages deployment for the current HEAD was still running at audit time.
- No end-to-end browser purchase test is possible with zero sellers/products and no courier account ready.
- This is not a claim that the seller dashboard UI, OTP login, courier booking or payouts are fully operational.
