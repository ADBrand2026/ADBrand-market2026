-- Product catalogue mutations must go through the authenticated seller/admin
-- RPCs. The tables have no direct-write RLS policies; remove unnecessary table
-- privileges as a second enforcement layer. Public browsing uses the
-- SECURITY DEFINER catalogue RPC and public product-image bucket.

revoke all privileges on table
 public.products,
 public.product_images,
 public.product_variants,
 public.product_stock_movements,
 public.product_change_log
from anon;

revoke insert, update, delete, truncate, references, trigger on table
 public.products,
 public.product_images,
 public.product_variants,
 public.product_stock_movements,
 public.product_change_log
from authenticated;
