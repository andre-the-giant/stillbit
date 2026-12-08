import Foundation

public enum BlockingError: Error, Equatable, Sendable {
    case durationTooShort
    case noLists
    case sessionAlreadyRunning
    case noSession
    case forbiddenByStrictMode
    case activityLimitReached
    case needsFullVersion
    case scheduling(String)
}

/// The single place where StillBit turns its data into shields and DeviceActivity monitoring.
/// Used by the app and by the monitor and shield-action extensions. Not tied to the main actor.
public final class BlockingEngine: Sendable {
    public static let minimumSessionMinutes = ScheduleRule.minimumMinutes
    public static let breakMinutes = 15
    /// DeviceActivity callbacks can be a little early or late; boundaries are judged this far ahead.
    static let callbackTolerance: TimeInterval = 60

    public let store: SharedStore
    let shields: any ShieldStoring
    let scheduler: any ActivityScheduling
    let now: @Sendable () -> Date
    public let calendar: Calendar
    let includesPastActivity: Bool
    let onChange: @Sendable () -> Void

    public init(store: SharedStore, shields: any ShieldStoring, scheduler: any ActivityScheduling,
                calendar: Calendar = .current, includesPastActivity: Bool,
                now: @escaping @Sendable () -> Date = { Date() },
                onChange: @escaping @Sendable () -> Void = {}) {
        self.store = store; self.shields = shields; self.scheduler = scheduler; self.calendar = calendar
        self.includesPastActivity = includesPastActivity; self.now = now; self.onChange = onChange
    }

    // MARK: Queries

    public func policy() -> StrictPolicy {
        StrictPolicy(state: store.loadState(), activeSources: store.appliedSources, now: now(), calendar: calendar)
    }

    // MARK: Strict mode

    /// Turning strict mode on applies at once, to the running session too.
    /// It can only be turned off when nothing is blocking.
    public func setStrictMode(_ on: Bool) throws(BlockingError) {
        var settings = store.settings
        guard settings.strictMode != on else { return }
        if on, !store.license.isFull(at: now()) { throw .needsFullVersion }
        if !on {
            reconcile()
            guard policy().canTurnOffStrictMode else { throw .forbiddenByStrictMode }
        }
        settings.strictMode = on
        store.settings = settings
        if on, var session = store.session, session.isRunning(at: now()) {
            session.isStrict = true
            store.session = session
        }
        reconcile()
    }

    // MARK: Focus session

    @discardableResult
    public func startSession(listIDs: [UUID], minutes: Int) throws(BlockingError) -> FocusSession {
        guard minutes >= Self.minimumSessionMinutes else { throw .durationTooShort }
        let state = store.loadState()
        guard BlockPlanner.hasSelection(listIDs, in: state) else { throw .noLists }
        let t = now()
        if let s = state.session, s.isRunning(at: t) { throw .sessionAlreadyRunning }
        let session = FocusSession(listIDs: listIDs, startedAt: t,
                                   endsAt: t.addingTimeInterval(Double(minutes * 60)),
                                   isStrict: state.strictModeOn(at: now()))
        try monitorSession(session)
        store.session = session
        reconcile(overrides: [.session: true])
        return session
    }

    public func extendSession(byMinutes minutes: Int) throws(BlockingError) {
        guard var session = store.session, session.isRunning(at: now()) else { throw .noSession }
        session.endsAt = session.endsAt.addingTimeInterval(Double(minutes * 60))
        try monitorSession(session)
        store.session = session
        reconcile()
    }

    public func endSession() throws(BlockingError) {
        guard let session = store.session else { throw .noSession }
        guard policy().canEndSession || !session.isRunning(at: now()) else { throw .forbiddenByStrictMode }
        scheduler.stopMonitoring([.session])
        store.session = nil
        reconcile(overrides: [.session: false])
    }

    private func monitorSession(_ s: FocusSession) throws(BlockingError) {
        let fields: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let spec = ActivitySpec(id: .session,
                                start: calendar.dateComponents(fields, from: s.startedAt),
                                end: calendar.dateComponents(fields, from: s.endsAt),
                                repeats: false)
        do { try scheduler.startMonitoring(spec) } catch { throw .scheduling(String(describing: error)) }
    }

    // MARK: Break (non-strict unlock from the blocking screen)

