# Rate Me — secure foundation

## Current state
The deployed Rate Me site is still a prototype. This repository now includes the first database migration for a real account foundation. It does not turn on registration by itself.

## Planned first milestone
- Supabase Auth handles registration, sign-in, verification, and sessions.
- PostgreSQL stores only the member's chosen display name, optional pronouns/bio, private avatar path, and visibility choice.
- Row Level Security (RLS) ensures members can manage only their own profile. Signed-out visitors can read only profiles that explicitly opt into public visibility.
- Profile photos are stored in a private bucket with per-user folder policies. The first release does not expose photos publicly.
- No facial recognition, face matching, biometric templates, bank credentials, card numbers, ratings, insults, or payments are included in this first milestone.

## Setup
1. Create a Supabase project on the Free plan for development/testing. Free projects can pause after a week of inactivity and do not include automatic database backups; do not treat this as a production reliability plan.
2. In Supabase SQL Editor, run supabase/migrations/001_secure_accounts.sql.
3. Configure Auth email confirmation and the allowed site URL/redirect URLs for the deployed Rate Me domain.
4. Add only the Supabase project URL and publishable/anon key to the frontend configuration. These are public client values; never place a service-role/secret key in browser code or GitHub.
5. Verify RLS using two separate test accounts: account A must not read/update account B's private profile or avatar. Verify signed-out visitors cannot read private profiles or any avatar objects.
6. Only after those checks should the account UI be connected and the feature described as ready for personal data.

## Security boundary
This is an initial foundation, not a security audit or launch approval. Do not upload real personal photos or sensitive information until auth, RLS, storage policies, deletion, abuse controls, and recovery procedures have been tested. Keep payments disabled until a compliant marketplace/payout design has been reviewed.
