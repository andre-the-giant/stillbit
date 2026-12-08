#if os(iOS)
import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings
import StillBitCore
import SwiftUI
import WidgetKit
import os

let log = Logger(subsystem: "com.yourwebsquad.stillbit", category: "ScreenTime")

/// One named `ManagedSettingsStore` per block source.
public final class ManagedSettingsShields: ShieldStoring {
    public init() {}

    public func apply(_ spec: ShieldSpec, for source: BlockSource) {
        let store = ManagedSettingsStore(named: .init(source.storeName))
        let t = SelectionCoding.union(spec.selections)
        store.shield.applications = t.applications.isEmpty ? nil : t.applications
        store.shield.applicationCategories = t.categories.isEmpty ? nil : .specific(t.categories)
        store.shield.webDomains = t.webDomains.isEmpty ? nil : t.webDomains
        store.shield.webDomainCategories = t.categories.isEmpty ? nil : .specific(t.categories)
    }

    public func clear(_ source: BlockSource) {
        ManagedSettingsStore(named: .init(source.storeName)).clearAllSettings()
    }
}

/// DeviceActivity monitoring through `DeviceActivityCenter`.
public final class DeviceActivityScheduler: ActivityScheduling {
    public init() {}

    public func startMonitoring(_ spec: ActivitySpec) throws {
        let schedule = DeviceActivitySchedule(intervalStart: spec.start, intervalEnd: spec.end, repeats: spec.repeats)
        var events: [DeviceActivityEvent.Name: DeviceActivityEvent] = [:]
        for e in spec.events {
            let s = SelectionCoding.decode(e.selectionData)
            let threshold = DateComponents(minute: e.thresholdMinutes)
            if #available(iOS 17.4, *) {
                events[.init(e.name)] = DeviceActivityEvent(applications: s.applicationTokens, categories: s.categoryTokens,
                                                            webDomains: s.webDomainTokens, threshold: threshold,
                                                            includesPastActivity: true)
            } else {
                events[.init(e.name)] = DeviceActivityEvent(applications: s.applicationTokens, categories: s.categoryTokens,
                                                            webDomains: s.webDomainTokens, threshold: threshold)
            }
        }
        do {
            try DeviceActivityCenter().startMonitoring(DeviceActivityName(spec.rawID), during: schedule, events: events)
            log.info("Monitoring \(spec.rawID, privacy: .public)")
        } catch {
            log.error("startMonitoring \(spec.rawID, privacy: .public) failed: \(String(describing: error), privacy: .public)")
            throw error
        }
    }

    public func stopMonitoring(_ ids: [ActivityID]) {
        DeviceActivityCenter().stopMonitoring(ids.map { DeviceActivityName($0.rawValue) })
    }

    public func monitoredActivities() -> [ActivityID] {
        DeviceActivityCenter().activities.compactMap { ActivityID(rawValue: $0.rawValue) }
    }
}

/// Screen Time authorization for the person using this iPhone (`.individual`).
@MainActor
public final class ScreenTimeAuthorization: AuthorizationProviding {
    public init() {}

    public var status: AuthStatus {
        switch AuthorizationCenter.shared.authorizationStatus {
        case .approved: .approved
        case .denied: .denied
        default: .notDetermined
        }
    }

    public func request() async throws {
        try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    }

    /// Status changes as iOS reports them (including the late update after launch).
    public func statusUpdates() -> AsyncStream<AuthStatus> {
        AsyncStream { continuation in
            let task = Task { @MainActor in
                for await status in AuthorizationCenter.shared.$authorizationStatus.values {
                    switch status {
                    case .approved: continuation.yield(.approved)
                    case .denied: continuation.yield(.denied)
                    default: continuation.yield(.notDetermined)
                    }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

public enum ScreenTime {
    /// `includesPastActivity` exists from iOS 17.4; earlier, thresholds count from monitoring start.
    public static var includesPastActivity: Bool {
        if #available(iOS 17.4, *) { true } else { false }
    }

    /// The engine wired to the real Screen Time APIs and the App Group store.
    public static func makeEngine(store: SharedStore = .appGroup()) -> BlockingEngine {
        BlockingEngine(store: store, shields: ManagedSettingsShields(), scheduler: DeviceActivityScheduler(),
                       includesPastActivity: includesPastActivity,
                       onChange: { WidgetCenter.shared.reloadAllTimelines() })
    }
}

public extension DeviceActivityReport.Context {
    static let today = Self("today")
    static let todaySummary = Self("todaySummary")
    static let week = Self("week")
}
#endif

#if os(iOS)
public enum ReportFilters {
    /// Today, midnight to midnight.
    public static func today(calendar: Calendar = .current, now: Date = .now) -> DeviceActivityFilter {
        let interval = calendar.dateInterval(of: .day, for: now) ?? DateInterval(start: now, duration: 1)
        return DeviceActivityFilter(segment: .daily(during: interval))
    }

    /// The last 7 days including today, one segment per day.
    public static func lastSevenDays(calendar: Calendar = .current, now: Date = .now) -> DeviceActivityFilter {
        let end = calendar.dateInterval(of: .day, for: now)?.end ?? now
        let start = calendar.date(byAdding: .day, value: -7, to: end) ?? now
        return DeviceActivityFilter(segment: .daily(during: DateInterval(start: start, end: end)))
    }
}
#endif
