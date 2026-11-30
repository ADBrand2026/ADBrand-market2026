-- Covers the verifier foreign key used by seller payout verification.
create index if not exists seller_payout_settings_verified_by_idx
  on public.seller_payout_settings (verified_by);
