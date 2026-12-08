import Foundation

/// What to shield: the union of one or more encoded `FamilyActivitySelection`s.
public struct ShieldSpec: Equatable, Sendable {
    public var selections: [Data]
    public init(selections: [Data]) { self.selections = selections }
}

/// A threshold event inside a monitored activity.
public struct EventSpec: Codable, Equatable, Sendable {
    public var name: String
    public var selectionData: Data
    public var thresholdMinutes: Int

    public init(name: String, selectionData: Data, thresholdMinutes: Int) {
        self.name = name; self.selectionData = selectionData; self.thresholdMinutes = thresholdMinutes
    }
}

/// A DeviceActivity schedule to monitor.
public struct ActivitySpec: Codable, Equatable, Sendable {
    public var rawID: String
    public var start: DateComponents
    public var end: DateComponents
    public var repeats: Bool
    public var events: [EventSpec]

    public init(id: ActivityID, start: DateComponents, end: DateComponents, repeats: Bool, events: [EventSpec] = []) {
        self.rawID = id.rawValue; self.start = start; self.end = end; self.repeats = repeats; self.events = events
    }

    public var id: ActivityID? { ActivityID(rawValue: rawID) }
}

/// Applies shields. Real implementation: named `ManagedSettingsStore`s.
public protocol ShieldStoring: Sendable {
    func apply(_ spec: ShieldSpec, for source: BlockSource)
    func clear(_ source: BlockSource)
}

/// Schedules DeviceActivity monitoring. Real implementation: `DeviceActivityCenter`.
public protocol ActivityScheduling: Sendable {
    func startMonitoring(_ spec: ActivitySpec) throws
    func stopMonitoring(_ ids: [ActivityID])
    func monitoredActivities() -> [ActivityID]
}

public enum AuthStatus: Sendable, Equatable {
    case notDetermined, denied, approved
}

/// Screen Time authorization. Real implementation: `AuthorizationCenter.shared`.
@MainActor
public protocol AuthorizationProviding: AnyObject {
    var status: AuthStatus { get }
    func request() async throws
}
