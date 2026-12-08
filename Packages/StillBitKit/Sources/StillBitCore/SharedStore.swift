import Foundation

/// Typed JSON storage in the App Group's UserDefaults, shared by the app and its extensions.
/// One key per collection, so the app and the monitor rarely overwrite each other's writes.
public final class SharedStore: @unchecked Sendable { // UserDefaults is thread-safe.
    public static let schemaVersion = 1

    enum Key: String, CaseIterable {
        case lists, schedules, limits, session, breakState, settings, limitStatuses
        case appliedSources, monitoredSpecs, countingSince, trackedUsage, widget, schema, license
        var name: String { "v1.\(rawValue)" }
    }

    private let defaults: UserDefaults
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(defaults: UserDefaults) {
        self.defaults = defaults
        if defaults.integer(forKey: Key.schema.name) == 0 {
            defaults.set(Self.schemaVersion, forKey: Key.schema.name)
        }
    }

    /// The App Group store. Falls back to `.standard` only if the group is missing (misconfigured build).
    public static func appGroup() -> SharedStore {
        SharedStore(defaults: UserDefaults(suiteName: AppGroup.identifier) ?? .standard)
    }

    // MARK: Typed access

    public var lists: [BlockList] { get { read(.lists) ?? [] } set { write(newValue, .lists) } }
    public var schedules: [Schedule] { get { read(.schedules) ?? [] } set { write(newValue, .schedules) } }
    public var limits: [DailyLimit] { get { read(.limits) ?? [] } set { write(newValue, .limits) } }
    public var session: FocusSession? { get { read(.session) } set { write(newValue, .session) } }
    public var breakState: BreakState? { get { read(.breakState) } set { write(newValue, .breakState) } }
    public var settings: AppSettings { get { read(.settings) ?? AppSettings() } set { write(newValue, .settings) } }
    public var limitStatuses: [LimitStatus] { get { read(.limitStatuses) ?? [] } set { write(newValue, .limitStatuses) } }
    public var appliedSources: Set<BlockSource> { get { read(.appliedSources) ?? [] } set { write(newValue, .appliedSources) } }
    /// Last spec started per activity raw ID, to avoid needless restarts (they reset thresholds).
    public var monitoredSpecs: [String: ActivitySpec] { get { read(.monitoredSpecs) ?? [:] } set { write(newValue, .monitoredSpecs) } }
    /// When usage counting started for each limit activity (raw ID), for the early-threshold guard.
    public var countingSince: [String: Date] { get { read(.countingSince) ?? [:] } set { write(newValue, .countingSince) } }
    public var trackedUsage: TrackedUsage? { get { read(.trackedUsage) } set { write(newValue, .trackedUsage) } }
    public var widget: WidgetSnapshot? { get { read(.widget) } set { write(newValue, .widget) } }
    /// Cached from StoreKit by the app. Free until the app has checked.
    public var license: License { get { read(.license) ?? License() } set { write(newValue, .license) } }

    public func loadState() -> BlockingState {
        BlockingState(lists: lists, schedules: schedules, limits: limits, session: session,
                      breakState: breakState, settings: settings, limitStatuses: limitStatuses, license: license)
    }

    /// Erases everything (used by tests and a future "reset" action).
    public func removeAll() {
        for key in Key.allCases { defaults.removeObject(forKey: key.name) }
    }

    // MARK: Encoding

    private func read<T: Decodable>(_ key: Key) -> T? {
        guard let data = defaults.data(forKey: key.name) else { return nil }
        return try? decoder.decode(T.self, from: data)
    }

    private func write<T: Encodable>(_ value: T?, _ key: Key) {
        guard let value, let data = try? encoder.encode(value) else {
            defaults.removeObject(forKey: key.name)
            return
        }
        defaults.set(data, forKey: key.name)
    }
}
