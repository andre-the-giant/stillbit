import Foundation
import Observation
import StillBitCore

/// App-wide state: authorization, stored data and what is blocking right now.
@MainActor
@Observable
final class AppModel {
    let engine: BlockingEngine
    let auth: any AuthorizationProviding

    private(set) var authStatus: AuthStatus
    /// False during the first moments after launch, while iOS may still report a stale status.
    private(set) var statusSettled = false
    private var wasApproved: Bool
    private(set) var state: BlockingState
    private(set) var activeSources: Set<BlockSource>
    /// Set by actions that fail, shown as an alert.
    var lastError: BlockingError?
    /// Set when the user reaches for a full-version feature; shows the unlock screen.
    var unlockReason: UnlockReason?

    init(engine: BlockingEngine, auth: any AuthorizationProviding) {
        self.engine = engine
        self.auth = auth
        authStatus = auth.status
        wasApproved = auth.status == .approved
        state = engine.store.loadState()
        activeSources = engine.store.appliedSources
    }

    var store: SharedStore { engine.store }
    var now: Date { Date() }

    var route: AppRoute {
        AppRoute.resolve(onboardingDone: state.settings.onboardingDone, status: authStatus, statusSettled: statusSettled)
    }

    var policy: StrictPolicy {
        StrictPolicy(state: state, activeSources: activeSources, now: now, calendar: engine.calendar)
    }

    /// Re-reads everything. Called on launch, on foreground and after each change.
    func refresh() {
        authStatus = auth.status
        state = store.loadState()
        activeSources = store.appliedSources
    }

    /// Permission health check, run on every launch and every return to the foreground.
    /// Repairs shields and monitoring (missed callbacks, edits from extensions), then refreshes.
    func becameActive() {
        refresh()
        if authStatus != .approved && !statusSettled {
            // Give iOS a moment to report the real status before showing the "access lost" screen.
            Task {
                try? await Task.sleep(for: .seconds(1.2))
                statusSettled = true
                refresh()
                handleStatusChange()
            }
        } else {
            statusSettled = true
        }
        handleStatusChange()
        guard authStatus == .approved, state.settings.onboardingDone else { return }
        // Re-registers any activity iOS dropped (cheap: unchanged ones aren't restarted), then reconciles.
        // Silent here; errors surface when the user edits something.
        try? engine.syncMonitoring()
        refresh()
        showTrialEndedOnce()
    }

    /// Called with live status updates from iOS.
    func authorizationChanged(_ status: AuthStatus) {
        authStatus = status
        handleStatusChange()
    }

    /// When access comes back after being lost, re-register all monitoring (iOS may have dropped it).
    private func handleStatusChange() {
        let approved = authStatus == .approved
        defer { wasApproved = approved }
        guard approved, !wasApproved, state.settings.onboardingDone else { return }
        perform { try engine.syncMonitoring() }
    }

    // MARK: Authorization

    /// Returns true when access is granted.
    @discardableResult
    func requestAuthorization() async -> Bool {
        do { try await auth.request() } catch { /* refusal is reported by the status */ }
        refresh()
        return authStatus == .approved
    }

    // MARK: Onboarding

    func completeOnboarding(trackingSelection: Data?) {
        var settings = store.settings
        settings.onboardingDone = true
        settings.trackingSelectionData = trackingSelection
        store.settings = settings
        perform { try engine.syncMonitoring() }
    }

    func setTrackingSelection(_ data: Data?) {
        if data != nil, !requireFull(.widget) { return }
        store.settings.trackingSelectionData = data
        perform { try engine.syncMonitoring() }
    }

    // MARK: Block lists

    var sortedLists: [BlockList] { state.lists.sorted { $0.createdAt < $1.createdAt } }

    /// Inserts or updates a list, then re-applies shields and monitoring that use it.
    func saveList(_ list: BlockList) {
        var lists = store.lists
        let isNew = !lists.contains { $0.id == list.id }
        if isNew, !FreeTier.canAddList(existing: lists.count, license: store.license, at: now) {
            lastError = .needsFullVersion; return
        }
        if let i = lists.firstIndex(where: { $0.id == list.id }) { lists[i] = list } else { lists.append(list) }
        store.lists = lists
        perform { try engine.syncMonitoring() }
    }

    /// Deletes a list and removes it from schedules, limits and the running session.
    func deleteList(_ id: UUID) {
        guard policy.canWeakenList(id) else { lastError = .forbiddenByStrictMode; return }
        store.lists.removeAll { $0.id == id }
        store.schedules = store.schedules.map { s in
            var s = s; s.listIDs.removeAll { $0 == id }; return s
        }
        store.limits.removeAll { $0.listID == id }
        if var session = store.session {
            session.listIDs.removeAll { $0 == id }
            store.session = session
        }
        perform { try engine.syncMonitoring() }
    }

    // MARK: Focus session

    var runningSession: FocusSession? { state.session.flatMap { $0.isRunning(at: now) ? $0 : nil } }

    func startSession(listIDs: [UUID], minutes: Int) {
        perform { try engine.startSession(listIDs: listIDs, minutes: minutes) }
    }

    func extendSession(minutes: Int) {
        perform { try engine.extendSession(byMinutes: minutes) }
    }

