import DeviceActivity
import Foundation
import ManagedSettings
import SwiftUI

/// `ApplicationToken` is an immutable value type that the SDK doesn't mark Sendable yet.
struct AppUsage: Identifiable, Hashable, @unchecked Sendable {
    let id: String
    let name: String
    let token: ApplicationToken?
    let duration: TimeInterval
}

struct DayUsage: Identifiable, Hashable, Sendable {
    let day: Date
    let duration: TimeInterval
    var id: Date { day }
}

struct UsageSummary: Sendable {
    var total: TimeInterval = 0
    var apps: [AppUsage] = []
    var days: [DayUsage] = []
    var pickups: Int = 0

    var dailyAverage: TimeInterval {
        let counted = days.filter { $0.duration > 0 }.count
        return counted == 0 ? 0 : total / Double(counted)
    }
}

nonisolated enum UsageAggregator {
    static func summarize(_ results: DeviceActivityResults<DeviceActivityData>) async -> UsageSummary {
        let calendar = Calendar.current
        var summary = UsageSummary()
        var apps: [String: (name: String, token: ApplicationToken?, duration: TimeInterval)] = [:]
        var days: [Date: TimeInterval] = [:]
        var earliest: Date?
        var latest: Date?

        for await data in results {
            for await segment in data.activitySegments {
                summary.total += segment.totalActivityDuration
                let day = calendar.startOfDay(for: segment.dateInterval.start)
                days[day, default: 0] += segment.totalActivityDuration
                earliest = min(earliest ?? day, day)
                latest = max(latest ?? day, day)
                for await category in segment.categories {
                    for await app in category.applications {
                        let key = app.application.bundleIdentifier ?? app.application.localizedDisplayName ?? "?"
                        let name = app.application.localizedDisplayName ?? app.application.bundleIdentifier ?? ""
                        var entry = apps[key] ?? (name, app.application.token, 0)
                        entry.duration += app.totalActivityDuration
                        apps[key] = entry
                        summary.pickups += app.numberOfPickups
                    }
                }
            }
        }

        summary.apps = apps.map { AppUsage(id: $0.key, name: $0.value.name, token: $0.value.token, duration: $0.value.duration) }
            .filter { $0.duration >= 60 }
            .sorted { $0.duration > $1.duration }

        // Fill the last 7 days, including empty ones, ending today.
        let today = calendar.startOfDay(for: .now)
        summary.days = (0..<7).reversed().compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: today).map { DayUsage(day: $0, duration: days[$0] ?? 0) }
        }
        return summary
    }
}

enum UsageText {
    /// "2 hr 14 min", "45 min", "0 min".
    static func duration(_ t: TimeInterval) -> String {
        Duration.seconds(Int(t)).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated, zeroValueUnits: .hide))
            .ifEmpty(Duration.seconds(0).formatted(.units(allowed: [.minutes], width: .abbreviated)))
    }
}

private extension String {
    func ifEmpty(_ fallback: String) -> String { isEmpty ? fallback : self }
}
