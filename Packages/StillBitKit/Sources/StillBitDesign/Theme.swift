import SwiftUI

/// StillBit design tokens: "Mist". Cool graphite neutrals and a monochrome accent
/// (white on dark, deep slate on light), so the nature photos bring the color.
/// Views use these semantic names only, never raw colors.
public enum Theme {
    // MARK: Colors

    public static let background = Color(light: 0xF5F6F8, dark: 0x0B0D10)
    public static let surface = Color(light: 0xFFFFFF, dark: 0x15181C)
    public static let surfaceRaised = Color(light: 0xEEF0F3, dark: 0x1F2329)
    public static let ink = Color(light: 0x0F172A, dark: 0xF8FAFC)
    public static let inkSecondary = Color(light: 0x475569, dark: 0xCBD5E1)
    public static let inkTertiary = Color(light: 0x64748B, dark: 0x94A3B8)
    public static let hairline = Color(light: 0xE2E8F0, dark: 0x2A2F36)
    /// Primary actions, selection, progress.
    public static let accent = Color(light: 0x0F172A, dark: 0xF8FAFC)
    public static let accentSoft = Color(light: 0xE2E8F0, dark: 0x252A31)
    public static let onAccent = Color(light: 0xFFFFFF, dark: 0x0B0D10)
    /// Switch "on" track: a muted lake blue that keeps the white knob visible in both modes.
    public static let toggleOn = Color(light: 0x4F6D8A, dark: 0x6B8BA8)
    public static let danger = Color(light: 0xB91C1C, dark: 0xF87171)
    public static let calm = Color(light: 0x15803D, dark: 0x4ADE80)

    // MARK: Spacing (4-pt rhythm)

    public enum Space {
        public static let xxs: CGFloat = 4
        public static let xs: CGFloat = 8
        public static let s: CGFloat = 12
        public static let m: CGFloat = 16
        public static let l: CGFloat = 24
        public static let xl: CGFloat = 32
        public static let xxl: CGFloat = 48
    }

    public enum Radius {
        public static let card: CGFloat = 24
        public static let control: CGFloat = 16
        public static let chip: CGFloat = 12
    }

    // MARK: Motion

    public enum Motion {
        /// State changes in place.
        public static let snappy = Animation.snappy(duration: 0.25)
        /// Larger transitions (screens, cards).
        public static let smooth = Animation.smooth(duration: 0.4)
        /// Exits are faster than entries.
        public static let exit = Animation.easeIn(duration: 0.18)
        public static let staggerStep = 0.06

        /// The animation to use, or nil when Reduce Motion is on.
        public static func animation(_ a: Animation, reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : a
        }
    }
}

// MARK: Typography

public extension Font {
    /// New York, for screen titles and hero lines.
    static let stillDisplay = Font.system(.largeTitle, design: .serif, weight: .semibold)
    static let stillTitle = Font.system(.title2, design: .serif, weight: .semibold)
    /// Large numbers (timers, totals): New York with tabular digits.
    static func stillNumber(_ style: Font.TextStyle = .largeTitle) -> Font {
        .system(style, design: .serif, weight: .medium).monospacedDigit()
    }
}

// MARK: Color helpers

public extension Color {
    init(light: UInt32, dark: UInt32) {
        #if canImport(UIKit)
        self.init(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
        #else
        self.init(red: Double((light >> 16) & 0xFF) / 255, green: Double((light >> 8) & 0xFF) / 255, blue: Double(light & 0xFF) / 255)
        #endif
    }
}

#if canImport(UIKit)
import UIKit

public extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }

    /// Resolved colors for places that can't use SwiftUI (the shield configuration).
    enum Still {
        public static let background = UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0x0B0D10) : UIColor(hex: 0xF5F6F8) }
        public static let ink = UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0xF8FAFC) : UIColor(hex: 0x0F172A) }
        public static let inkSecondary = UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0xCBD5E1) : UIColor(hex: 0x475569) }
        public static let accent = UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0xF8FAFC) : UIColor(hex: 0x0F172A) }
        public static let onAccent = UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0x0B0D10) : UIColor(hex: 0xFFFFFF) }
    }
}
#endif