    func endSession() {
        perform { try engine.endSession() }
    }

    // MARK: Schedules

    var sortedSchedules: [Schedule] { state.schedules.sorted { ($0.start, $0.name) < ($1.start, $1.name) } }

    /// Inserts or updates a schedule. Returns false if it was refused.
    @discardableResult
    func saveSchedule(_ schedule: Schedule) -> Bool {
        let existing = store.schedules.first { $0.id == schedule.id }
        if let existing, existing != schedule, !policy.canWeakenSchedule(schedule.id) {
            lastError = .forbiddenByStrictMode; return false
        }
        let enablingNew = schedule.isEnabled && !(existing?.isEnabled ?? false)
        if !isFull { lastError = .needsFullVersion; return false }
        if enablingNew, !ActivityBudget.canEnableAnother(schedules: store.schedules, limits: store.limits) {
            lastError = .activityLimitReached; return false
        }
        var all = store.schedules
        if let i = all.firstIndex(where: { $0.id == schedule.id }) { all[i] = schedule } else { all.append(schedule) }
        store.schedules = all
        perform { try engine.syncMonitoring() }
        return true
    }

    func setSchedule(_ id: UUID, enabled: Bool) {
        guard var s = store.schedules.first(where: { $0.id == id }) else { return }
        s.isEnabled = enabled
        saveSchedule(s)
    }

    func deleteSchedule(_ id: UUID) {
        guard policy.canWeakenSchedule(id) else { lastError = .forbiddenByStrictMode; return }
        store.schedules.removeAll { $0.id == id }
        perform { try engine.syncMonitoring() }
    }

    // MARK: Daily limits

    var sortedLimits: [DailyLimit] {
        state.limits.sorted { (state.list($0.listID)?.name ?? "") < (state.list($1.listID)?.name ?? "") }
    }

    func reachedToday(_ limit: DailyLimit) -> LimitStatus? {
        let today = DayKey(now, calendar: engine.calendar)
        return state.limitStatuses.first { $0.limitID == limit.id && $0.day == today }
    }

    /// Inserts or updates a limit. Returns false if it was refused.
    @discardableResult
    func saveLimit(_ limit: DailyLimit) -> Bool {
        guard LimitRule.isValidBudget(limit.budgetMinutes) else { return false }
        let existing = store.limits.first { $0.id == limit.id }
        if let existing {
            let weakens = limit.budgetMinutes > existing.budgetMinutes || (existing.isEnabled && !limit.isEnabled)
                || limit.listID != existing.listID
            if weakens && !policy.canWeakenLimit(limit.id) { lastError = .forbiddenByStrictMode; return false }
        }
        let enablingNew = limit.isEnabled && !(existing?.isEnabled ?? false)
        if !isFull { lastError = .needsFullVersion; return false }
        if enablingNew, !ActivityBudget.canEnableAnother(schedules: store.schedules, limits: store.limits) {
            lastError = .activityLimitReached; return false
        }
        var all = store.limits
        if let i = all.firstIndex(where: { $0.id == limit.id }) { all[i] = limit } else { all.append(limit) }
        store.limits = all
        perform { try engine.syncMonitoring() }
        return true
    }

    func setLimit(_ id: UUID, enabled: Bool) {
        guard var l = store.limits.first(where: { $0.id == id }) else { return }
        l.isEnabled = enabled
        saveLimit(l)
    }

    func deleteLimit(_ id: UUID) {
        guard policy.canWeakenLimit(id) else { lastError = .forbiddenByStrictMode; return }
        store.limits.removeAll { $0.id == id }
        perform { try engine.syncMonitoring() }
    }

    // MARK: Strict mode

    func setStrictMode(_ on: Bool) {
        if on, !requireFull(.strictMode) { return }
        perform { try engine.setStrictMode(on) }
    }

    // MARK: Full version

    var license: License { state.license }
    var isFull: Bool { state.license.isFull(at: now) }
    var canAddList: Bool { FreeTier.canAddList(existing: state.lists.count, license: state.license, at: now) }

    /// True if the full version is available; otherwise shows the unlock screen.
    func requireFull(_ reason: UnlockReason) -> Bool {
        if isFull { return true }
        unlockReason = reason
        return false
    }

    /// Called by `Purchases` with what StoreKit says the user owns.
    func licenseChanged(_ license: License) {
        guard store.license != license else { return }
        store.license = license
        if authStatus == .approved, state.settings.onboardingDone {
            try? engine.syncMonitoring()
        } else {
            engine.reconcile()
        }
        refresh()
    }

    private static let trialEndedShownKey = "trialEndedShown"

    /// Shows the unlock screen once, the first time the app opens after the trial ended.
    private func showTrialEndedOnce() {
        guard case .trialEnded = license.access(at: now),
              !UserDefaults.standard.bool(forKey: Self.trialEndedShownKey) else { return }
        UserDefaults.standard.set(true, forKey: Self.trialEndedShownKey)
        unlockReason = .trialEnded
    }

    // MARK: Helpers

    /// Runs an engine action, records its error, and refreshes the state.
    func perform(_ action: () throws -> Void) {
        do { try action() } catch let error as BlockingError { lastError = error } catch {
            lastError = .scheduling(String(describing: error))
        }
        refresh()
    }
}
