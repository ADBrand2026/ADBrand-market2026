import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2.49.8";

const allowedOrigins = new Set([
  "https://adbrand2026.github.io",
  "http://localhost:3000",
  "http://127.0.0.1:5500",
]);

function response(status: number, body: Record<string, unknown>, origin: string) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
      "Access-Control-Allow-Origin": origin,
      "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "Vary": "Origin",
      "X-Content-Type-Options": "nosniff",
    },
  });
}

async function sha256Hex(value: string): Promise<string> {
  const bytes = new TextEncoder().encode(value);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

Deno.serve(async (req: Request) => {
  const requestOrigin = req.headers.get("origin") || "https://adbrand2026.github.io";
  if (!allowedOrigins.has(requestOrigin)) {
    return new Response("Origin not allowed", { status: 403, headers: { "Cache-Control": "no-store" } });
  }
  if (req.method === "OPTIONS") {
    return new Response("ok", {
      status: 200,
      headers: {
        "Access-Control-Allow-Origin": requestOrigin,
        "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Vary": "Origin",
      },
    });
  }
  if (req.method !== "POST") return response(405, { ok: false, error: "Method not allowed" }, requestOrigin);

  const supabaseUrl = Deno.env.get("SUPABASE_URL") || "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") || "";
  if (!supabaseUrl || !serviceRoleKey) {
    return response(503, { ok: false, code: "CACHE_UNAVAILABLE", error: "PIN verification service is temporarily unavailable" }, requestOrigin);
  }
  const admin = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  let payload: unknown;
  try { payload = await req.json(); } catch { return response(400, { ok: false, error: "Invalid JSON" }, requestOrigin); }
  const pin = String((payload as Record<string, unknown> | null)?.pincode ?? "").trim();
  if (!/^[1-9][0-9]{5}$/.test(pin)) return response(400, { ok: false, code: "INVALID_PIN", error: "Enter a valid six-digit Indian PIN" }, requestOrigin);

  // Durable shared limit: 12 requests per client IP in each rolling 10-minute bucket.
  // Hash the address with the server-only service key; never persist the raw IP.
  const clientIp = req.headers.get("cf-connecting-ip") || req.headers.get("x-real-ip") || "";
  if (!clientIp || clientIp.length > 128) {
    return response(503, { ok: false, code: "RATE_LIMIT_UNAVAILABLE", error: "PIN verification is temporarily unavailable; try again later" }, requestOrigin);
  }
  const clientKey = await sha256Hex(serviceRoleKey + ":" + clientIp);
  const { data: allowed, error: rateError } = await admin.rpc("consume_pin_lookup_rate_limit", { p_client_key: clientKey });
  if (rateError || allowed !== true) {
    if (rateError) console.error("PIN rate-limit check failed:", rateError.code || "unknown");
    return response(rateError ? 503 : 429, {
      ok: false,
      code: rateError ? "RATE_LIMIT_UNAVAILABLE" : "RATE_LIMITED",
      error: rateError ? "PIN verification is temporarily unavailable; try again later" : "Too many PIN checks. Please try again in 10 minutes",
    }, requestOrigin);
  }

  // Reuse verified postal records for 30 days so repeated PIN checks do not
  // repeatedly call the upstream postal directory.
  const { data: cachedRecord, error: cacheReadError } = await admin
    .from("india_postal_pincode_cache")
    .select("state,district,is_deliverable,checked_at")
    .eq("pincode", pin)
    .maybeSingle();
  if (!cacheReadError && cachedRecord) {
    const checkedAt = new Date(cachedRecord.checked_at).getTime();
    if (Number.isFinite(checkedAt) && Date.now() - checkedAt < 30 * 24 * 60 * 60 * 1000) {
      if (!cachedRecord.is_deliverable) {
        return response(200, { ok: false, code: "PIN_NOT_DELIVERABLE", error: "This PIN has no confirmed delivery post office; verify the PIN or use a deliverable address" }, requestOrigin);
      }
      const cachedState = String(cachedRecord.state || "");
      const cachedDistrict = String(cachedRecord.district || "");
      const cachedCity = /^delhi$/i.test(cachedState) ? "Delhi" : cachedDistrict;
      return response(200, {
        ok: true,
        code: "PIN_DELIVERABLE",
        pincode: pin,
        city: cachedCity,
        district: cachedDistrict,
        state: cachedState,
        officeCount: null,
        needsCityConfirmation: !cachedCity,
        source: "India postal directory (cached)",
      }, requestOrigin);
    }
  }

  const cache = async (state: string | null, district: string | null, isDeliverable: boolean) => {
    const { error } = await admin.from("india_postal_pincode_cache").upsert({
      pincode: pin,
      state,
      district,
      is_deliverable: isDeliverable,
      checked_at: new Date().toISOString(),
    }, { onConflict: "pincode" });
    if (error) {
      console.error("PIN cache write failed:", error.code || "unknown");
      throw new Error("PIN cache write failed");
    }
  };

  try {
    const upstream = await fetch("https://api.postalpincode.in/pincode/" + encodeURIComponent(pin), {
      method: "GET",
      headers: { "Accept": "application/json" },
      signal: AbortSignal.timeout(8000),
    });
    if (!upstream.ok) return response(503, { ok: false, code: "POSTAL_UPSTREAM_UNAVAILABLE", error: "Postal directory is temporarily unavailable" }, requestOrigin);
    const body = await upstream.json();
    const first = Array.isArray(body) ? body[0] : null;
    if (!first || first.Status !== "Success" || !Array.isArray(first.PostOffice) || first.PostOffice.length === 0) {
      await cache(null, null, false);
      return response(200, { ok: false, code: "PIN_NOT_FOUND", error: "No postal record found for this PIN" }, requestOrigin);
    }

    const offices = first.PostOffice.filter((office: Record<string, unknown>) =>
      office && String(office.DeliveryStatus ?? "").toLowerCase() === "delivery"
    );
    const unique = (rows: Record<string, unknown>[], key: string) => [...new Set(rows.map((office) =>
      String(office[key] ?? "").trim()
    ).filter(Boolean))];

    if (!offices.length) {
      const states = unique(first.PostOffice, "State");
      const districts = unique(first.PostOffice, "District");
      await cache(states.length === 1 ? states[0] : null, districts.length === 1 ? districts[0] : null, false);
      return response(200, { ok: false, code: "PIN_NOT_DELIVERABLE", error: "This PIN has no delivery post office; verify the PIN or use a deliverable address" }, requestOrigin);
    }

    const states = unique(offices, "State");
    const districts = unique(offices, "District");
    if (states.length !== 1) {
      await cache(null, null, false);
      return response(200, { ok: false, code: "PIN_AMBIGUOUS", error: "PIN maps to ambiguous state records; enter the city and state manually" }, requestOrigin);
    }

    const state = states[0];
    const district = districts.length === 1 ? districts[0].replace(/\s+(City|Urban|Rural|Suburban)$/i, "").trim() : "";
    const city = /^delhi$/i.test(state) ? "Delhi" : district;
    await cache(state, district || null, true);

    return response(200, {
      ok: true,
      code: "PIN_DELIVERABLE",
      pincode: pin,
      city,
      district,
      state,
      officeCount: offices.length,
      needsCityConfirmation: !city,
      source: "India postal directory",
    }, requestOrigin);
  } catch (error) {
    console.error("Postal lookup failed:", error instanceof Error ? error.name : "unknown");
    return response(503, { ok: false, code: "PIN_LOOKUP_UNAVAILABLE", error: "Postal lookup is temporarily unavailable; try again later" }, requestOrigin);
  }
});