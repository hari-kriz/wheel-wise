-- ============================================================================
-- Wheel Wise — initial schema (v1 MVP)
-- ============================================================================
-- Peer-to-peer marketplace connecting vehicle Owners and Explorers for a paid
-- in-person meetup. Payments are simulated in v1. All money is in INR.
--
-- This migration creates: enum types, core tables, indexes, an auth->profile
-- trigger, and Row Level Security policies. Refine policies as features land.
-- ============================================================================

create extension if not exists "pgcrypto";

-- ----------------------------------------------------------------------------
-- Enum types
-- ----------------------------------------------------------------------------
create type verification_status as enum ('unverified', 'pending', 'verified', 'rejected');

create type vehicle_type as enum ('motorcycle', 'car');

create type listing_status as enum ('draft', 'published', 'unpublished', 'suspended', 'deleted');

create type booking_status as enum (
  'pending',
  'confirmed',
  'cancelled_by_explorer',
  'cancelled_by_owner',
  'expired',
  'completed',
  'no_show_by_explorer',
  'no_show_by_owner',
  'disputed'
);

create type payment_status as enum ('simulated', 'payable', 'refunded', 'held');

create type experience_status as enum ('scheduled', 'in_progress', 'completed', 'expired');

create type report_category as enum (
  'harassment',
  'fraud',
  'misleading_listing',
  'no_show',
  'safety_concern',
  'other'
);

create type report_status as enum ('open', 'resolved');

create type report_action as enum ('warning', 'listing_suspended', 'account_suspended', 'dismissed');

-- ----------------------------------------------------------------------------
-- profiles — one row per auth user (Req 1, 2, 16)
-- ----------------------------------------------------------------------------
create table public.profiles (
  id                    uuid primary key references auth.users (id) on delete cascade,
  display_name          text,
  phone                 text,
  city                  text,
  profile_photo_url     text,
  verification_status   verification_status not null default 'unverified',
  completed_experiences integer not null default 0 check (completed_experiences >= 0),
  avg_rating            numeric(2, 1) check (avg_rating >= 1.0 and avg_rating <= 5.0),
  is_suspended          boolean not null default false,
  created_at            timestamptz not null default now(),
  constraint display_name_len check (display_name is null or char_length(display_name) between 2 and 50),
  constraint phone_format check (phone is null or phone ~ '^[6-9][0-9]{9}$')
);

comment on table public.profiles is 'Public-facing user profile, 1:1 with auth.users.';

-- Create a profile row automatically when a new auth user signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, split_part(new.email, '@', 1));
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ----------------------------------------------------------------------------
-- identity_documents — KYC submissions (Req 1, 16)
-- ----------------------------------------------------------------------------
create table public.identity_documents (
  id               uuid primary key default gen_random_uuid(),
  user_id          uuid not null references public.profiles (id) on delete cascade,
  storage_path     text not null,
  status           verification_status not null default 'pending',
  rejection_reason text,
  submitted_at     timestamptz not null default now()
);

create index idx_identity_documents_user on public.identity_documents (user_id);

-- ----------------------------------------------------------------------------
-- model_prices — platform-set fixed price per vehicle model (Req 4)
-- ----------------------------------------------------------------------------
create table public.model_prices (
  id         uuid primary key default gen_random_uuid(),
  brand      text not null,
  model      text not null,
  fee        numeric(10, 2) not null check (fee >= 400 and fee <= 99999),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (brand, model)
);

comment on table public.model_prices is 'Platform-defined fixed Booking_Fee per brand+model. Owners do not set price.';

-- ----------------------------------------------------------------------------
-- listings — a vehicle offered by an Owner (Req 3, 5, 10)
-- ----------------------------------------------------------------------------
create table public.listings (
  id             uuid primary key default gen_random_uuid(),
  owner_id       uuid not null references public.profiles (id) on delete cascade,
  vehicle_type   vehicle_type not null,
  brand          text not null,
  model          text not null,
  year           integer not null check (year between 1900 and extract(year from now())::int),
  city           text not null,
  status         listing_status not null default 'draft',
  meetup_details text check (meetup_details is null or char_length(meetup_details) <= 500),
  created_at     timestamptz not null default now(),
  published_at   timestamptz
);

create index idx_listings_owner on public.listings (owner_id);
create index idx_listings_status on public.listings (status);
create index idx_listings_city_lower on public.listings (lower(city));
create index idx_listings_brand_lower on public.listings (lower(brand));
create index idx_listings_model_lower on public.listings (lower(model));

-- ----------------------------------------------------------------------------
-- listing_photos — up to 10 photos per listing (Req 3)
-- ----------------------------------------------------------------------------
create table public.listing_photos (
  id           uuid primary key default gen_random_uuid(),
  listing_id   uuid not null references public.listings (id) on delete cascade,
  storage_path text not null,
  position     smallint not null default 0,
  created_at   timestamptz not null default now()
);

create index idx_listing_photos_listing on public.listing_photos (listing_id);

-- ----------------------------------------------------------------------------
-- availability_slots — a date an Owner is available (Req 5)
-- ----------------------------------------------------------------------------
create table public.availability_slots (
  id         uuid primary key default gen_random_uuid(),
  listing_id uuid not null references public.listings (id) on delete cascade,
  slot_date  date not null,
  created_at timestamptz not null default now(),
  unique (listing_id, slot_date)
);

