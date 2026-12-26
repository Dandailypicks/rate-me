# Rate Me face matching — setup checklist

**Do not deploy the Render website yet.** The frontend calls a Supabase Edge Function that must exist first. Matching is intentionally disabled until the recognition threshold is validated.

## Cost

This prototype uses the existing Supabase project and an open-source browser model. Supabase's Free plan is currently $0/month and includes 500,000 Edge Function invocations/month, 500 MB database, and 5 GB egress. Free projects pause after one week of inactivity. If usage exceeds quotas or the project needs a paid plan, stop and tell the owner the exact current price before upgrading. Do not enable paid add-ons or change plans without approval.

## Required Supabase steps

Project: `ecgdbeuzkvolzegbtwrh`

1. In Supabase Dashboard, open SQL Editor.
2. Open `supabase/migrations/202612260001_opt_in_face_matching.sql` in this repository and copy the complete SQL.
3. Paste into a new SQL query and run it. Confirm the three tables exist: `face_match_templates`, `face_match_consent_events`, `face_match_attempts`.
4. Open Edge Functions and create a function named exactly `face-match`.
5. Copy the complete contents of `supabase/functions/face-match/index.ts` into the function editor and deploy it.
6. Open Edge Function Secrets. Add `FACE_ENCRYPTION_KEY` with a securely generated random 32-byte key encoded as Base64. Generate it locally using a cryptographically secure generator; do not use a password, the Supabase service-role key, or any key committed to Git. Keep it private.
7. Do **not** set `FACE_MATCH_MAX_DISTANCE` yet. The endpoint intentionally returns 503 for enroll and match until the distance threshold is calibrated with test volunteers using the same browser model. Do not guess a threshold.
8. Test only the withdrawal path with an authenticated test account first. Do not enroll real users until the biometric notice, retention/deletion policy, security review, and test plan are complete.

## Current prototype limitations

- Camera frames are processed in the browser. A 128-number face descriptor is sent to the Edge Function.
- Stored descriptors are encrypted at rest with AES-GCM; the key is a Supabase Function Secret.
- The function requires a signed-in user, adult self-confirmation, separate enrollment and scan consent, and limits a user to 10 lookups per hour.
- The model is experimental and does not provide reliable liveness/anti-spoofing. A photo or screen may fool the camera.
- Similarity matching has not been calibrated for this app's actual users. A false match or missed match is possible.
- Do not use this for legal identity, account recovery, authentication, payments, safety decisions, or access control.
- This is not yet cleared for public release. Obtain qualified privacy/legal review for biometric consent and applicable laws before enrolling members.

## Deployment order

1. Review and apply the SQL.
2. Deploy the Edge Function.
3. Add the encryption secret.
4. Complete calibration and privacy/security testing.
5. Only then deploy the Render website.

The website should not be deployed as a working face-matching feature until steps 1–4 are complete.
