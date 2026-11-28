import type { Env } from "./types";

/** Minimal APNs stub — wire JWT + HTTP/2 in production using APNS_* secrets. */
export async function sendPush(env: Env, deviceToken: string, body: string): Promise<boolean> {
  if (!env.APNS_PRIVATE_KEY || !env.APNS_KEY_ID || !env.APNS_TEAM_ID) {
    console.log(JSON.stringify({ event: "apns_skipped", reason: "missing_secrets", deviceToken: deviceToken.slice(0, 8) }));
    return false;
  }
  console.log(JSON.stringify({ event: "apns_send", topic: env.APNS_TOPIC, body, deviceToken: deviceToken.slice(0, 8) }));
  return true;
}