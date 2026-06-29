-- ============================================================================
-- Wheel Wise — profile column guards (Req 1, 16)
-- ============================================================================
-- The "users update own profile" RLS policy lets a user update their own row,
-- but must NOT let them self-promote. This trigger prevents an ordinary
-- (authenticated) user from setting privileged columns. The service_role used
-- by reviewers and scheduled jobs bypasses the guard.
--   - verification_status: a user may move between 'unverified' and 'pending'
--     (e.g. by submitting a document) but may never set 'verified'/'rejected'.
--   - completed_experiences, avg_rating, is_suspended: never user-writable.
-- ============================================================================

create or replace function public.protect_profile_columns()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.role() is distinct from 'service_role' then
    if new.verification_status in ('verified', 'rejected')
       and new.verification_status is distinct from old.verification_status then
      new.verification_status := old.verification_status;
    end if;
    new.completed_experiences := old.completed_experiences;
    new.avg_rating            := old.avg_rating;
    new.is_suspended          := old.is_suspended;
  end if;
  return new;
end;
$$;

create trigger trg_protect_profile_columns
  before update on public.profiles
  for each row execute function public.protect_profile_columns();

-- When a user submits an identity document, reflect Pending status on the profile.
create or replace function public.on_identity_document_submitted()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  update public.profiles
     set verification_status = 'pending'
   where id = new.user_id
     and verification_status = 'unverified';
  return new;
end;
$$;

create trigger trg_identity_document_submitted
  after insert on public.identity_documents
  for each row execute function public.on_identity_document_submitted();
