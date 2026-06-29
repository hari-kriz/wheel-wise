-- ============================================================================
-- Wheel Wise — Row Level Security policies (Req 16)
-- ============================================================================
-- Enables RLS on every table and defines least-privilege access. Admin/reviewer
-- and scheduled jobs use the service_role key, which bypasses RLS entirely.
-- ============================================================================

alter table public.profiles            enable row level security;
alter table public.identity_documents  enable row level security;
alter table public.model_prices        enable row level security;
alter table public.listings            enable row level security;
alter table public.listing_photos      enable row level security;
alter table public.availability_slots  enable row level security;
alter table public.bookings            enable row level security;
alter table public.simulated_payments  enable row level security;
alter table public.experiences         enable row level security;
alter table public.ratings             enable row level security;
alter table public.reports             enable row level security;
alter table public.blocks              enable row level security;

-- ----------------------------------------------------------------------------
-- Helper: is the current user a party to a booking?
-- ----------------------------------------------------------------------------
create or replace function public.is_booking_party(p_booking_id uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.bookings b
    where b.id = p_booking_id
      and (b.explorer_id = auth.uid() or b.owner_id = auth.uid())
  );
$$;

-- ----------------------------------------------------------------------------
-- profiles
-- ----------------------------------------------------------------------------
create policy "profiles are publicly readable"
  on public.profiles for select
  using (true);

create policy "users update own profile"
  on public.profiles for update
  using (id = auth.uid())
  with check (id = auth.uid());

-- ----------------------------------------------------------------------------
-- identity_documents — strictly private to the owning user
-- ----------------------------------------------------------------------------
create policy "users read own identity documents"
  on public.identity_documents for select
  using (user_id = auth.uid());

create policy "users submit own identity documents"
  on public.identity_documents for insert
  with check (user_id = auth.uid());

-- ----------------------------------------------------------------------------
-- model_prices — read-only to all; writes are service_role only
-- ----------------------------------------------------------------------------
create policy "model prices are publicly readable"
  on public.model_prices for select
  using (true);

-- ----------------------------------------------------------------------------
-- listings — published are public; owners manage their own (any status)
-- ----------------------------------------------------------------------------
create policy "published listings are public, owners see own"
  on public.listings for select
  using (status = 'published' or owner_id = auth.uid());

create policy "owners insert own listings"
  on public.listings for insert
  with check (owner_id = auth.uid());

create policy "owners update own listings"
  on public.listings for update
  using (owner_id = auth.uid())
  with check (owner_id = auth.uid());

create policy "owners delete own listings"
  on public.listings for delete
  using (owner_id = auth.uid());

-- ----------------------------------------------------------------------------
-- listing_photos — visible with the parent listing; managed by the owner
-- ----------------------------------------------------------------------------
create policy "photos visible with listing"
  on public.listing_photos for select
  using (
    exists (
      select 1 from public.listings l
      where l.id = listing_id
        and (l.status = 'published' or l.owner_id = auth.uid())
    )
  );

create policy "owners manage own listing photos"
  on public.listing_photos for all
  using (
    exists (select 1 from public.listings l where l.id = listing_id and l.owner_id = auth.uid())
  )
  with check (
    exists (select 1 from public.listings l where l.id = listing_id and l.owner_id = auth.uid())
  );

-- ----------------------------------------------------------------------------
-- availability_slots — readable with published listings; managed by owner
-- ----------------------------------------------------------------------------
create policy "slots visible with listing"
  on public.availability_slots for select
  using (
    exists (
      select 1 from public.listings l
      where l.id = listing_id
        and (l.status = 'published' or l.owner_id = auth.uid())
    )
  );

create policy "owners manage own slots"
  on public.availability_slots for all
  using (
    exists (select 1 from public.listings l where l.id = listing_id and l.owner_id = auth.uid())
  )
  with check (
    exists (select 1 from public.listings l where l.id = listing_id and l.owner_id = auth.uid())
  );

-- ----------------------------------------------------------------------------
-- bookings — only the explorer and the owner can see/act on a booking
-- ----------------------------------------------------------------------------
create policy "parties read their bookings"
  on public.bookings for select
  using (explorer_id = auth.uid() or owner_id = auth.uid());

create policy "explorer creates own bookings"
  on public.bookings for insert
  with check (explorer_id = auth.uid());

create policy "parties update their bookings"
  on public.bookings for update
  using (explorer_id = auth.uid() or owner_id = auth.uid())
  with check (explorer_id = auth.uid() or owner_id = auth.uid());

-- ----------------------------------------------------------------------------
-- simulated_payments — visible to booking parties only
-- ----------------------------------------------------------------------------
create policy "parties read their payments"
  on public.simulated_payments for select
  using (public.is_booking_party(booking_id));

create policy "parties create payment for their booking"
  on public.simulated_payments for insert
  with check (public.is_booking_party(booking_id));

create policy "parties update their payment"
  on public.simulated_payments for update
  using (public.is_booking_party(booking_id))
  with check (public.is_booking_party(booking_id));

-- ----------------------------------------------------------------------------
-- experiences — visible to booking parties only
-- ----------------------------------------------------------------------------
create policy "parties read their experiences"
  on public.experiences for select
  using (public.is_booking_party(booking_id));

create policy "parties update their experiences"
  on public.experiences for update
  using (public.is_booking_party(booking_id))
  with check (public.is_booking_party(booking_id));

-- ----------------------------------------------------------------------------
-- ratings — readable once revealed or by the rater; written by the rater
-- ----------------------------------------------------------------------------
create policy "revealed ratings public, rater sees own"
  on public.ratings for select
  using (revealed = true or rater_id = auth.uid());

create policy "users submit own ratings"
  on public.ratings for insert
  with check (rater_id = auth.uid());

-- ----------------------------------------------------------------------------
-- reports — reporter can create and read own reports
-- ----------------------------------------------------------------------------
create policy "users read own reports"
  on public.reports for select
  using (reporter_id = auth.uid());

create policy "users create own reports"
  on public.reports for insert
  with check (reporter_id = auth.uid());

-- ----------------------------------------------------------------------------
-- blocks — users manage their own block list
-- ----------------------------------------------------------------------------
create policy "users read own blocks"
  on public.blocks for select
  using (blocker_id = auth.uid());

create policy "users manage own blocks"
  on public.blocks for all
  using (blocker_id = auth.uid())
  with check (blocker_id = auth.uid());
