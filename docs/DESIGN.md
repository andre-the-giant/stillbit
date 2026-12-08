# StillBit design system: "Midnight & Brass"

Built from UI UX Pro Max output (SwiftUI stack). Tokens live in `Packages/StillBitKit/Sources/StillBitDesign/Theme.swift`; views use only these names.

## Color (light / dark)

| Token | Light | Dark | Use |
|---|---|---|---|
| `background` | `#FAFAF9` | `#0C0A09` | Screen background |
| `surface` | `#FFFFFF` | `#1C1917` | Cards, widget |
| `surfaceRaised` | `#F5F5F4` | `#292524` | Unselected chips, tracks |
| `ink` | `#1C1917` | `#FAFAF9` | Primary text |
| `inkSecondary` | `#57534E` | `#D6D3D1` | Body and secondary text |
| `inkTertiary` | `#78716C` | `#A8A29E` | Labels, captions (≥ 4.5:1 on surface) |
| `hairline` | `#E7E5E4` | `#34302D` | Card borders, dividers |
| `accent` (brass) | `#A16207` | `#CA8A04` | Primary actions, selection, progress |
| `accentSoft` | `#FEF3C7` | `#2A2010` | Icon tiles, badges |
| `onAccent` | `#FFFFFF` | `#0C0A09` | Text on brass |
| `danger` | `#B91C1C` | `#F87171` | Destructive actions, errors |
| `calm` | `#4D7C5F` | `#86B49A` | Success states |

## Type

- New York (system serif): `stillDisplay` (large title), `stillTitle` (title 2), `stillNumber` (tabular digits for timers and totals).
- SF Pro for everything else, always Dynamic Type text styles.

## Space and shape

4-pt rhythm: 4 / 8 / 12 / 16 / 24 / 32 / 48. Card radius 22 (continuous), controls 16, chips 10. Touch targets ≥ 44 pt.

## Motion

- Springs: `snappy` 0.25 s (in-place changes), `smooth` 0.4 s (cards, screens), exits 0.18 s.
- Meaningful only: matched geometry from "Focus now" to the running session, rolling digits (`numericText`), a slow breathing ring while a session runs, staggered entry of onboarding rows (~120 ms apart).
- Haptics: start, success, selection, error, and a heavy impact when strict mode is confirmed.
- Reduce Motion: transitions become crossfades, and the breathing and offsets stop.
- Motion.dev / 21st.dev served as references only. Both are web libraries; all effects are native SwiftUI.

## Brand mark

A ring around a single still dot. It's drawn in code (`StillMark`, `ShieldMark`), and the app icon comes from `scripts/make_icon.swift`.
