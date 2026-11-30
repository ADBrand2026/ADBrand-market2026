-- Remove unnecessary anonymous API grants from customer and support records.
-- Authenticated access remains governed by the existing RLS policies.

revoke all privileges on table
  public.customer_profiles,
  public.customer_addresses,
  public.support_tickets,
  public.support_messages
from anon;
