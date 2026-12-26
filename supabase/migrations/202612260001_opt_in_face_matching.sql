-- Rate Me opt-in face matching (private biometric templates).
-- Apply this migration only after reviewing the biometric consent and retention policy.
create table if not exists public.face_match_templates (
  user_id uuid primary key references auth.users(id) on delete cascade,
  encrypted_embedding text not null,
  encryption_nonce text not null,
  consent_version text not null,
  consented_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.face_match_templates enable row level security;

-- Deliberately no policies and no table grants for anon/authenticated.
-- Only the Edge Function's service-role client may access this table.
revoke all on table public.face_match_templates from anon, authenticated, public;

comment on table public.face_match_templates is
  'Highly sensitive opt-in biometric templates. Encrypted by the face-match Edge Function. Never expose through the Data API.';

-- A small audit trail records consent withdrawal without retaining biometric data.
create table if not exists public.face_match_consent_events (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  event text not null check (event in ('enrolled','withdrawn')),
  consent_version text not null,
  created_at timestamptz not null default now()
);
alter table public.face_match_consent_events enable row level security;
revoke all on table public.face_match_consent_events from anon, authenticated, public;


-- Prevent one signed-in account from using the endpoint to enumerate the member set.
create table if not exists public.face_match_attempts (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  attempted_at timestamptz not null default now()
);
create index if not exists face_match_attempts_user_time_idx
  on public.face_match_attempts (user_id, attempted_at desc);
alter table public.face_match_attempts enable row level security;
revoke all on table public.face_match_attempts from anon, authenticated, public;

alter table public.face_match_consent_events
  add column if not exists adult_confirmed boolean not null default false;

-- The Edge Function uses the service role; ordinary app clients receive no table access.
grant all on table public.face_match_templates to service_role;
grant all on table public.face_match_consent_events to service_role;
grant all on table public.face_match_attempts to service_role;
grant usage, select on all sequences in schema public to service_role;
