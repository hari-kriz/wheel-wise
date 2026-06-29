-- ============================================================================
-- Wheel Wise — Storage buckets and access policies
-- ============================================================================
-- Three buckets:
--   identity-docs   : PRIVATE. KYC documents, readable only by the owner.
--   listing-photos  : PUBLIC read. Vehicle photos.
--   profile-photos  : PUBLIC read. User profile photos.
-- Files are stored under a folder named after the user id, e.g. "<uid>/file.jpg",
-- so policies can match ownership via the first path segment.
-- ============================================================================

insert into storage.buckets (id, name, public)
values
  ('identity-docs', 'identity-docs', false),
  ('listing-photos', 'listing-photos', true),
  ('profile-photos', 'profile-photos', true)
on conflict (id) do nothing;

-- ---- identity-docs: private, owner-only ----
create policy "owner reads own identity docs"
  on storage.objects for select
  using (bucket_id = 'identity-docs' and owner = auth.uid());

create policy "owner uploads own identity docs"
  on storage.objects for insert
  with check (
    bucket_id = 'identity-docs'
    and owner = auth.uid()
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ---- listing-photos: public read, owner-managed writes ----
create policy "anyone reads listing photos"
  on storage.objects for select
  using (bucket_id = 'listing-photos');

create policy "owner uploads listing photos"
  on storage.objects for insert
  with check (
    bucket_id = 'listing-photos'
    and owner = auth.uid()
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "owner deletes own listing photos"
  on storage.objects for delete
  using (bucket_id = 'listing-photos' and owner = auth.uid());

-- ---- profile-photos: public read, owner-managed writes ----
create policy "anyone reads profile photos"
  on storage.objects for select
  using (bucket_id = 'profile-photos');

create policy "owner uploads profile photo"
  on storage.objects for insert
  with check (
    bucket_id = 'profile-photos'
    and owner = auth.uid()
    and (storage.foldername(name))[1] = auth.uid()::text
  );

create policy "owner updates own profile photo"
  on storage.objects for update
  using (bucket_id = 'profile-photos' and owner = auth.uid());

create policy "owner deletes own profile photo"
  on storage.objects for delete
  using (bucket_id = 'profile-photos' and owner = auth.uid());
