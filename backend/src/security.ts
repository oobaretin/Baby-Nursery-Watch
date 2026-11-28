import type { Env, NurseryItem } from "./types";

const MAX_BODY_BYTES = 256 * 1024;
const MAX_MATCH_ITEMS = 64;
const MAX_FIELD_LEN = 256;
const EXPECTED_BUNDLE_ID = "com.babynurserywatch.app";
/** APNs device tokens are typically 64 hex chars; allow a small margin for encoding variants. */
const DEVICE_TOKEN_RE = /^[0-9a-fA-F]{32,128}$/;

const RATE_LIMITS: Record<string, { limit: number; windowSec: number }> = {
  match: { limit: 60, windowSec: 60 },
  register: { limit: 30, windowSec: 60 },
};

export const SECURITY_HEADERS: Record<string, string> = {
  "content-type": "application/json; charset=utf-8",
  "x-content-type-options": "nosniff",
  "cache-control": "no-store",
  "referrer-policy": "no-referrer",
};

export function jsonResponse(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: SECURITY_HEADERS,
  });
}

export function requireAdmin(request: Request, env: Env): Response | null {
  const secret = env.ADMIN_SECRET;
  if (!secret) {
    return jsonResponse({ error: "admin_not_configured" }, 503);
  }
  const auth = request.headers.get("Authorization") ?? "";
  if (auth !== `Bearer ${secret}`) {
    return jsonResponse({ error: "unauthorized" }, 401);
  }
  return null;
}

export async function readJsonBody<T>(request: Request): Promise<T | Response> {
  const length = Number(request.headers.get("content-length") ?? "0");
  if (length > MAX_BODY_BYTES) {
    return jsonResponse({ error: "payload_too_large" }, 413);
  }
  const raw = await request.text();
  if (raw.length > MAX_BODY_BYTES) {
    return jsonResponse({ error: "payload_too_large" }, 413);
  }
  try {
    return JSON.parse(raw) as T;
  } catch {
    return jsonResponse({ error: "invalid_json" }, 400);
  }
}

function sanitizeField(value: unknown, maxLen = MAX_FIELD_LEN): string {
  if (typeof value !== "string") return "";
  return value.trim().slice(0, maxLen);
}

function optionalField(value: unknown): string | null {
  if (value === null || value === undefined) return null;
  const s = sanitizeField(value);
  return s.length === 0 ? null : s;
}

export function validateNurseryItems(items: unknown): NurseryItem[] | Response {
  if (!Array.isArray(items)) {
    return jsonResponse({ error: "items_must_be_array" }, 400);
  }
  if (items.length > MAX_MATCH_ITEMS) {
    return jsonResponse({ error: "too_many_items" }, 400);
  }
  const out: NurseryItem[] = [];
  for (const raw of items) {
    if (typeof raw !== "object" || raw === null) continue;
    const row = raw as Record<string, unknown>;
    const brand = sanitizeField(row.brand);
    const productName = sanitizeField(row.productName);
    if (!brand || !productName) continue;
    out.push({
      id: sanitizeField(row.id, 64) || crypto.randomUUID(),
      category: sanitizeField(row.category, 64) || "other",
      brand,
      productName,
      modelOrUPC: optionalField(row.modelOrUPC),
      barcode: optionalField(row.barcode),
    });
  }
  return out;
}

export function validateDeviceRegistration(body: Record<string, unknown>): Response | {
  deviceToken: string;
  bundleId: string;
  isPro: boolean;
  optIn: boolean;
} {
  const deviceToken = sanitizeField(body.deviceToken, 128);
  const bundleId = sanitizeField(body.bundleId, 128);
  if (!deviceToken || !bundleId) {
    return jsonResponse({ error: "deviceToken and bundleId required" }, 400);
  }
  if (!DEVICE_TOKEN_RE.test(deviceToken)) {
    return jsonResponse({ error: "invalid_device_token" }, 400);
  }
  if (bundleId !== EXPECTED_BUNDLE_ID) {
    return jsonResponse({ error: "invalid_bundle_id" }, 400);
  }
  // Pro status is client-reported until App Store Server API verification is wired up.
  return {
    deviceToken,
    bundleId,
    isPro: Boolean(body.isPro),
    optIn: Boolean(body.optIn),
  };
}

export async function enforceRateLimit(
  request: Request,
  cache: KVNamespace,
  routeKey: string
): Promise<Response | null> {
  const config = RATE_LIMITS[routeKey];
  if (!config) return null;
  const ip = request.headers.get("CF-Connecting-IP") ?? "unknown";
  const window = Math.floor(Date.now() / 1000 / config.windowSec);
  const key = `rl:${routeKey}:${ip}:${window}`;
  const current = Number((await cache.get(key)) ?? "0");
  if (current >= config.limit) {
    return jsonResponse({ error: "rate_limited" }, 429);
  }
  await cache.put(key, String(current + 1), { expirationTtl: config.windowSec + 10 });
  return null;
}