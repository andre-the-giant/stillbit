import Foundation
import StillBitCore

extension BlockList {
    /// "3 apps · 2 categories · 1 website", localized with plurals.
    var summary: String {
        var parts: [String] = []
        if appCount > 0 { parts.append(String(localized: "\(appCount) apps")) }
        if categoryCount > 0 { parts.append(String(localized: "\(categoryCount) categories")) }
        if webDomainCount > 0 { parts.append(String(localized: "\(webDomainCount) websites")) }
        return parts.isEmpty ? String(localized: "Empty list") : parts.joined(separator: " · ")
    }
}

extension BlockingError {
    var message: String {
        switch self {
        case .durationTooShort: String(localized: "A block must last at least 15 minutes.")
        case .noLists: String(localized: "Choose at least one list with apps in it.")
        case .sessionAlreadyRunning: String(localized: "A focus session is already running.")
        case .noSession: String(localized: "No focus session is running.")
        case .forbiddenByStrictMode: String(localized: "Strict mode is on. This block can't be weakened until it ends.")
        case .needsFullVersion: String(localized: "This needs the full version of StillBit.")
        case .activityLimitReached: String(localized: "You've reached the maximum number of active schedules and limits.")
        case .scheduling: String(localized: "iOS refused to schedule this block. Check that Screen Time access is on, then try again.")
        }
    }
}

enum DurationText {
    /// "45 min", "1 hr 30 min" (localized).
    static func minutes(_ m: Int) -> String {
        Duration.seconds(m * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}

enum TimeText {
    static func time(_ t: TimeOfDay, calendar: Calendar = .current) -> String {
        let date = calendar.date(bySettingHour: t.hour, minute: t.minute, second: 0, of: .now) ?? .now
        return date.formatted(.dateTime.hour().minute())
    }

    /// "09:00 – 17:00"
    static func range(_ start: TimeOfDay, _ end: TimeOfDay) -> String {
        "\(time(start)) – \(time(end))"
    }

    static func date(_ t: TimeOfDay, calendar: Calendar = .current) -> Date {
        calendar.date(bySettingHour: t.hour, minute: t.minute, second: 0, of: .now) ?? .now
    }
}

enum WeekdayText {
    static func short(_ d: Weekday, calendar: Calendar = .current) -> String {
        calendar.shortStandaloneWeekdaySymbols[d.rawValue - 1]
    }
    static func veryShort(_ d: Weekday, calendar: Calendar = .current) -> String {
        calendar.veryShortStandaloneWeekdaySymbols[d.rawValue - 1]
    }
    static func full(_ d: Weekday, calendar: Calendar = .current) -> String {
        calendar.standaloneWeekdaySymbols[d.rawValue - 1]
    }

    /// "Every day", "Weekdays", "Weekends" or "Mon, Wed, Fri".
    static func summary(_ days: Set<Weekday>, calendar: Calendar = .current) -> String {
        if days == Weekday.everyDay { return String(localized: "Every day") }
        if days == Weekday.weekdays { return String(localized: "Weekdays") }
        if days == Weekday.weekend { return String(localized: "Weekends") }
        return Weekday.ordered(for: calendar).filter(days.contains).map { short($0, calendar: calendar) }.joined(separator: ", ")
    }
}
