// Rate Me opt-in face matching endpoint.
// Deploy as Supabase Edge Function: face-match
// Required secrets: SUPABASE_URL, SUPABASE_ANON_KEY, SUPABASE_SERVICE_ROLE_KEY,
// FACE_ENCRYPTION_KEY (base64-encoded 32-byte key), FACE_MATCH_MAX_DISTANCE.
// The frontend must generate a 128-number face descriptor locally and must obtain
// separate, explicit consent before each scan. Never send raw camera frames here.
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.49.1";

const corsHeaders = {
  "Access-Control-Allow-Origin": "https://rate-me-3b5t.onrender.com",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};
const CONSENT_VERSION = "rate-me-face-match-v1";
const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });

function fromB64(value: string): Uint8Array {
  const raw = atob(value);
  return Uint8Array.from(raw, (c) => c.charCodeAt(0));
}
function toB64(value: Uint8Array): string {
  let binary = "";
  for (const byte of value) binary += String.fromCharCode(byte);
  return btoa(binary);
}
async function encryptionKey(): Promise<CryptoKey> {
  const encoded = Deno.env.get("FACE_ENCRYPTION_KEY") ?? "";
  const raw = fromB64(encoded);
  if (raw.length !== 32) throw new Error("FACE_ENCRYPTION_KEY must decode to exactly 32 bytes.");
  return await crypto.subtle.importKey("raw", raw, "AES-GCM", false, ["encrypt", "decrypt"]);
}
async function encryptDescriptor(descriptor: number[]) {
  const nonce = crypto.getRandomValues(new Uint8Array(12));
  const plain = new TextEncoder().encode(JSON.stringify(descriptor));
  const cipher = await crypto.subtle.encrypt({ name: "AES-GCM", iv: nonce }, await encryptionKey(), plain);
  return { encrypted_embedding: toB64(new Uint8Array(cipher)), encryption_nonce: toB64(nonce) };
}
async function decryptDescriptor(row: { encrypted_embedding: string; encryption_nonce: string }): Promise<number[]> {
  const plain = await crypto.subtle.decrypt(
    { name: "AES-GCM", iv: fromB64(row.encryption_nonce) },
    await encryptionKey(),
    fromB64(row.encrypted_embedding),
  );
  const value = JSON.parse(new TextDecoder().decode(plain));
  if (!Array.isArray(value) || value.length !== 128 || !value.every((n) => Number.isFinite(n))) {
    throw new Error("Stored biometric template is invalid.");
  }
  return value;
}
function validDescriptor(value: unknown): value is number[] {
  return Array.isArray(value) && value.length === 128 &&
    value.every((n) => typeof n === "number" && Number.isFinite(n) && Math.abs(n) <= 10);
}
function euclideanDistance(a: number[], b: number[]): number {
  let sum = 0;
  for (let i = 0; i < 128; i++) sum += (a[i] - b[i]) ** 2;
  return Math.sqrt(sum);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  try {
    const url = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    if (!url || !anonKey || !serviceKey) return json({ error: "Face matching is not configured." }, 503);

    const authHeader = req.headers.get("Authorization") ?? "";
    if (!authHeader.startsWith("Bearer ")) return json({ error: "Sign in first." }, 401);
    const userClient = createClient(url, anonKey, { global: { headers: { Authorization: authHeader } } });
    const { data: authData, error: authError } = await userClient.auth.getUser();
    if (authError || !authData.user) return json({ error: "Your session is invalid. Please sign in again." }, 401);
    const admin = createClient(url, serviceKey, { auth: { persistSession: false, autoRefreshToken: false } });

    const body = await req.json();
    const action = body?.action;
    if (action === "withdraw") {
      const { error: deleteError } = await admin.from("face_match_templates").delete().eq("user_id", authData.user.id);
      if (deleteError) throw deleteError;
      await admin.from("face_match_consent_events").insert({
        user_id: authData.user.id, event: "withdrawn", consent_version: CONSENT_VERSION,
      });
      return json({ ok: true, message: "Face matching enrollment deleted." });
    }

    if (action === "enroll") {
      if (body?.consent !== true || body?.consentVersion !== CONSENT_VERSION || body?.adultConfirmed !== true) {
        return json({ error: "Explicit current consent and adult confirmation are required to enroll." }, 400);
      }
      if (!validDescriptor(body?.descriptor)) return json({ error: "A valid on-device face descriptor is required." }, 400);
      const maxDistanceText = Deno.env.get("FACE_MATCH_MAX_DISTANCE");
      if (!maxDistanceText || !Number.isFinite(Number(maxDistanceText))) {
        return json({ error: "Enrollment is disabled until a validated duplicate-check threshold is configured." }, 503);
      }
      const maxDistance = Number(maxDistanceText);
      if (maxDistance <= 0 || maxDistance >= 2) return json({ error: "The configured match threshold is invalid." }, 503);
      const { data: existingRows, error: existingError } = await admin.from("face_match_templates")
        .select("user_id, encrypted_embedding, encryption_nonce").neq("user_id", authData.user.id);
      if (existingError) throw existingError;
      for (const row of existingRows ?? []) {
        const stored = await decryptDescriptor(row);
        if (euclideanDistance(body.descriptor, stored) <= maxDistance) {
          return json({ error: "This face may already be enrolled on another Rate Me account. Contact support if you believe this is a mistake." }, 409);
        }
      }
      const encrypted = await encryptDescriptor(body.descriptor);
      const { error } = await admin.from("face_match_templates").upsert({
        user_id: authData.user.id, ...encrypted, consent_version: CONSENT_VERSION, consented_at: new Date().toISOString(),
      });
      if (error) throw error;
      await admin.from("face_match_consent_events").insert({
        user_id: authData.user.id, event: "enrolled", consent_version: CONSENT_VERSION, adult_confirmed: true,
      });
      return json({ ok: true, message: "Your opt-in face template was securely enrolled." });
    }

    if (action === "match") {
      if (body?.scanConsent !== true || body?.adultConfirmed !== true) return json({ error: "Scan consent and adult confirmation are required." }, 400);
      if (!validDescriptor(body?.descriptor)) return json({ error: "A valid on-device face descriptor is required." }, 400);
      const maxDistanceText = Deno.env.get("FACE_MATCH_MAX_DISTANCE");
      if (!maxDistanceText || !Number.isFinite(Number(maxDistanceText))) {
        return json({ error: "Matching is disabled until a validated match threshold is configured." }, 503);
      }
      const maxDistance = Number(maxDistanceText);
      if (maxDistance <= 0 || maxDistance >= 2) return json({ error: "The configured match threshold is invalid." }, 503);

      const { data: recentAttempts, error: attemptsError } = await admin.from("face_match_attempts")
        .select("id").eq("user_id", authData.user.id)
        .gte("attempted_at", new Date(Date.now() - 60 * 60 * 1000).toISOString());
      if (attemptsError) throw attemptsError;
      if ((recentAttempts ?? []).length >= 10) {
        return json({ error: "You have reached the face-search limit. Please try again later." }, 429);
      }
      await admin.from("face_match_attempts").delete()
        .lt("attempted_at", new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString());
      const { error: attemptInsertError } = await admin.from("face_match_attempts").insert({ user_id: authData.user.id });
      if (attemptInsertError) throw attemptInsertError;

      const { data: rows, error } = await admin.from("face_match_templates")
        .select("user_id, encrypted_embedding, encryption_nonce")
        .neq("user_id", authData.user.id);
      if (error) throw error;

      let best: { user_id: string; distance: number } | null = null;
      for (const row of rows ?? []) {
        const stored = await decryptDescriptor(row);
        const distance = euclideanDistance(body.descriptor, stored);
        if (!best || distance < best.distance) best = { user_id: row.user_id, distance };
      }
      if (!best || best.distance > maxDistance) return json({ matched: false });
      const { data: profile, error: profileError } = await admin.from("profiles")
        .select("id, display_name, avatar_url").eq("id", best.user_id).maybeSingle();
      if (profileError) throw profileError;
      if (!profile) return json({ matched: false });
      return json({
        matched: true,
        profile: { id: profile.id, display_name: profile.display_name, avatar_url: profile.avatar_url },
        confidence: "possible-match",
      });
    }
    return json({ error: "Unknown action." }, 400);
  } catch (error) {
    console.error("face-match error", error);
    return json({ error: "The face-matching request could not be completed." }, 500);
  }
});
