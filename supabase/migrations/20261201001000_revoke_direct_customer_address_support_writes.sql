-- Keep customer address and support writes behind ownership-validating RPCs.
-- Reads remain available under the existing owner/admin RLS policies.
REVOKE INSERT, UPDATE, DELETE, TRUNCATE, REFERENCES, TRIGGER
ON TABLE public.customer_addresses, public.support_tickets, public.support_messages
FROM authenticated;
