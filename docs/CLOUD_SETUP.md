# Cloud setup (optional)

Baby & Nursery Watch runs fully on-device without the Worker. Enable Cloudflare when you want cached government recall payloads, server-side matching, and APNs fan-out for **Pro** users who opt in.

## Prerequisites

- Cloudflare account
- Wrangler CLI (`npm i -g wrangler`)
- Apple Developer account (APNs key `.p8` for push)

## 1. Create KV namespaces

```bash
cd backend
npm install
npx wrangler kv namespace create RECALL_CACHE
npx wrangler kv namespace create DEVICE_REGISTRY
```

Copy the returned IDs into `backend/wrangler.toml` for `RECALL_CACHE` and `DEVICE_REGISTRY`.

## 2. Deploy the Worker

```bash
npx wrangler deploy
```

Endpoints:

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/health` | Liveness |
| GET | `/v1/recalls` | Cached FDA + CPSC records |
| POST | `/v1/match` | Match posted nursery items |
| POST | `/v1/devices/register` | Store APNs token + Pro/opt-in |
| POST | `/v1/admin/refresh` | Force refresh recall cache |

Cron: every 6 hours (`0 */6 * * *`) refreshes KV and notifies opted-in Pro devices.

## 3. APNs secrets

```bash
npx wrangler secret put APNS_TEAM_ID
npx wrangler secret put APNS_KEY_ID
npx wrangler secret put APNS_PRIVATE_KEY
```

`APNS_TOPIC` defaults to `com.babynurserywatch.app` in `wrangler.toml`.

The Worker includes an APNs stub in `src/apns.ts`. Replace with JWT signing + HTTP/2 to Apple before production push.

## 4. iOS app

In **Settings → Worker base URL**, paste your Worker URL (no trailing slash), e.g. `https://babynurserywatch-api.<account>.workers.dev`.

Pro users with notifications enabled call `POST /v1/devices/register` when you wire token upload in a future build.

## 5. Local development

```bash
npx wrangler dev
curl http://127.0.0.1:8787/health
```

Use `.dev.vars` for local secrets (gitignored).