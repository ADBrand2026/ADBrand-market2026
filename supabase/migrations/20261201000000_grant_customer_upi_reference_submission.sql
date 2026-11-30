-- Customers may submit only the UPI transaction reference for their own pending UPI payment.
-- The existing payments_customer_submit_upi_reference UPDATE policy enforces ownership,
-- UPI method, pending status, one-time submission, and reference format.
-- Do not grant table-level UPDATE: payment status and amount remain server/admin controlled.
GRANT UPDATE (transaction_reference) ON TABLE public.payments TO authenticated;
