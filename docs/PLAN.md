# StillBit — v1 Plan

Status: **v1 built 2026-12-07; next: on-device testing (docs/PROGRESS.md)**. Decisions are recorded in §9.

## 1. Product summary

Native iOS Screen Time blocker. Paid once, no subscription, no account, no ads, no tracking, all data on device. English + French. iOS 17.0+, Swift 6, SwiftUI. Apple frameworks only: FamilyControls, ManagedSettings, ManagedSettingsUI, DeviceActivity, WidgetKit.

## 2. Platform constraints that shape the design

These are Apple rules, not choices. The design works around each one.

| Constraint | Consequence for StillBit |
|---|---|
| A DeviceActivity schedule must last **at least 15 min** (`intervalTooShort`). | Focus sessions last 15 min or more. A "break" from the shield also lasts 15 min. |
| **20 monitored activities** at most per app (`excessiveActivities`). | One activity per schedule (not one per weekday, see §5.3). One per limit, one per running session. The app blocks creation past a safe budget (18), and tests cover this. |
| Weekday schedules in DeviceActivity need one activity **per weekday**. | Instead, each schedule repeats **daily**. The monitor checks the weekday in `intervalDidStart` and does nothing on days that are not selected. |
| The monitor extension has a **~6 MB memory limit** and short run time. | The monitor imports only `StillBitCore` + the Screen Time adapters. No SwiftUI and no SwiftData in it. Data is small JSON in App Group UserDefaults. |
| The **report extension is sandboxed**: it can read the App Group but **cannot write** usage data out. | Stats are shown only inside the app, through `DeviceActivityReport` views. The widget **cannot** get exact screen time from the report (see §9, decision D4). |
| The shield configuration does not know **which** store blocked an app. | The shield extensions read `SharedStore` to know whether any strict block is active right now. |
| Screen Time APIs do nothing useful in the **Simulator**. | All Screen Time logic sits behind protocols. Unit tests run against fakes. Real behaviour is tested on the iPhone (see §8). |
| `.individual` authorization: the user can always revoke it in Settings or delete the app, and that removes every shield. | Strict mode is honest about this. It stops *impulsive* unlocking inside StillBit; it cannot stop a determined user. The warning text says so. |
| Threshold events are known to fire too early on some iOS versions. | Limits use `includesPastActivity` on iOS 17.4+. The monitor ignores a threshold that fires within a few seconds of `intervalDidStart` and logs it (on device only). |

## 3. Targets

Bundle ID prefix: `com.yourwebsquad`. App Group: `group.com.yourwebsquad.stillbit`. Team: Your Web Squad LTD (`G3W725JXPX`).

| Target | Type | Bundle ID | family-controls | App Group |
|---|---|---|---|---|
| StillBit | iOS app | `com.yourwebsquad.stillbit` | yes | yes |
| StillBitMonitor | DeviceActivityMonitor ext. | `com.yourwebsquad.stillbit.monitor` | yes | yes |
| StillBitShieldConfig | ShieldConfiguration ext. | `com.yourwebsquad.stillbit.shield-config` | yes | yes |
| StillBitShieldAction | ShieldAction ext. | `com.yourwebsquad.stillbit.shield-action` | yes | yes |
| StillBitReport | DeviceActivityReport ext. | `com.yourwebsquad.stillbit.report` | yes | yes |
| StillBitWidget | WidgetKit ext. | `com.yourwebsquad.stillbit.widget` | **no** (it only reads the App Group) | yes |
| StillBitKit tests | unit tests (package) | — | — | — |

So **5 bundle IDs** need the Family Controls (Distribution) request. The widget needs none, unless D4 changes that. The exact list goes in `docs/ENTITLEMENTS.md`.

Project generation: **XcodeGen**. `project.yml` is the source of truth and the generated `.xcodeproj` is git-ignored, so run `xcodegen` after each pull. `DEVELOPMENT_TEAM = G3W725JXPX` is set in `project.yml` (a team ID is not a secret).

## 4. Code layout

