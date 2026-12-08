# Entitlements

Team: Your Web Squad LTD (`G3W725JXPX`)
App Group: `group.com.yourwebsquad.stillbit`

## Family Controls (Distribution): one team-wide request, then enabled on each App ID below

Submit one request at <https://developer.apple.com/contact/request/family-controls-distribution> for **each** of these 5 bundle IDs:

| # | Bundle ID | Target | Why it needs Family Controls |
|---|---|---|---|
| 1 | `com.yourwebsquad.stillbit` | StillBit (app) | Asks for authorization, shows FamilyActivityPicker, applies shields, starts monitoring |
| 2 | `com.yourwebsquad.stillbit.monitor` | StillBitMonitor | DeviceActivityMonitor: applies and removes shields when schedules and limits start and end |
| 3 | `com.yourwebsquad.stillbit.shield-config` | StillBitShieldConfig | ShieldConfigurationDataSource: custom blocking screen |
| 4 | `com.yourwebsquad.stillbit.shield-action` | StillBitShieldAction | ShieldActionDelegate: blocking-screen buttons |
| 5 | `com.yourwebsquad.stillbit.report` | StillBitReport | DeviceActivityReport extension: usage stats |

**Not needed:** `com.yourwebsquad.stillbit.widget` (StillBitWidget) only reads the App Group and does not call any Screen Time API.

## Per-target entitlements (as set in `project.yml`)

| Target | `com.apple.developer.family-controls` | `com.apple.security.application-groups` |
|---|---|---|
| StillBit | ✔ | `group.com.yourwebsquad.stillbit` |
| StillBitMonitor | ✔ | `group.com.yourwebsquad.stillbit` |
| StillBitShieldConfig | ✔ | `group.com.yourwebsquad.stillbit` |
| StillBitShieldAction | ✔ | `group.com.yourwebsquad.stillbit` |
| StillBitReport | ✔ | `group.com.yourwebsquad.stillbit` |
| StillBitWidget | — | `group.com.yourwebsquad.stillbit` |

## Development vs Distribution

- **Development** (`com.apple.developer.family-controls` with development signing) is available to every team. Xcode automatic signing adds the capability to the App IDs, so you can run on your own iPhone right away.
- **Distribution** (TestFlight and App Store) needs Apple's approval for each bundle ID above. Until a bundle ID is approved, an archive that contains it can't be signed for distribution. Approval usually takes from a few days to a few weeks.
- After approval, open each App ID in Certificates, Identifiers & Profiles and check that the *Family Controls (Distribution)* capability is shown, then let Xcode regenerate the profiles.