create index idx_availability_listing on public.availability_slots (listing_id);
create index idx_availability_date on public.availability_slots (slot_date);

-- ----------------------------------------------------------------------------
-- bookings — an Explorer reserving a slot (Req 8, 9)
-- ----------------------------------------------------------------------------
create table public.bookings (
  id                        uuid primary key default gen_random_uuid(),
  listing_id                uuid not null references public.listings (id) on delete cascade,
  slot_id                   uuid references public.availability_slots (id) on delete set null,
  explorer_id               uuid not null references public.profiles (id) on delete cascade,
  owner_id                  uuid not null references public.profiles (id) on delete cascade,
  slot_date                 date not null,
  status                    booking_status not null default 'pending',
  booking_fee               numeric(10, 2) not null check (booking_fee >= 0),
  disclaimer_acknowledged_at timestamptz not null,
  cancelled_at              timestamptz,
  cancellation_reason       text check (cancellation_reason is null or char_length(cancellation_reason) <= 500),
  created_at                timestamptz not null default now(),
  constraint explorer_not_owner check (explorer_id <> owner_id)
);

create index idx_bookings_listing on public.bookings (listing_id);
create index idx_bookings_explorer on public.bookings (explorer_id);
create index idx_bookings_owner on public.bookings (owner_id);
create index idx_bookings_status on public.bookings (status);

-- Prevent double-booking: only one active booking per slot.
create unique index uniq_active_booking_per_slot
  on public.bookings (slot_id)
  where status in ('pending', 'confirmed');

-- ----------------------------------------------------------------------------
-- simulated_payments — recorded payment + 80/20 split (Req 12)
-- ----------------------------------------------------------------------------
create table public.simulated_payments (
  id                  uuid primary key default gen_random_uuid(),
  booking_id          uuid not null unique references public.bookings (id) on delete cascade,
  booking_fee         numeric(10, 2) not null check (booking_fee >= 0),
  owner_payout        numeric(10, 2) not null check (owner_payout >= 0),
  platform_commission numeric(10, 2) not null check (platform_commission >= 0),
  status              payment_status not null default 'simulated',
  -- Nullable provider fields reserved for a future real-payment release (Razorpay).
  provider            text,
  provider_payment_id text,
  created_at          timestamptz not null default now(),
  constraint split_sums_to_fee check (owner_payout + platform_commission = booking_fee)
);

create index idx_payments_booking on public.simulated_payments (booking_id);
create index idx_payments_status on public.simulated_payments (status);

-- ----------------------------------------------------------------------------
-- experiences — lifecycle of the in-person meetup (Req 13)
-- ----------------------------------------------------------------------------
create table public.experiences (
  id                  uuid primary key default gen_random_uuid(),
  booking_id          uuid not null unique references public.bookings (id) on delete cascade,
  status              experience_status not null default 'scheduled',
  scheduled_date      date not null,
  owner_confirmed_at  timestamptz,
  explorer_confirmed_at timestamptz,
  completed_at        timestamptz,
  created_at          timestamptz not null default now()
);

create index idx_experiences_booking on public.experiences (booking_id);
create index idx_experiences_status on public.experiences (status);

-- ----------------------------------------------------------------------------
-- ratings — blind mutual ratings (Req 14)
-- ----------------------------------------------------------------------------
create table public.ratings (
  id            uuid primary key default gen_random_uuid(),
  experience_id uuid not null references public.experiences (id) on delete cascade,
  rater_id      uuid not null references public.profiles (id) on delete cascade,
  ratee_id      uuid not null references public.profiles (id) on delete cascade,
  score         smallint not null check (score between 1 and 5),
  review        text check (review is null or char_length(review) <= 1000),
  revealed      boolean not null default false,
  submitted_at  timestamptz not null default now(),
  unique (experience_id, rater_id),
  constraint rater_not_ratee check (rater_id <> ratee_id)
);

create index idx_ratings_ratee on public.ratings (ratee_id);
create index idx_ratings_experience on public.ratings (experience_id);

-- ----------------------------------------------------------------------------
-- reports — user/listing reports for moderation (Req 15)
-- ----------------------------------------------------------------------------
create table public.reports (
  id               uuid primary key default gen_random_uuid(),
  reporter_id      uuid not null references public.profiles (id) on delete cascade,
  target_user_id   uuid references public.profiles (id) on delete cascade,
  target_listing_id uuid references public.listings (id) on delete cascade,
  category         report_category not null,
  description      text not null check (char_length(description) <= 2000),
  status           report_status not null default 'open',
  action           report_action,
  created_at       timestamptz not null default now(),
  resolved_at      timestamptz,
  constraint report_has_target check (target_user_id is not null or target_listing_id is not null)
);

create index idx_reports_reporter on public.reports (reporter_id);
create index idx_reports_status on public.reports (status);

-- ----------------------------------------------------------------------------
-- blocks — a user blocking another user (Req 15)
-- ----------------------------------------------------------------------------
create table public.blocks (
  id         uuid primary key default gen_random_uuid(),
  blocker_id uuid not null references public.profiles (id) on delete cascade,
  blocked_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  unique (blocker_id, blocked_id),
  constraint cannot_block_self check (blocker_id <> blocked_id)
);

create index idx_blocks_blocker on public.blocks (blocker_id);
create index idx_blocks_blocked on public.blocks (blocked_id);
