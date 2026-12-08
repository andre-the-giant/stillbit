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
