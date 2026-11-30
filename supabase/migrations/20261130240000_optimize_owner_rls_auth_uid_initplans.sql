-- Avoid per-row auth.uid() evaluation in owner RLS policies.
-- Scalar subqueries preserve policy semantics while allowing PostgreSQL to
-- evaluate the authenticated user once per statement.

alter policy cart_items_owner on public.cart_items
using (customer_profile_id in (select cp.id from public.customer_profiles cp join public.profiles p on p.id=cp.profile_id where p.user_id=(select auth.uid())))
with check (customer_profile_id in (select cp.id from public.customer_profiles cp join public.profiles p on p.id=cp.profile_id where p.user_id=(select auth.uid())));

alter policy customer_addresses_owner on public.customer_addresses
using (customer_profile_id in (select cp.id from public.customer_profiles cp join public.profiles p on p.id=cp.profile_id where p.user_id=(select auth.uid())))
with check (customer_profile_id in (select cp.id from public.customer_profiles cp join public.profiles p on p.id=cp.profile_id where p.user_id=(select auth.uid())));

alter policy customer_profiles_owner on public.customer_profiles
using (profile_id in (select p.id from public.profiles p where p.user_id=(select auth.uid())))
with check (profile_id in (select p.id from public.profiles p where p.user_id=(select auth.uid())));

alter policy delivery_profiles_owner on public.delivery_profiles
using (profile_id in (select p.id from public.profiles p where p.user_id=(select auth.uid()) and p.role='delivery'));

alter policy notification_devices_owner on public.notification_devices
using (profile_id=(select auth.uid()))
with check (profile_id=(select auth.uid()));

alter policy "Users can update their own profile" on public.profiles
using ((select auth.uid())=user_id)
with check ((select auth.uid())=user_id);

alter policy "Users can view their own profile" on public.profiles
using ((select auth.uid())=user_id);

alter policy seller_payout_settings_owner_select on public.seller_payout_settings
using (exists(select 1 from public.seller_profiles s join public.profiles p on p.id=s.profile_id
 where s.id=seller_payout_settings.seller_profile_id and p.user_id=(select auth.uid())
 and p.role='seller' and coalesce(p.is_active,false)=true));

alter policy seller_profiles_owner on public.seller_profiles
using (profile_id in (select p.id from public.profiles p where p.user_id=(select auth.uid()) and p.role='seller'));

alter policy seller_settlement_items_owner_select on public.seller_settlement_items
using (exists(select 1 from public.seller_settlements ss
 join public.seller_profiles s on s.id=ss.seller_profile_id
 join public.profiles p on p.id=s.profile_id
 where ss.id=seller_settlement_items.settlement_id and p.user_id=(select auth.uid())
 and p.role='seller' and coalesce(p.is_active,false)=true));

alter policy seller_settlements_owner_select on public.seller_settlements
using (exists(select 1 from public.seller_profiles s join public.profiles p on p.id=s.profile_id
 where s.id=seller_settlements.seller_profile_id and p.user_id=(select auth.uid())
 and p.role='seller' and coalesce(p.is_active,false)=true));

alter policy support_tickets_owner on public.support_tickets
using (profile_id=(select auth.uid()))
with check (profile_id=(select auth.uid()));

alter policy wishlist_items_owner on public.wishlist_items
using (customer_profile_id in (select cp.id from public.customer_profiles cp
 join public.profiles p on p.id=cp.profile_id where p.user_id=(select auth.uid())))
with check (customer_profile_id in (select cp.id from public.customer_profiles cp
 join public.profiles p on p.id=cp.profile_id where p.user_id=(select auth.uid())));