    public func startBreak() throws(BlockingError) {
        guard policy().canStartBreak else { throw .forbiddenByStrictMode }
        let t = now()
        let end = t.addingTimeInterval(Double(Self.breakMinutes * 60))
        let fields: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let spec = ActivitySpec(id: .breakTime, start: calendar.dateComponents(fields, from: t),
                                end: calendar.dateComponents(fields, from: end), repeats: false)
        do { try scheduler.startMonitoring(spec) } catch { throw .scheduling(String(describing: error)) }
        store.breakState = BreakState(startedAt: t, endsAt: end)
        reconcile()
    }

    // MARK: Recurring monitoring

    /// Makes DeviceActivity monitoring match the stored schedules, limits and tracking selection.
    /// Restarts an activity only when its spec changed, because a restart resets its thresholds.
    public func syncMonitoring() throws(BlockingError) {
        let state = store.loadState()
        var wanted: [ActivitySpec] = []
        // Without the full version, schedules, limits and the widget total aren't monitored.
        // Their data is kept, so buying (or restoring) brings them back as they were.
        let full = state.license.isFull(at: now())
        for s in state.schedules where full && s.isEnabled && ScheduleRule.validate(s).isEmpty {
            wanted.append(ScheduleRule.activitySpec(for: s))
        }
        for l in state.limits where full && l.isEnabled {
            guard let list = state.list(l.listID), !list.isEmpty else { continue }
            wanted.append(LimitRule.activitySpec(for: l, selectionData: list.selectionData))
        }
        if full, let tracking = state.settings.trackingSelectionData {
            wanted.append(TrackingRule.activitySpec(selectionData: tracking))
        }

        let wantedIDs = Set(wanted.map(\.rawID))
        let monitored = scheduler.monitoredActivities()
        let stale = monitored.filter { $0.isRecurring && !wantedIDs.contains($0.rawValue) }
        if !stale.isEmpty { scheduler.stopMonitoring(stale) }

        var specs = store.monitoredSpecs.filter { wantedIDs.contains($0.key) || !(ActivityID(rawValue: $0.key)?.isRecurring ?? true) }
        var counting = store.countingSince.filter { wantedIDs.contains($0.key) }
        let monitoredRaw = Set(monitored.map(\.rawValue))
        var firstError: BlockingError?
        for spec in wanted where specs[spec.rawID] != spec || !monitoredRaw.contains(spec.rawID) {
            do {
                try scheduler.startMonitoring(spec)
                specs[spec.rawID] = spec
                counting[spec.rawID] = now()
            } catch {
                firstError = firstError ?? .scheduling(String(describing: error))
            }
        }
        store.monitoredSpecs = specs
        store.countingSince = counting
        reconcile()
        if let firstError { throw firstError }
    }

    // MARK: Reconcile

    /// Recomputes which sources should shield right now and applies the difference.
    /// Safe to call any time; repairs state after a missed callback.
    public func reconcile(overrides: [BlockSource: Bool] = [:]) {
        let t = now()
        if let s = store.session, !s.isRunning(at: t) { store.session = nil }
        if let b = store.breakState, !b.isActive(at: t) { store.breakState = nil }
        let statuses = store.limitStatuses
        let pruned = LimitRule.pruned(statuses, at: t, calendar: calendar)
        if pruned.count != statuses.count { store.limitStatuses = pruned }

        let state = store.loadState()
        let desired = BlockPlanner.desiredSources(state: state, at: t, calendar: calendar, overrides: overrides)
        let applied = store.appliedSources
        for source in applied.subtracting(desired) { shields.clear(source) }
        for source in desired { shields.apply(BlockPlanner.shieldSpec(for: source, state: state), for: source) }
        store.appliedSources = desired
        store.widget = widgetSnapshot(state: state, active: desired, at: t)
        onChange()
    }

    // MARK: Monitor callbacks

    public func intervalDidStart(_ rawActivity: String) {
        guard let id = ActivityID(rawValue: rawActivity) else { return }
        let t = now()
        switch id {
        case .schedule(let sid):
            reconcile(overrides: [.schedule(sid): scheduleActive(sid, at: t.addingTimeInterval(Self.callbackTolerance))])
        case .limit:
            store.countingSince[rawActivity] = t
            reconcile()
        case .tracking:
            store.trackedUsage = TrackedUsage(day: DayKey(t.addingTimeInterval(Self.callbackTolerance), calendar: calendar), minutes: 0)
            reconcile()
        case .session, .breakTime:
            reconcile()
        }
    }

