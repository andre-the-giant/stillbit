import Foundation

/// Name of a DeviceActivity being monitored.
public enum ActivityID: Hashable, Sendable {
    case session
    case breakTime
    case tracking
    case schedule(UUID)
    case limit(UUID)

    public var rawValue: String {
        switch self {
        case .session: "session"
        case .breakTime: "break"
        case .tracking: "tracking"
        case .schedule(let id): "schedule.\(id.uuidString)"
        case .limit(let id): "limit.\(id.uuidString)"
        }
    }

    public init?(rawValue: String) {
        switch rawValue {
        case "session": self = .session
        case "break": self = .breakTime
        case "tracking": self = .tracking
        default:
            let parts = rawValue.split(separator: ".", maxSplits: 1).map(String.init)
            guard parts.count == 2, let id = UUID(uuidString: parts[1]) else { return nil }
            switch parts[0] {
            case "schedule": self = .schedule(id)
            case "limit": self = .limit(id)
            default: return nil
            }
        }
    }

    /// Recurring activities are owned by `syncMonitoring()`; one-shot ones by session and break code.
    public var isRecurring: Bool {
        switch self {
        case .tracking, .schedule, .limit: true
        case .session, .breakTime: false
        }
    }
}

/// Something that shields apps. Each source has its own named `ManagedSettingsStore`,
/// so overlapping blocks add up and ending one never lifts another.
public enum BlockSource: Hashable, Codable, Sendable {
    case session
    case schedule(UUID)
    case limit(UUID)

    public var storeName: String { activityID.rawValue }

    public var activityID: ActivityID {
        switch self {
        case .session: .session
        case .schedule(let id): .schedule(id)
        case .limit(let id): .limit(id)
        }
    }

    public init?(activityID: ActivityID) {
        switch activityID {
        case .session: self = .session
        case .schedule(let id): self = .schedule(id)
        case .limit(let id): self = .limit(id)
        case .breakTime, .tracking: return nil
        }
    }
}

/// Names of DeviceActivity threshold events.
public enum EventID {
    public static let limitBudget = "budget"
    public static func tracking(minutes: Int) -> String { "tracking.\(minutes)" }
    public static func trackingMinutes(from name: String) -> Int? {
        guard name.hasPrefix("tracking.") else { return nil }
        return Int(name.dropFirst("tracking.".count))
    }
}
