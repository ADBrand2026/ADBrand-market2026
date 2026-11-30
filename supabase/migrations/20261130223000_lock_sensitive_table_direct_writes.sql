-- Tighten direct table access for sensitive customer, seller, order and payout records.
-- Existing RLS policies remain in place. Application writes must go through the
-- authenticated, role-checked SECURITY DEFINER business RPCs.

revoke all privileges on table
  public.orders,
  public.order_items,
  public.order_status_history,
  public.order_progress_steps,
  public.order_package_details,
  public.order_cancellations,
  public.order_address_changes,
  public.express_orders,
  public.seller_profiles,
  public.seller_payout_settings,
  public.seller_settlements,
  public.seller_settlement_items,
  public.seller_verifications
from anon;

revoke insert, update, delete, truncate, references, trigger on table
  public.orders,
  public.order_items,
  public.order_status_history,
  public.order_progress_steps,
  public.order_package_details,
  public.order_cancellations,
  public.order_address_changes,
  public.express_orders,
  public.seller_profiles,
  public.seller_payout_settings,
  public.seller_settlements,
  public.seller_settlement_items,
  public.seller_verifications
from authenticated;
