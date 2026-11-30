-- Retire the final authenticated entry point for the legacy in-house food rider reassignment flow.
-- Keep the function definition for historical audit/recovery; it is no longer part of the marketplace.

REVOKE EXECUTE ON FUNCTION public.admin_reassign_food_order_after_pickup(uuid, uuid, text) FROM authenticated;
