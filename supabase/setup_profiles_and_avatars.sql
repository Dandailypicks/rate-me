-- Rate Me account + avatar storage setup for the CURRENT live app schema.
-- Run this in the SQL Editor of the Supabase project used by index.html:
-- ecgdbeuzkvolzegbtwrh
--
-- Assumes public.profiles already exists with:
-- id (uuid primary key), username (nullable), display_name, avatar_url,
-- reputation, created_at.
--
-- This script is repeatable. It does not delete profile rows or user uploads.

-- Allow signed-in members to manage only their own profile row.
alter table public.profiles enable row level security;
grant select, insert, update on table public.profiles to authenticated;

drop policy if exists "Rate Me members read own profile" on public.profiles;
create policy "Rate Me members read own profile"
  on public.profiles for select
  to authenticated
  using ((select auth.uid()) = id);

drop policy if exists "Rate Me members create own profile" on public.profiles;
create policy "Rate Me members create own profile"
  on public.profiles for insert
  to authenticated
  with check ((select auth.uid()) = id);

drop policy if exists "Rate Me members update own profile" on public.profiles;
create policy "Rate Me members update own profile"
  on public.profiles for update
  to authenticated
  using ((select auth.uid()) = id)
  with check ((select auth.uid()) = id);

-- Public read access is limited to avatar image objects. Only signed-in
-- members can upload, replace, or delete files in their own user-id folder.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'avatars',
  'avatars',
  true,
  26214400,
  array['image/jpeg','image/png','image/webp','image/gif']
)
on conflict (id) do update
set public = true,
    file_size_limit = 26214400,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Public can view Rate Me avatars" on storage.objects;
create policy "Public can view Rate Me avatars"
  on storage.objects for select
  to public
  using (bucket_id = 'avatars');

drop policy if exists "Members upload their own Rate Me avatar" on storage.objects;
create policy "Members upload their own Rate Me avatar"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Members update their own Rate Me avatar" on storage.objects;
create policy "Members update their own Rate Me avatar"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  )
  with check (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );

drop policy if exists "Members delete their own Rate Me avatar" on storage.objects;
create policy "Members delete their own Rate Me avatar"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'avatars'
    and (storage.foldername(name))[1] = (select auth.uid())::text
  );
