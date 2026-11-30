-- Keep customer profile mutations behind authenticated, ownership-validating RPCs.
-- Authenticated SELECT remains available under the customer owner/admin RLS policies.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER
ON TABLE public.customer_profiles
FROM authenticated;
