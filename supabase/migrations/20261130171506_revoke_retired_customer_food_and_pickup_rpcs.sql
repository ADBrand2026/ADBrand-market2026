-- Retire customer-facing RPCs that belong only to the removed food-rider or self-pickup flows.
-- The current marketplace is non-food, external-courier home delivery only.
REVOKE EXECUTE ON FUNCTION public.customer_get_delivery_otp(uuid) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.customer_respond_to_rider_wait(uuid, integer) FROM authenticated;
REVOKE EXECUTE ON FUNCTION public.customer_get_pickup_location(uuid) FROM authenticated;
