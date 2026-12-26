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

