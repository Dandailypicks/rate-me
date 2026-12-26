-- Rate Me: private custom Kudos moderation queue
-- Run this in the SQL Editor of project ecgdbeuzkvolzegbtwrh.
-- Custom submissions are private until a moderator approves them.
-- No payment is collected by this table or by the prototype UI.

create table if not exists public.kudos_submissions (
  id uuid primary key default gen_random_uuid(),
  sender_id uuid not null references auth.users(id) on delete cascade,
  recipient_id uuid not null references public.profiles(id) on delete cascade,
  custom_title text not null check (char_length(custom_title) between 3 and 32),
  custom_message text not null check (char_length(custom_message) between 8 and 180),
  price_cents integer not null default 700 check (price_cents = 700),
  status text not null default 'pending_review'
    check (status in ('pending_review','approved','rejected')),
  created_at timestamptz not null default now(),
  reviewed_at timestamptz,
  reviewer_id uuid references auth.users(id) on delete set null,
  review_reason text
);

create index if not exists kudos_submissions_pending_created_idx
  on public.kudos_submissions (status, created_at);

alter table public.kudos_submissions enable row level security;

drop policy if exists "Kudos senders can submit their own requests" on public.kudos_submissions;
create policy "Kudos senders can submit their own requests"
  on public.kudos_submissions
  for insert
  to authenticated
  with check (sender_id = (select auth.uid()) and status = 'pending_review' and reviewer_id is null and reviewed_at is null);

drop policy if exists "Rate Me moderators can view custom Kudos" on public.kudos_submissions;
create policy "Rate Me moderators can view custom Kudos"
  on public.kudos_submissions
  for select
  to authenticated
  using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin');

drop policy if exists "Rate Me moderators can review custom Kudos" on public.kudos_submissions;
create policy "Rate Me moderators can review custom Kudos"
  on public.kudos_submissions
  for update
  to authenticated
  using ((auth.jwt() -> 'app_metadata' ->> 'role') = 'admin')
  with check (
    (auth.jwt() -> 'app_metadata' ->> 'role') = 'admin'
    and status in ('approved','rejected')
    and reviewer_id = (select auth.uid())
    and reviewed_at is not null
  );

grant select, insert, update on public.kudos_submissions to authenticated;

-- IMPORTANT: Grant the moderator role to the correct account in Supabase Auth
-- using the Supabase Dashboard's user/app-metadata controls. Set app_metadata.role
-- to "admin" for your own confirmed Rate Me account only.
-- Never put a service-role key in index.html or in the browser.
