# Rate Me

Rate Me is a mobile-first reputation and community-feedback prototype.

## Current working foundation
- Supabase email/password sign-up, sign-in, sign-out, and persistent sessions.
- Member profile records in the existing `public.profiles` table.
- Optional profile photo upload to the Supabase Storage `avatars` bucket.
- Profile editing and photo previews.
- Responsive page navigation and a back control on Create Profile.

## Supabase setup for the current app
The current frontend is wired to the existing Rate Me Supabase project and expects the existing `profiles` columns: `id`, `username`, `display_name`, `avatar_url`, `reputation`, and `created_at`.

If profile reads/writes or photo uploads fail, run `supabase/setup_profiles_and_avatars.sql` in that project's SQL Editor. Also set the Supabase Auth Site URL to:

`https://rate-me-3b5t.onrender.com`

Add this exact redirect URL to the Auth redirect allow list:

`https://rate-me-3b5t.onrender.com/`

Never put a Supabase service-role/secret key in browser code or GitHub. The publishable key used by the frontend is intended for browser use; row-level security policies are still required.

**Schema warning:** `supabase/migrations/001_secure_accounts.sql` describes a different, newer private-avatar schema (`avatar_path`, `is_public`, `private-avatars`). Do not run that migration against the existing live project unless the frontend and database are deliberately migrated together. The current frontend uses `avatar_url` and the `avatars` bucket.

## Features that are still previews
- Compliments, insults, Kudos, trophies, and invitation claims are local demonstrations; they do not create persistent community records.
- PayPal and Venmo fields are browser-local link previews, not verified payment integrations.
- Card payments are not connected.
- There is no production-grade moderation, identity verification, reporting/appeals workflow, or payment processing.

Do not describe these preview features as live services or use real payments until the appropriate backend, policies, provider integrations, and safety reviews are complete.
