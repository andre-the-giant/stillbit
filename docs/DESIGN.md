# StillBit design system: "Mist"

Built from UI UX Pro Max output (SwiftUI stack). Tokens live in `Packages/StillBitKit/Sources/StillBitDesign/Theme.swift`; views use only these names. The palette is cool graphite with a monochrome accent, so the nature photos bring the color. (The first style, "Midnight & Brass", was rejected because it read as brown.)

## Color (light / dark)

| Token | Light | Dark | Use |
|---|---|---|---|
| `background` | `#F5F6F8` | `#0B0D10` | Screen background |
| `surface` | `#FFFFFF` | `#15181C` | Cards, widget |
| `surfaceRaised` | `#EEF0F3` | `#1F2329` | Unselected chips, tracks |
| `ink` | `#0F172A` | `#F8FAFC` | Primary text |
| `inkSecondary` | `#475569` | `#CBD5E1` | Body and secondary text |
| `inkTertiary` | `#64748B` | `#94A3B8` | Labels, captions (≥ 4.5:1 on surface) |
| `hairline` | `#E2E8F0` | `#2A2F36` | Dark-mode card borders, dividers |
| `accent` | `#0F172A` | `#F8FAFC` | Primary buttons, selection, progress |
| `accentSoft` | `#E2E8F0` | `#252A31` | Icon tiles, badges |
| `onAccent` | `#FFFFFF` | `#0B0D10` | Text on accent |
| `toggleOn` | `#4F6D8A` | `#6B8BA8` | Switch track (keeps the white knob visible) |
| `danger` | `#B91C1C` | `#F87171` | Destructive actions, errors |
| `calm` | `#15803D` | `#4ADE80` | Success states |

## Photos

Today, onboarding and the permission screens sit on a full-screen nature photo (free Unsplash License) that matches the time of day: morning 05–11, day 11–17, evening 17–21, night 21–05. Each slot rotates daily. These screens are always shown in dark appearance, with a black scrim (35% → 75%) for legibility and frosted-glass cards (solid under Reduce Transparency). Photographers are credited in Settings › About. 11 photos are bundled (morning 4, day 3, evening 2, night 2), center-cropped to 1170×2532 JPEG, about 3.8 MB in total. If an image can't be loaded, a cool gradient for the slot stands in. To change a photo, edit `BackdropCatalog` in `StillBit/Support/Backdrop.swift`.

## Controls: the "ring and dot" language

Every control comes from the brand mark, a ring around a still dot:
- **Primary button:** filled capsule, a dot at the left holding the SF Symbol, a New York label aligned left, and a ring that ripples out of the dot on press. Always use a `Label` with an icon.
- **Secondary:** the same shape with an empty ring. **Destructive:** the same shape in red.
- **Quiet:** a text action whose underline draws in on press.
- **Ring icon button:** an icon inside a hairline ring (the + buttons).
- **Dot chip:** an empty ring when off, a filled dot when on, so selection isn't shown by color alone.
- **Switch:** the knob shows an empty ring when off and a dot when on.
- **Stepper:** − and + ring buttons around a New York value; adjustable with VoiceOver.
- **Segmented:** a sliding capsule.
- **Hold to confirm:** the ring around the dot fills while held, then the capsule floods with the accent.

## Type

- New York (system serif): `stillDisplay` (large title), `stillTitle` (title 2), `stillNumber` (tabular digits for timers and totals).
- SF Pro for everything else, always Dynamic Type text styles.

## Space and shape

4-pt rhythm: 4 / 8 / 12 / 16 / 24 / 32 / 48. Card radius 22 (continuous), controls 16, chips 10. Touch targets ≥ 44 pt.

## Motion

- Springs: `snappy` 0.25 s (in-place changes), `smooth` 0.4 s (cards, screens), exits 0.18 s.
- Meaningful only: matched geometry from "Focus now" to the running session, rolling digits (`numericText`), a slow breathing ring while a session runs, the button ripple, staggered entry of onboarding rows (~120 ms apart).
- Haptics: start, success, selection, error, and a heavy impact when strict mode is confirmed.
- Reduce Motion: transitions become crossfades, and the breathing and offsets stop.
- Motion.dev / 21st.dev served as references only. Both are web libraries; all effects are native SwiftUI.

## Brand mark

A ring around a single still dot, in white on fog-blue graphite. It's drawn in code (`StillMark`, `ShieldMark`), and the app icon comes from `scripts/make_icon.swift`.