```
StillBit/                     app target (SwiftUI screens, @Observable models)
Extensions/Monitor/           DeviceActivityMonitor subclass → calls BlockingEngine
Extensions/ShieldConfig/      ShieldConfigurationDataSource
Extensions/ShieldAction/      ShieldActionDelegate
Extensions/Report/            DeviceActivityReportExtension + scenes (today, week)
Extensions/Widget/            TimelineProvider + views
Packages/StillBitKit/         local Swift package (not a third-party dependency)
  Sources/StillBitCore/       Foundation only: models, rules, BlockingEngine, SharedStore, protocols
  Sources/StillBitScreenTime/ adapters: ManagedSettingsStore, DeviceActivityCenter, AuthorizationCenter
  Sources/StillBitDesign/     colors, type, shared SwiftUI components, shared strings
  Tests/StillBitCoreTests/    schedule, limit, strict-mode, engine-reconcile, store tests
docs/  PLAN.md  ENTITLEMENTS.md  PRIVACY.md
```

Each target has its own `Localizable.xcstrings` for its own strings. Shared strings live in the package catalog (`String(localized:bundle: .module)`). Every catalog has `en` + `fr`, and no user-facing string is a literal outside a catalog.

## 5. Architecture

### 5.1 BlockingEngine (in StillBitCore, used by the app and the monitor)

```swift
protocol ShieldStoring   { func apply(_ s: ShieldSpec, to source: BlockSource); func clear(_ source: BlockSource); func clearAll() }
protocol ActivityScheduling { func startMonitoring(_ a: ActivitySpec) throws; func stop(_ ids: [ActivityID]); var monitored: [ActivityID] { get } }
protocol AuthorizationProviding { var status: AuthStatus { get }; func request() async throws }
protocol Clock { var now: Date { get } }

// Not tied to MainActor: the monitor extension calls it from its own callbacks.
final class BlockingEngine: Sendable {
  init(store: SharedStore, shields: ShieldStoring, scheduler: ActivityScheduling, clock: Clock, calendar: Calendar)
  func startSession(listIDs:, duration:) throws      // validates ≥15 min, strict rules
  func endSession() throws                           // refused while strict
  func extendSession(by:) throws                     // always allowed
  func syncMonitoring() throws                       // registers activities for schedules/limits
  func reconcile()                                   // desired state (pure) → apply/clear shields
  // monitor callbacks
  func intervalDidStart(_ id: ActivityID); func intervalDidEnd(_ id: ActivityID)
  func thresholdReached(_ id: ActivityID, event: EventID)
}
```

- `BlockSource` = `.session` | `.schedule(UUID)` | `.limit(UUID)` | `.break`. Each source has its own **named `ManagedSettingsStore`**. Overlapping blocks add up, and ending one never lifts another.
- `reconcile()` uses a pure function `BlockPlanner.desiredSources(at:state:)` to compute which sources should be active, then applies the difference. It runs on app launch, on foreground, after every edit, and in every monitor callback. This also repairs state if a callback was missed.
- Selections are kept as `Data` (JSON-encoded `FamilyActivitySelection`) in Core, so Core never imports FamilyControls. The adapter decodes them.

### 5.2 Data model (Codable, JSON in App Group UserDefaults)

```
BlockList     { id, name, selectionData: Data, createdAt }
Schedule      { id, name, listIDs: [UUID], weekdays: Set<Weekday>, start: TimeOfDay, end: TimeOfDay, isEnabled }
DailyLimit    { id, listID, budgetMinutes, isEnabled }
FocusSession  { id, listIDs, startedAt, endsAt, isStrict }        // at most one
BreakState    { endsAt }                                           // non-strict 15-min unlock, D3
Settings      { onboardingDone, strictMode: Bool, schemaVersion }
LimitStatus   { limitID, day: DayKey, reachedAt? }                 // written by the monitor
WidgetSnapshot{ activeBlockName?, endsAt?, approxTodayMinutes? }   // D4
```

`SharedStore` is a small wrapper around `UserDefaults(suiteName: appGroup)` with typed keys (`v1.lists`, …), one encoder and one decoder, and `schemaVersion` for migrations. **Why not SwiftData:** it uses too much memory for the monitor extension (6 MB), it is risky when several processes write to one store at once, and the data set is tiny. The UI observes changes through `@Observable` models that reload on `scenePhase` changes and after writes.

