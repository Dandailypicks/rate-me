-- Rate Me: first secure foundation
-- Run this in Supabase SQL Editor after creating a project.
-- This migration intentionally creates accounts + private profile-photo storage only.
-- Ratings, insults, payments, and public photo delivery are NOT enabled here.

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default 'New member'
    check (char_length(display_name) between 1 and 60),
  pronouns text null check (pronouns is null or char_length(pronouns) <= 40),
  bio text null check (bio is null or char_length(bio) <= 280),
  avatar_path text null,
  is_public boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists profiles_public_created_idx
  on public.profiles (is_public, created_at desc);

alter table public.profiles enable row level security;

revoke all on table public.profiles from anon, authenticated;
grant select on table public.profiles to anon, authenticated;
grant insert, update, delete on table public.profiles to authenticated;

drop policy if exists "Public profiles are visible only when opted in" on public.profiles;
create policy "Public profiles are visible only when opted in"
  on public.profiles for select
  to anon, authenticated
  using (is_public = true);

drop policy if exists "Members can read their own profile" on public.profiles;
create policy "Members can read their own profile"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id);

drop policy if exists "Members can create their own profile" on public.profiles;
create policy "Members can create their own profile"
  on public.profiles for insert
  to authenticated
  with check ((select auth.uid()) = id);

drop policy if exists "Members can update their own profile" on public.profiles;
create policy "Members can update their own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

drop policy if exists "Members can delete their own profile" on public.profiles;
create policy "Members can delete their own profile"
  on public.profiles for delete
  to authenticated
  using ((select auth.uid()) = id);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (id, display_name)
  values (
    new.id,
    coalesce(nullif(trim(new.raw_user_meta_data ->> 'display_name'), ''), 'New member')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'private-avatars',
  'private-avatars',
  false,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp']
)
on conflict (id) do update
set public = false,
    file_size_limit = 5242880,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Members upload only to their own avatar folder" on storage.objects;
create policy "Members upload only to their own avatar folder"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'private-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Members read only their own private avatar" on storage.objects;
create policy "Members read only their own private avatar"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'private-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Members update only their own avatar" on storage.objects;
create policy "Members update only their own avatar"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'private-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'private-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Members delete only their own avatar" on storage.objects;
create policy "Members delete only their own avatar"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'private-avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
