# AD Brand Market live audit — 1 December 2026

## Customer UPI reference submission
- The `payments_customer_submit_upi_reference` RLS policy already constrained updates to the authenticated customer's own pending `upi_qr` payment, with a one-time reference submission and a restricted reference format.
- The authenticated role previously lacked column-level UPDATE permission, so the intended customer flow could fail at the database privilege layer.
- Added migration `20261201000000_grant_customer_upi_reference_submission.sql` granting UPDATE only on `payments.transaction_reference`.
- Verified: authenticated can update `transaction_reference`; cannot update the entire payment row, `status`, or `amount`.
- Manual payment approval remains admin-only and writes an audit log. A submitted reference does not itself mark a payment paid.

## Storage checks
- Product image bucket `adbrand-product-images` is public-read by design, accepts JPEG/PNG/WEBP, and has an 8 MiB object limit.
- Upload policy requires authenticated seller identity, active profile, active seller profile, verified seller, and a storage path prefixed by the user's auth UUID.
- Private documents bucket has owner-scoped access and active-admin read policy.

## Marketplace scope and operational readiness
- Food and grocery categories are inactive; electronics, mobile phones and computers/laptops are inactive.
- Courier providers Shiprocket, NimbusPost and Delhivery One are all disabled and not checkout-ready. Checkout must remain blocked until an actual provider account, pickup and health check are configured.
- Current live data count: 0 verified non-food sellers, 0 active non-food products, 0 active variants, 0 orders. End-to-end marketplace transactions cannot yet be tested.

## Function hardening
- Checked all public SECURITY DEFINER functions: each has an explicit function-level `search_path` setting.
- The remaining Supabase SECURITY DEFINER advisor count should be treated as a review queue, not blindly fixed by revoking legitimate customer/seller/admin RPC access.

## Remaining launch blockers
- Frontend seller form still exposes only one image and four non-food variant rows despite backend support for up to eight images and 80 variants.
- Seller payout overview is read-only; UPI payout destination can be saved but remains pending verification; no automatic transfers are enabled.
- OTP verification, customer checkout, courier booking, refunds/returns and actual payouts still require real account/device/provider testing.
