# Live performance fix — seller payout verifier index (2026-11-30)

Supabase's performance advisor identified one unindexed foreign key:
- `public.seller_payout_settings.verified_by` references `public.profiles(id)`.

Before changing anything, the existing indexes were inspected. The table had its primary-key index and a unique index on `seller_profile_id`, but no index on `verified_by`.

Applied to production:
```sql
create index if not exists seller_payout_settings_verified_by_idx
  on public.seller_payout_settings (verified_by);
```

Verified that `seller_payout_settings_verified_by_idx` exists in `pg_indexes`.

This is an additive performance change; it does not alter RLS, payout amounts, verification state, or payment behavior. It does not enable automatic payouts.

The matching migration is stored at `supabase/migrations/20261130173000_index_seller_payout_settings_verified_by.sql`.

Other advisor findings were deliberately not mass-changed:
- 62 authenticated-executable SECURITY DEFINER RPC warnings require function-by-function authorization review; bulk revocation could break seller/customer/admin operations.
- The single anon-executable SECURITY DEFINER RPC is the intended public, zone-filtered marketplace catalog.
- Three RLS-enabled tables without policies are internal cache/registry/OTP tables; no-policy is intentional while direct grants remain restricted.
- Numerous "unused index" notices are not a reason to drop indexes before real production workload measurements.
