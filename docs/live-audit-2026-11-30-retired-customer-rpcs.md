# Live audit — retired customer fulfilment RPCs (2026-11-30)

## Change applied to production
Revoked authenticated execution on these customer RPCs:
- `customer_get_delivery_otp(uuid)` — only exposed an OTP for an `inhouse_food` rider delivery.
- `customer_respond_to_rider_wait(uuid, integer)` — only accepted a wait extension for an `inhouse_food` rider delivery.
- `customer_get_pickup_location(uuid)` — only returned a seller pickup location for a `self_pickup` order.

The current marketplace launch scope is non-food, external-courier home delivery only. No orders or shipments currently exist, so there were no active customer deliveries relying on these legacy paths.

## Verification
After the migration, Postgres privilege checks confirmed:
- `anon` cannot execute any of the three functions.
- `authenticated` cannot execute any of the three functions.

The functions remain in the database for historical compatibility; only client execution was revoked. This does not remove legacy food tables or rewrite old records.

## Remaining launch blockers
- Retrieve the full original `index.html` to audit and integrate all live buttons safely; GitHub's connected file reader returns an empty body for the 1.1 MB single-line blob.
- Finish seller frontend integration: multi-image upload and dynamic size/colour/SKU/price/stock variants.
- Remove legacy food UI from the homepage.
- Complete real OTP registration and verification in a browser.
- Courier provider is disabled/not checkout-ready; do not enable checkout before account/KYC, pickup mapping, credentials, live quote, booking, tracking, returns/RTO and COD remittance are tested.
- UPI QR is not configured; COD is enabled in settings but courier remittance is not tested.
- Enable leaked-password protection in Supabase Auth.
- Complete real customer/seller/admin browser acceptance tests.

This is a focused permission hardening change, not launch approval.
