# App Store release checklist

## Before you archive

- [ ] **Privacy Policy & Terms** linked in app (`docs/PRIVACY.md`, `docs/TERMS.md` on GitHub — replace URLs in `AppLegalLinks.swift` if you host elsewhere).
- [ ] **Release build** uses `BabyNurseryWatch-Release.entitlements` (`aps-environment` = production).
- [ ] **Push** certificate/key in Apple Developer; Worker APNs secrets set (`docs/CLOUD_SETUP.md`).
- [ ] **StoreKit** products created in App Store Connect matching `Products.storekit` IDs.
- [ ] **Screenshots** (6.7", 6.5", iPad if supported) — manual in Xcode Simulator or device.
- [ ] **App Privacy** questionnaire: no tracking; data types = user content (nursery list), purchase history (Apple), device ID (push token if opted in).

## Crash & diagnostics

- No third-party crash SDK is bundled by default. Use **Xcode → Organizer → Crashes** for TestFlight and App Store builds.
- Optional: add Sentry or Firebase Crashlytics and document the DSN in your internal runbook (not in git).

## Worker security

- [ ] `ADMIN_SECRET` set on deploy.
- [ ] Cloudflare **WAF rate limits** on `POST /v1/match` and `POST /v1/devices/register` (see `docs/CLOUD_SETUP.md`).
- [ ] Worker also applies per-IP limits via KV (defense in depth).

## Review notes (suggested)

> US-only informational recall tracker. Not medical advice. Government data sources cited in README. Subscriptions unlock unlimited items, optional push via our API, and PDF export.