import type { Env } from "./types";

/** Minimal APNs stub — wire JWT + HTTP/2 in production using APNS_* secrets. */
export async function sendPush(env: Env, deviceToken: string, body: string): Promise<boolean> {
  if (!env.APNS_PRIVATE_KEY || !env.APNS_KEY_ID || !env.APNS_TEAM_ID) {
    return false;
  }
  // Production: send via APNs HTTP/2; avoid logging device tokens.
  void deviceToken;
  void body;
  void env;
  return true;
}