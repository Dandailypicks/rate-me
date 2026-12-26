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


## Experimental opt-in face matching (not production-ready)

The current branch contains an experimental live-camera enrollment and lookup flow:
- Face detection and 128-value descriptor generation run in the browser using the legacy open-source `face-api.js` 0.22.2 package. Model code and weights load from jsDelivr. No camera frame or profile photo is sent to the Edge Function.
- `supabase/functions/face-match/index.ts` accepts only an authenticated user's descriptor. It encrypts stored descriptors with AES-256-GCM using a separately configured `FACE_ENCRYPTION_KEY`; the encryption key must never be committed to Git or placed in frontend code.
- `face_match_templates`, `face_match_consent_events`, and `face_match_attempts` are private tables with RLS enabled and no grants for anon/authenticated. The Edge Function service role is the only intended reader/writer.
- Enrollment and scan consent are separate. The interface requires an 18+ self-confirmation. A scan is rate-limited to 10 attempts per account per hour. Withdrawal deletes the stored template.
- The matching function intentionally refuses enrollment and lookup until `FACE_MATCH_MAX_DISTANCE` is configured. Do not set this threshold by guessing: it must be calibrated against consenting test participants on the actual browser model, with false-match and false-rejection checks.
- The camera flow is not liveness detection. A person may be able to present a photo or screen to the camera. A result is only a possible profile match and must not be used for authentication, account recovery, payments, access control, or legal identity verification.
- The selected browser recognition package is legacy/experimental. Review its maintenance, model licensing, accuracy, accessibility, and security before any public release. Do not treat a successful build or a small test as proof of biometric compliance.
- Before public launch, publish a clear biometric notice and retention/deletion policy, obtain legally sufficient written/electronic consent where required, assess applicable state laws (including Illinois BIPA where relevant), test demographic performance, add robust anti-abuse controls, and arrange independent security/legal review. This document is not legal advice.

### Setup files (do not run until reviewed)
1. Apply `supabase/migrations/202612260001_opt_in_face_matching.sql` in the Supabase SQL Editor.
2. Deploy `supabase/functions/face-match/index.ts` as the Supabase Edge Function named `face-match`.
3. Set `FACE_ENCRYPTION_KEY` to a securely generated base64-encoded 32-byte random key in Supabase Function Secrets. Never reuse the Supabase service-role key as this encryption key.
4. Configure `FACE_MATCH_MAX_DISTANCE` only after controlled calibration. Until then the backend intentionally blocks enrollment and matching.
5. Only after the SQL and Edge Function are deployed and verified should the static site be deployed. The UI is not operational until all backend setup is complete.
