import { sendPush } from "./apns";
import { matchItems } from "./matcher";
import { getCachedRecalls, refreshRecallCache } from "./recalls";
import {
  enforceRateLimit,
  jsonResponse,
  readJsonBody,
  requireAdmin,
  validateDeviceRegistration,
  validateNurseryItems,
} from "./security";
import type { Env } from "./types";

interface DeviceRegistration {
  deviceToken: string;
  bundleId: string;
  isPro: boolean;
  optIn: boolean;
  updatedAt: string;
}

export default {
  async fetch(request: Request, env: Env, ctx: ExecutionContext): Promise<Response> {
    const url = new URL(request.url);

    if (url.pathname === "/health") {
      return jsonResponse({ ok: true, service: "babynurserywatch-api" });
    }

    if (url.pathname === "/v1/recalls" && request.method === "GET") {
      const cached = await getCachedRecalls(env.RECALL_CACHE);
      return jsonResponse(cached.recalls);
    }

    if (url.pathname === "/v1/match" && request.method === "POST") {
      const limited = await enforceRateLimit(request, env.RECALL_CACHE, "match");
      if (limited) return limited;
      const parsed = await readJsonBody<{ items?: unknown }>(request);
      if (parsed instanceof Response) return parsed;
      const validated = validateNurseryItems(parsed.items ?? []);
      if (validated instanceof Response) return validated;
      const { recalls } = await getCachedRecalls(env.RECALL_CACHE);
      const matches = matchItems(validated, recalls);
      return jsonResponse({ matches, recallsFetchedAt: new Date().toISOString() });
    }

    if (url.pathname === "/v1/devices/register" && request.method === "POST") {
      const limited = await enforceRateLimit(request, env.RECALL_CACHE, "register");
      if (limited) return limited;
      const parsed = await readJsonBody<Record<string, unknown>>(request);
      if (parsed instanceof Response) return parsed;
      const registration = validateDeviceRegistration(parsed);
      if (registration instanceof Response) return registration;
      const record: DeviceRegistration = {
        ...registration,
        updatedAt: new Date().toISOString(),
      };
      await env.DEVICE_REGISTRY.put(`device:${record.deviceToken}`, JSON.stringify(record));
      return jsonResponse({ ok: true });
    }

    if (url.pathname === "/v1/admin/refresh" && request.method === "POST") {
      const denied = requireAdmin(request, env);
      if (denied) return denied;
      const recalls = await refreshRecallCache(env.RECALL_CACHE);
      return jsonResponse({ count: recalls.length });
    }

    return jsonResponse({ error: "not_found" }, 404);
  },

  async scheduled(_controller: ScheduledController, env: Env, ctx: ExecutionContext): Promise<void> {
    ctx.waitUntil(
      (async () => {
        const recalls = await refreshRecallCache(env.RECALL_CACHE);
        const list = await env.DEVICE_REGISTRY.list({ prefix: "device:" });
        for (const key of list.keys) {
          const raw = await env.DEVICE_REGISTRY.get(key.name);
          if (!raw) continue;
          const device = JSON.parse(raw) as DeviceRegistration;
          if (!device.optIn || !device.isPro) continue;
          await sendPush(env, device.deviceToken, `Recall cache updated (${recalls.length} notices). Open the app to review possible matches.`);
        }
      })()
    );
  },
} satisfies ExportedHandler<Env>;