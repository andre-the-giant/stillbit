# StillBit

A calm, honest Screen Time blocker for iPhone. Paid once: no subscription, no account, no ads, no tracking. All data stays on the device.

- Swift 6, SwiftUI, iOS 17.0+
- Apple frameworks only: FamilyControls, ManagedSettings, ManagedSettingsUI, DeviceActivity, WidgetKit
- English and French

See [docs/RELEASE.md](docs/RELEASE.md) to publish on the App Store, [docs/PLAN.md](docs/PLAN.md) for architecture and roadmap, [docs/DESIGN.md](docs/DESIGN.md) for the design system, [docs/PROGRESS.md](docs/PROGRESS.md) for what to test on the iPhone, [docs/ENTITLEMENTS.md](docs/ENTITLEMENTS.md) for bundle IDs and entitlements, and [docs/PRIVACY.md](docs/PRIVACY.md) for the privacy policy.

## Requirements

- Xcode 26 or later on an Apple Silicon Mac
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`). It generates the Xcode project from `project.yml`.
- An Apple Developer account in team `G3W725JXPX`
- An iPhone running iOS 17 or later to test Screen Time behaviour (the Simulator can't apply shields or report usage)

## Build

```sh
xcodegen generate          # creates StillBit.xcodeproj (git-ignored); re-run after every pull
open StillBit.xcodeproj
```

From the command line:

```sh
# Build every target for the Simulator
xcodebuild -project StillBit.xcodeproj -scheme StillBit \
  -destination 'platform=iOS Simulator,name=iPhone 17' build

# Unit tests (fast, on the Mac, no Simulator needed)
cd Packages/StillBitKit && swift test

# The same tests through the Xcode scheme
xcodebuild -project StillBit.xcodeproj -scheme StillBit \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

To add a file, add it to the right folder and run `xcodegen generate`. Don't add files through the Xcode UI: the next generate overwrites the project.

### Localization (English and French)

Every user-facing string is a literal in SwiftUI or `String(localized:)`, stored in the target's `Localizable.xcstrings`. After a command-line build, sync the catalogs and list missing French translations:

```sh
python3 scripts/l10n.py                     # adds new keys, removes unused ones, lists missing fr
python3 scripts/l10n.py --fr new-fr.json    # applies {"English key": "French text"} translations
```

You can also edit translations in Xcode's String Catalog editor.

### App icon

`swift scripts/make_icon.swift StillBit/Resources/Assets.xcassets/AppIcon.appiconset` regenerates the three icon appearances (default, dark, tinted).

## Project layout

| Path | What |
|---|---|
| `StillBit/` | App target: SwiftUI screens and `@Observable` models |
| `Extensions/Monitor/` | DeviceActivityMonitor: applies and removes shields |
| `Extensions/ShieldConfig/` | Custom blocking screen |
| `Extensions/ShieldAction/` | Blocking-screen buttons |
| `Extensions/Report/` | DeviceActivityReport: today and 7-day stats |
| `Extensions/Widget/` | Home Screen widget |
| `Packages/StillBitKit/` | Shared code: `StillBitCore` (pure logic and BlockingEngine), `StillBitScreenTime` (Apple API adapters), `StillBitDesign` (theme) |

## Run on your iPhone

1. Connect the iPhone, unlock it, and trust the Mac. On iOS 16 and later, turn on **Settings › Privacy & Security › Developer Mode** and restart.
2. In Xcode, select the **StillBit** scheme and your iPhone as the destination.
3. Signing is automatic with team `G3W725JXPX`. The first build registers the App IDs and adds the **Family Controls (Development)** and **App Groups** capabilities to them. If Xcode reports a provisioning error, open *Signing & Capabilities* for each target once and let Xcode fix it.
4. Press **Run**. On first launch, accept the Screen Time prompt (Face ID or passcode).
5. To see logs from the extensions, open **Console.app**, select the iPhone, and filter on `StillBit`.

Development signing is enough for your own devices. TestFlight and the App Store need the Distribution entitlement (below).

### Must be tested on the device

The Simulator can't show the authorization prompt for real, can't list your apps in the picker, can't apply shields, can't fire DeviceActivity schedules or thresholds, and can't report usage. Test all of these on the iPhone. Layout, localization, Dynamic Type and unit tests work in the Simulator or on the Mac.

## Requesting the Family Controls (Distribution) entitlement

Development signing works without it, but TestFlight and the App Store need **Family Controls (Distribution)**. Apple now grants it **once per team**, with a single form (no longer one request per bundle ID).

1. Sign in to developer.apple.com as the Account Holder of team `G3W725JXPX`.
2. Open <https://developer.apple.com/contact/request/family-controls-distribution>. The form shows your name, email and team, and Apple's terms.
3. Read the terms (StillBit fits purpose 2: individual focus and personal device usage management), then click **Get Entitlement**.
4. Wait for Apple: it may be granted right away or after a review by email.
5. Once granted, open *Certificates, Identifiers & Profiles › Identifiers* and turn on **Family Controls (Distribution)** for these 5 App IDs, then save each one:

```
com.yourwebsquad.stillbit
com.yourwebsquad.stillbit.monitor
com.yourwebsquad.stillbit.shield-config
com.yourwebsquad.stillbit.shield-action
com.yourwebsquad.stillbit.report
```

The widget (`com.yourwebsquad.stillbit.widget`) doesn't need it. The code needs no change: the targets already declare `com.apple.developer.family-controls`, and automatic signing creates the distribution profiles when you archive.

## App Store notes

StillBit is **free to download**, with a free 7-day trial and a one-time unlock (StoreKit 2, no server, no subscription).

- Free version: one list and focus sessions. Full version: unlimited lists, schedules, daily limits, strict mode, widget daily total. The rule lives in `License` and `FreeTier` (StillBitCore); the engine ignores schedules and limits without the full version, but keeps their data.
- In App Store Connect, under *In-App Purchases*, create two **Non-Consumable** products:

  | Product ID | Reference name | Price | Family Sharing |
  |---|---|---|---|
  | `com.yourwebsquad.stillbit.unlock` | StillBit for life | CA$4.99 | On |
  | `com.yourwebsquad.stillbit.trial7` | 7-Day Trial | Free (CA$0) | Off |

  Apple asks non-subscription apps to offer trials as a free non-consumable named this way (App Review Guideline 3.1.1). Add an English and a French display name to each, and a review screenshot of the unlock screen.
- Set the app's price to **Free**. Join the **App Store Small Business Program** (15% commission instead of 30%).
- Local testing: the scheme uses `StillBit/Resources/StillBit.storekit`, so purchases work in the Simulator and on a device run from Xcode without App Store Connect. Reset them in Xcode with *Debug › StoreKit › Manage Transactions*.
- App Privacy: "Data Not Collected" (see [docs/PRIVACY.md](docs/PRIVACY.md)). Apple handles payments; StillBit only reads what you own from StoreKit on the device.