### 5.3 Rules (pure, unit-tested)

- **ScheduleRule:** `isActive(at:)`, overnight windows (22:00 → 07:00 count for the weekday they *start* on), `nextStart/nextEnd`, validation (end ≠ start, window ≥ 15 min, at least one weekday).
- **LimitRule:** budget → `DeviceActivityEvent` threshold, day rollover, "reached today" state, a reached limit cannot be raised in strict mode.
- **StrictPolicy:** one function per action, `canEndSession`, `canShorten`, `canExtend` (always), `canDisableSchedule(activeNow)`, `canDeleteList(inUse)`, `canRemoveAppsFromActiveList`, `canRaiseReachedLimit`, `canTurnOffStrict(whileBlocked)`, `showsUnlockButton`. The app UI, the engine and the shield extensions all call the same policy.
- **ActivityBudget:** session + schedules + limits + break ≤ 18 (of Apple's 20).

### 5.4 App UI

`RootView` checks `authorizationStatus` on every launch and foreground, then routes to Onboarding, PermissionLost, or the main `TabView`: **Today** (active block, start focus, today's report), **Lists**, **Schedules & Limits**, **Stats** (week report), **Settings** (strict mode, about, privacy). Small `@Observable` models: `AppModel`, `ListsModel`, `SessionModel`, `ScheduleModel`, `LimitModel`.

### 5.5 Shield extensions

- **Config:** our colors and logo, the app or website name (`localizedDisplayName`), a short rotating message (localized). Primary button "Close app". Secondary button "Take a 15-min break" **only when no strict block is active**; otherwise `nil` (hidden).
- **Action:** primary → `.close`. Secondary → engine starts a 15-min `.break` (lifts the non-strict stores, re-shields when the break ends) → `.defer`. It checks `StrictPolicy` again before acting.

### 5.6 Stats (report extension)

Two `DeviceActivityReport.Context`s: `.today` (total + top 5 apps + per-category bar) and `.week` (7-day bars + total + daily average + top apps). Filter: `.daily(during:)` for today, `.weekly`/last 7 days of segments for the week. Charts use Swift Charts (an Apple framework).

### 5.7 Widget

Small and medium sizes. Shows the active block (name + `Text(endsAt, style: .timer)`), or the next scheduled block, and today's screen time per D4. The app and the monitor call `WidgetCenter.shared.reloadAllTimelines()` after state changes.

## 5.8 Design and motion (premium, native)

- **Process:** UI UX Pro Max (`--stack swiftui`) for the design system and the pre-delivery checklist. Once D5 is chosen, it is written to `docs/DESIGN.md` as tokens in `StillBitDesign`: colors in an asset catalog with light and dark variants, spacing, radii, type roles. No raw hex in views.
- **Motion.dev / 21st.dev:** these are React/JS libraries and can't run in a native app. They serve only as **references** for feel and components. The effects are rebuilt natively with iOS 17 APIs: spring animations (`.smooth`, `.snappy`, `.bouncy` used sparingly), `PhaseAnimator` (a slow "breathing" ring during an active session), `KeyframeAnimator` (session start), `matchedGeometryEffect` (start card → active-session view), `contentTransition(.numericText())` (countdowns and totals), `symbolEffect` (SF Symbols), `sensoryFeedback` (haptics on start, end and limit reached), and staggered list entry (~60 ms per item, 300–450 ms in total).
- **Rules:** motion has to mean something (a state change), never decoration. Exits are faster than entries. Every animation has a `accessibilityReduceMotion` fallback (crossfade or none).
- **Type:** *New York* (Apple's serif) for display numbers and screen titles, *SF Pro* for UI text. Both are system fonts: Dynamic Type comes free and nothing needs bundling. The skill suggested Lora + Raleway (Google Fonts), which I decline: they need bundling and look less native.
- **Premium details:** generous spacing (density 3/10), continuous-corner cards, thin hairline separators, materials (`.ultraThinMaterial`) only on overlays, no emoji, SF Symbols only, custom app icon, polished empty states.
- **Blocking screen limit:** Apple only lets us set the background color and blur, the icon, the title, the subtitle and the button labels and colors. The brand shows through those alone.

## 6. Accessibility, localization, privacy

- Dynamic Type up to AX5 (no fixed heights, `ViewThatFits` where needed), VoiceOver labels and values on every control and chart (`accessibilityChartDescriptor`), contrast checked in light and dark, Reduce Motion respected.
- Strings come from catalogs only. Durations and times use `Duration.formatted` / `Date.FormatStyle`, so French formatting is automatic. The French copy is written, not machine-literal.
- `PrivacyInfo.xcprivacy` in every target: no tracking, no collected data types. Required-reason API: `NSPrivacyAccessedAPICategoryUserDefaults` with reason `1C8F.1` (App Group shared by the app and its extensions). `docs/PRIVACY.md` gives the plain-language policy.
- Family Sharing: an App Store Connect setting, no code needed.

## 7. Order of work (one session per step)

Each step: build → test → commit → 3-line "test on your phone" summary → update the checklist below → I suggest `/clear`.

- [x] 0. Plan approved, decisions D1–D5 answered
- [x] 1. XcodeGen project, all 6 targets, StillBitKit package skeleton, entitlements, App Group, xcstrings, PrivacyInfo, `.gitignore`, `docs/ENTITLEMENTS.md`. `xcodebuild build` for the Simulator passes.
- [x] 2. README (build, run on device, Family Controls Distribution request, one request per bundle ID) + `docs/PRIVACY.md`
- [x] 3. Core: SharedStore, models, protocols, fakes, BlockingEngine skeleton + first tests
- [x] 4. Onboarding + authorization (+ refusal path)
- [x] 5. Block lists (FamilyActivityPicker, several named lists)
- [x] 6. Focus session now
- [x] 7. Schedules (+ ScheduleRule tests)
- [x] 8. Daily limits (+ LimitRule tests)
- [x] 9. Strict mode (+ StrictPolicy tests, the warning screen before turning it on)
- [x] 10. Blocking screen (ShieldConfig + ShieldAction)
- [x] 11. Stats (report extension)
- [x] 12. Widget
- [x] 13. Permission health check (PermissionLost screen, deep link to Settings)
- [x] 14. Accessibility + French copy pass, final review

Notes:

- Tests run with `xcodebuild test -scheme StillBitKit -destination 'platform=iOS Simulator,…'`. Output is summarized to keep tokens down.
- Steps 3, 7, 8 and 9 have the most test code. Steps 1 and 2 are mechanical; Sonnet would handle them as well.

## 8. What needs the physical iPhone

Everything that touches a real shield or real usage: authorization prompt, picker contents, shields appearing or disappearing, schedule start and end, threshold events, shield buttons, report data, and permission loss. The Simulator is enough for layout, localization, Dynamic Type, and all unit tests. Development builds on your iPhone use the **Development** Family Controls entitlement, so you can test before Apple approves Distribution.

## 9. Decisions (approved 2026-12-07)

- **D1, bundle IDs:** prefix `com.yourwebsquad`, app `com.yourwebsquad.stillbit`, App Group `group.com.yourwebsquad.stillbit`, team `G3W725JXPX` (Your Web Squad LTD).
- **D2, project:** XcodeGen, with `project.yml` committed and `*.xcodeproj` git-ignored.
- **D3, unlock button:** non-strict shield shows "Take a 15-min break"; strict shows only "Close app".
- **D4, widget screen time:** approximate total (about 15 min accuracy) from a "track everything" activity with threshold events every 15 min. The user picks all categories once, in onboarding.
- **D5, visual style:** *Midnight & Brass*, dark-first. Near-black stone `#0C0A09`/`#1C1917`, brass accent `#A16207` (light) and `#CA8A04` (dark), warm stone light mode `#FAFAF9`. New York for display, SF Pro for text. See §5.8.
- **Git:** commit and push straight to `main`. Commit messages carry no tool attribution.
- **Autonomy:** the user lets steps run unattended. Stop only for something hard to undo that the plan does not settle, or for a new dependency.
