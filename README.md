# Baby & Nursery Watch

US-only, informational iOS app for parents tracking formula, baby food, bottles, and nursery gear against **public FDA and CPSC recall notices**. Not medical advice about infant feeding.

**Bundle ID:** `com.babynurserywatch.app`  
**Minimum iOS:** 17  
**Stack:** SwiftUI, SwiftData (local persistence), VisionKit barcodes, StoreKit 2, Swift package `BabyNurseryWatchCore`, optional Cloudflare Worker backend.

## Repository layout

```
BabyNurseryWatchCore/   # Shared models, parsers, recall matcher (unit tested)
ios/                    # Xcode 16+ app + StoreKit config
backend/                # Optional Cloudflare Worker (KV cache, cron, match, APNs stub)
docs/CLOUD_SETUP.md     # Worker + push deployment
docs/PRIVACY.md         # In-app privacy policy (GitHub URL in AppLegalLinks.swift)
docs/TERMS.md           # Terms of use
docs/APP_STORE_CHECKLIST.md
```

## Core loop

1. **Add item** — Scan food barcode (Open Food Facts) or enter brand/product/model for gear.
2. **Nursery list** — Status chips: **Clear** / **Review**.
3. **Match** — On-demand check (all users) against FDA food + device enforcement and CPSC recalls. Pro users can read cached payloads from the Worker.
4. **Alerts** — Inbox sorted by confidence (**Possible** before treating as urgent; **Strong** when brand + product/model align).
5. **Push** — When Worker + APNs secrets are configured and user is Pro/opted in (see cloud docs).

## Government & open data sources

Documented query entry points (no API keys required for basic openFDA usage):

| Source | Use | Example URL |
|--------|-----|-------------|
| openFDA food enforcement | Formula & baby food | `https://api.fda.gov/food/enforcement.json?limit=100` |
| openFDA device enforcement | Bottles, pumps, gear | `https://api.fda.gov/device/enforcement.json?limit=100` |
| CPSC SaferProducts REST | Nursery gear | `https://www.saferproducts.gov/RestWebServices/Recall?format=json` |
| CPSC RSS (alternate) | Human-readable feed | `https://www.cpsc.gov/Newsroom/CPSC-RSS-Feed/Recall-RSS` |
| Open Food Facts | Barcode prefill (food) | `https://world.openfoodfacts.org/api/v2/product/{barcode}.json` |

The app filters CPSC requests with `RecallDescription=child` for a narrower default set; adjust in `MatchService` if you want the full feed.

## Monetization

| Tier | Limits |
|------|--------|
| **Free** | Up to 8 nursery items, manual recall check |
| **Pro** | `babynurserywatch.pro.monthly`, `babynurserywatch.pro.yearly` — unlimited items, background checks (with Worker), push, daycare PDF export |

StoreKit testing: scheme **BabyNurseryWatch** uses `ios/Products.storekit` (listed at the project root in the navigator).

## Architecture

```mermaid
flowchart TB
  subgraph iOS
    UI[SwiftUI + Design System]
    SD[SwiftData + Repositories]
    Legacy[Legacy JSON migrator]
    Sub[StoreKit 2]
    UI --> SD
    Legacy -. one-time .-> SD
    UI --> Sub
    UI --> Core[BabyNurseryWatchCore Matcher]
  end

  subgraph APIs
    FDA[openFDA food + device]
    CPSC[CPSC REST]
    OFF[Open Food Facts]
  end

  subgraph Worker_optional[Cloudflare Worker optional]
    KV[(KV recall cache)]
    CRON[Cron 6h refresh]
    MATCH[POST /v1/match]
    DEV[POST /v1/devices/register]
    CRON --> KV
    MATCH --> KV
  end

  UI --> FDA
  UI --> CPSC
  UI --> OFF
  UI -. Pro .-> Worker_optional
  Core --> UI
```

## Build & test

### Core package

```bash
cd BabyNurseryWatchCore
swift test
```

### iOS app

1. Open `ios/BabyNurseryWatch.xcodeproj` in Xcode 16+.
2. **Simulator:** choose any iPhone simulator and Run (no team required).
3. **Physical device:** set a development team — either pick **Signing & Capabilities → Team** in Xcode, or copy `ios/Config/Local.xcconfig.example` to `ios/Config/Local.xcconfig` and set `DEVELOPMENT_TEAM`.
4. Run on a device for barcode scanning (VisionKit).

**Build failed?** If the error mentions *development team*, you're building for a real iPhone without signing. Use a simulator or add a team as above. If Xcode reports *no space left on device*, free disk space (e.g. `rm -rf ~/Library/Developer/Xcode/DerivedData/*`, clear `~/Library/Developer/CoreSimulator/Caches`, or remove unused simulators in Xcode → Devices and Simulators).

If no simulators appear after cleanup, add one in **Devices and Simulators → Simulators → +**.

**Install stuck on “Installing…” for minutes?** Check Activity Monitor for `update_dyld_sim_shared_cache`. After a simulator wipe or low disk, the first boot can rebuild the dyld cache (often 5–15 minutes). If it sits at ~0% CPU for an hour, quit Xcode/Simulator, run `killall com.apple.CoreSimulator.CoreSimulatorService`, remove `~/Library/Developer/CoreSimulator/Caches/dyld`, **reboot**, erase the sim (**Devices and Simulators → Erase**), then **Run once** (do not spam ⌘R). Re-download the iOS simulator runtime in Xcode **Settings → Platforms** if boot reports *Data Migration Failed*.

Command line:

```bash
cd ios
xcodebuild -scheme BabyNurseryWatch -destination 'platform=iOS Simulator,name=iPhone 16' build
```

### Worker (optional)

```bash
cd backend
npm install
npm run typecheck
npx wrangler dev
```

## Matcher design

- `MatchConfidence`: `strong` | `possible`
- Separate field-aware paths: `FDAMatcher` (food/device enforcement fields) and `CSCPMatcher` (product/manufacturer arrays)
- `RecallMatchOrchestrator` runs both, then `RecallMatchDeduplicator` keeps the highest confidence per item/recall/source
- Matches persist locally via **SwiftData** (`PersistenceController`, `NurseryRepository`, `RecallRepository`); legacy `NurseryStore` JSON migrates on first launch.

## iOS design system

Under `ios/BabyNurseryWatch/DesignSystem/`: tokens (`DesignTokens`, `DesignColors`, `DesignTypography`, `DesignMotion`), haptics, `PrimaryActionBar`, staggered appear / caution reveal, and success pulse. `AppTheme` forwards palette values for older call sites.

## Disclaimers (in-app)

- Informational only; not medical advice about infant feeding.
- **Possible** matches may be false positives — always use official government links in alert detail.

## License

Prototype scaffold for solo development. Before submission, work through `docs/APP_STORE_CHECKLIST.md`. Replace legal URLs in `AppLegalLinks.swift` if you host privacy/terms on your own domain.