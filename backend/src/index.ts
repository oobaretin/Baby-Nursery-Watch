import { sendPush } from "./apns";
import { matchItems } from "./matcher";
import { getCachedRecalls, refreshRecallCache } from "./recalls";
import type { Env, NurseryItem } from "./types";

interface DeviceRegistration {
  deviceToken: string;
  bundleId: string;
  isPro: boolean;
  optIn: boolean;
  updatedAt: string;
}

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}

export default {
  async fetch(request: Request, env: Env, ctx: ExecutionContext): Promise<Response> {
    const url = new URL(request.url);

    if (url.pathname === "/health") {
      return json({ ok: true, service: "babynurserywatch-api" });
    }

    if (url.pathname === "/v1/recalls" && request.method === "GET") {
      const cached = await getCachedRecalls(env.RECALL_CACHE);
      return json(cached.recalls);
    }

    if (url.pathname === "/v1/match" && request.method === "POST") {
      const payload = (await request.json()) as { items?: NurseryItem[] };
      const items = payload.items ?? [];
      const { recalls } = await getCachedRecalls(env.RECALL_CACHE);
      const matches = matchItems(items, recalls);
      return json({ matches, recallsFetchedAt: new Date().toISOString() });
    }

    if (url.pathname === "/v1/devices/register" && request.method === "POST") {
      const body = (await request.json()) as Partial<DeviceRegistration>;
      if (!body.deviceToken || !body.bundleId) {
        return json({ error: "deviceToken and bundleId required" }, 400);
      }
      const record: DeviceRegistration = {
        deviceToken: body.deviceToken,
        bundleId: body.bundleId,
        isPro: Boolean(body.isPro),
        optIn: Boolean(body.optIn),
        updatedAt: new Date().toISOString(),
      };
      await env.DEVICE_REGISTRY.put(`device:${record.deviceToken}`, JSON.stringify(record));
      return json({ ok: true });
    }

    if (url.pathname === "/v1/admin/refresh" && request.method === "POST") {
      const recalls = await refreshRecallCache(env.RECALL_CACHE);
      return json({ count: recalls.length });
    }

    return json({ error: "not_found" }, 404);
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