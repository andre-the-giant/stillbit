import Foundation

/// A named set of apps, categories and websites. `selectionData` is a JSON-encoded
/// `FamilyActivitySelection`; Core never decodes it.
public struct BlockList: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var selectionData: Data
    public var appCount: Int
    public var categoryCount: Int
    public var webDomainCount: Int
    public var createdAt: Date

    public init(id: UUID = UUID(), name: String, selectionData: Data = Data(),
                appCount: Int = 0, categoryCount: Int = 0, webDomainCount: Int = 0, createdAt: Date = .now) {
        self.id = id; self.name = name; self.selectionData = selectionData
        self.appCount = appCount; self.categoryCount = categoryCount; self.webDomainCount = webDomainCount
        self.createdAt = createdAt
    }

    public var itemCount: Int { appCount + categoryCount + webDomainCount }
    public var isEmpty: Bool { itemCount == 0 }
}

/// A recurring block on selected weekdays between two times. `end < start` means overnight.
public struct Schedule: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var listIDs: [UUID]
    public var weekdays: Set<Weekday>
    public var start: TimeOfDay
    public var end: TimeOfDay
    public var isEnabled: Bool

    public init(id: UUID = UUID(), name: String, listIDs: [UUID], weekdays: Set<Weekday>,
                start: TimeOfDay, end: TimeOfDay, isEnabled: Bool = true) {
        self.id = id; self.name = name; self.listIDs = listIDs; self.weekdays = weekdays
        self.start = start; self.end = end; self.isEnabled = isEnabled
    }

    public var isOvernight: Bool { end < start }
}

/// A daily time budget for one list. Once used, the list is blocked until midnight.
public struct DailyLimit: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var listID: UUID
    public var budgetMinutes: Int
    public var isEnabled: Bool

    public init(id: UUID = UUID(), listID: UUID, budgetMinutes: Int, isEnabled: Bool = true) {
        self.id = id; self.listID = listID; self.budgetMinutes = budgetMinutes; self.isEnabled = isEnabled
    }
}

/// A "focus now" block. At most one runs at a time.
public struct FocusSession: Codable, Identifiable, Hashable, Sendable {
    public var id: UUID
    public var listIDs: [UUID]
    public var startedAt: Date
    public var endsAt: Date
    /// Snapshot of strict mode when the session started.
    public var isStrict: Bool

    public init(id: UUID = UUID(), listIDs: [UUID], startedAt: Date, endsAt: Date, isStrict: Bool) {
        self.id = id; self.listIDs = listIDs; self.startedAt = startedAt; self.endsAt = endsAt; self.isStrict = isStrict
    }

    public func isRunning(at date: Date) -> Bool { date < endsAt }
}

/// A short, non-strict unlock started from the blocking screen.
public struct BreakState: Codable, Hashable, Sendable {
    public var startedAt: Date
    public var endsAt: Date

    public init(startedAt: Date, endsAt: Date) { self.startedAt = startedAt; self.endsAt = endsAt }
    public func isActive(at date: Date) -> Bool { date < endsAt }
}

/// Records that a daily limit's budget was used up on a given day.
public struct LimitStatus: Codable, Hashable, Sendable {
    public var limitID: UUID
    public var day: DayKey
    public var reachedAt: Date

    public init(limitID: UUID, day: DayKey, reachedAt: Date) {
        self.limitID = limitID; self.day = day; self.reachedAt = reachedAt
    }
}

/// Approximate total screen time today, from 15-minute tracking thresholds.
public struct TrackedUsage: Codable, Hashable, Sendable {
    public var day: DayKey
    public var minutes: Int

    public init(day: DayKey, minutes: Int) { self.day = day; self.minutes = minutes }
}

public struct AppSettings: Codable, Hashable, Sendable {
    public var onboardingDone: Bool
    public var strictMode: Bool
    /// JSON-encoded `FamilyActivitySelection` of everything to track for the widget total.
    public var trackingSelectionData: Data?

    public init(onboardingDone: Bool = false, strictMode: Bool = false, trackingSelectionData: Data? = nil) {
        self.onboardingDone = onboardingDone; self.strictMode = strictMode; self.trackingSelectionData = trackingSelectionData
    }
}

/// What the widget shows. Written by the engine, read by the widget.
public struct WidgetSnapshot: Codable, Hashable, Sendable {
    public enum Kind: String, Codable, Sendable { case session, schedule, limit }

    public var activeKind: Kind?
    public var activeName: String?
    public var activeEndsAt: Date?
    public var isStrict: Bool
    public var approxMinutesToday: Int?
    public var day: DayKey?
    public var updatedAt: Date

    public init(activeKind: Kind? = nil, activeName: String? = nil, activeEndsAt: Date? = nil, isStrict: Bool = false,
                approxMinutesToday: Int? = nil, day: DayKey? = nil, updatedAt: Date = .now) {
        self.activeKind = activeKind; self.activeName = activeName; self.activeEndsAt = activeEndsAt
        self.isStrict = isStrict; self.approxMinutesToday = approxMinutesToday; self.day = day; self.updatedAt = updatedAt
    }
}

/// Everything the planner and policies need, loaded in one go.
public struct BlockingState: Hashable, Sendable {
    public var lists: [BlockList]
    public var schedules: [Schedule]
    public var limits: [DailyLimit]
    public var session: FocusSession?
    public var breakState: BreakState?
    public var settings: AppSettings
    public var limitStatuses: [LimitStatus]
    public var license: License

    public init(lists: [BlockList] = [], schedules: [Schedule] = [], limits: [DailyLimit] = [],
                session: FocusSession? = nil, breakState: BreakState? = nil,
                settings: AppSettings = AppSettings(), limitStatuses: [LimitStatus] = [],
                license: License = .unlocked) {
        self.lists = lists; self.schedules = schedules; self.limits = limits; self.session = session
        self.breakState = breakState; self.settings = settings; self.limitStatuses = limitStatuses
        self.license = license
    }

    /// Strict mode only applies with the full version.
    public func strictModeOn(at now: Date) -> Bool { settings.strictMode && license.isFull(at: now) }

    public func list(_ id: UUID) -> BlockList? { lists.first { $0.id == id } }
}
