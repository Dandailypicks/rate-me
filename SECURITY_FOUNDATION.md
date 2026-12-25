# Rate Me — security foundation

## Current working foundation
The live frontend uses Supabase email/password authentication and the existing `public.profiles` schema:
`id`, `username`, `display_name`, `avatar_url`, `reputation`, and `created_at`.

For the current app, run `supabase/setup_profiles_and_avatars.sql` in the Supabase SQL Editor. It enables row-level security so an authenticated member can read/create/update only their own profile row, and it configures an `avatars` bucket with per-user upload/update/delete policies.

The frontend stores only a public avatar URL in `profiles.avatar_url`. The bucket is public for image delivery; only authenticated users can upload to their own user-id folder. Do not upload sensitive or private images under this configuration.

Set the Supabase Auth Site URL to `https://rate-me-3b5t.onrender.com` and add `https://rate-me-3b5t.onrender.com/` to the allowed redirect URLs.

## Important schema distinction
`supabase/migrations/001_secure_accounts.sql` is an alternate design for a different private-avatar schema using `avatar_path`, `is_public`, and `private-avatars`. It is **not** the setup script for the current live frontend. Do not apply it to the current project without a planned database and frontend migration.

## Features not yet production-ready
- Compliments, insults, Kudos, trophies, and invitation claims are local previews only; they do not write community records.
- PayPal and Venmo fields only create local link previews. Card payments are not connected.
- The app does not yet have production-grade moderation, identity verification, abuse reporting/appeals, data export/deletion tools, or payment processing.

Keep real payments disabled until a compliant payment architecture is reviewed. Keep ratings and sensitive feedback private until moderation, abuse prevention, appeals, privacy, and legal workflows are designed and tested.