    public func intervalDidEnd(_ rawActivity: String) {
        guard let id = ActivityID(rawValue: rawActivity) else { return }
        let soon = now().addingTimeInterval(Self.callbackTolerance)
        switch id {
        case .session:
            // Ignore the end of an interval that was replaced by an extension.
            if let s = store.session, s.endsAt <= soon {
                store.session = nil
                reconcile(overrides: [.session: false])
            } else {
                reconcile()
            }
        case .breakTime:
            if let b = store.breakState, b.endsAt <= soon { store.breakState = nil }
            reconcile()
        case .schedule(let sid):
            reconcile(overrides: [.schedule(sid): scheduleActive(sid, at: soon)])
        case .limit(let lid):
            reconcile(overrides: [.limit(lid): false])
        case .tracking:
            break
        }
    }

    public func eventDidReachThreshold(_ event: String, activity rawActivity: String) {
        guard let id = ActivityID(rawValue: rawActivity) else { return }
        let t = now()
        switch id {
        case .limit(let lid):
            guard let limit = store.limits.first(where: { $0.id == lid }), limit.isEnabled,
                  LimitRule.shouldAcceptThreshold(budgetMinutes: limit.budgetMinutes,
                                                  countingSince: store.countingSince[rawActivity],
                                                  now: t, includesPastActivity: includesPastActivity)
            else { return }
            let day = DayKey(t, calendar: calendar)
            var statuses = store.limitStatuses.filter { !($0.limitID == lid && $0.day == day) }
            statuses.append(LimitStatus(limitID: lid, day: day, reachedAt: t))
            store.limitStatuses = statuses
            reconcile(overrides: [.limit(lid): true])
        case .tracking:
            guard let minutes = EventID.trackingMinutes(from: event) else { return }
            let day = DayKey(t, calendar: calendar)
            let previous = store.trackedUsage.flatMap { $0.day == day ? $0.minutes : nil } ?? 0
            store.trackedUsage = TrackedUsage(day: day, minutes: max(previous, minutes))
            reconcile()
        case .session, .breakTime, .schedule:
            break
        }
    }

    private func scheduleActive(_ id: UUID, at date: Date) -> Bool {
        guard let s = store.schedules.first(where: { $0.id == id }) else { return false }
        return ScheduleRule.isActive(s, at: date, calendar: calendar)
    }

    // MARK: Widget

    func widgetSnapshot(state: BlockingState, active: Set<BlockSource>, at t: Date) -> WidgetSnapshot {
        let day = DayKey(t, calendar: calendar)
        let minutes = store.trackedUsage.flatMap { $0.day == day ? $0.minutes : nil }
        var snap = WidgetSnapshot(approxMinutesToday: state.settings.trackingSelectionData == nil || !state.license.isFull(at: t) ? nil : (minutes ?? 0),
                                  day: day, updatedAt: t)
        snap.isStrict = active.contains { BlockPlanner.isStrict($0, state: state, at: t) }

        if active.contains(.session), let s = state.session {
            snap.activeKind = .session
            snap.activeName = s.listIDs.compactMap { state.list($0)?.name }.joined(separator: ", ")
            snap.activeEndsAt = s.endsAt
            return snap
        }
        let schedules = state.schedules.compactMap { s -> (Schedule, Date)? in
            guard active.contains(.schedule(s.id)),
                  let w = ScheduleRule.currentWindow(s, at: t, calendar: calendar)
                    ?? ScheduleRule.currentWindow(s, at: t.addingTimeInterval(Self.callbackTolerance), calendar: calendar)
            else { return nil }
            return (s, w.end)
        }
        if let (s, end) = schedules.min(by: { $0.1 < $1.1 }) {
            snap.activeKind = .schedule
            snap.activeName = s.name
            snap.activeEndsAt = end
            return snap
        }
        if let l = state.limits.first(where: { active.contains(.limit($0.id)) }) {
            snap.activeKind = .limit
            snap.activeName = state.list(l.listID)?.name
            snap.activeEndsAt = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: t))
        }
        return snap
    }
}
