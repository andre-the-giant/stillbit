import Foundation

/// The strict-mode rules, used by the app UI, the engine and the shield extensions alike.
/// When strict mode is on, nothing that is blocking right now can be weakened. Making a block
/// stronger (extending, adding apps, lowering a budget) is always allowed.
public struct StrictPolicy: Sendable {
    public let state: BlockingState
    public let activeSources: Set<BlockSource>
    public let now: Date
    public let calendar: Calendar

    public init(state: BlockingState, activeSources: Set<BlockSource>, now: Date, calendar: Calendar) {
        self.state = state; self.activeSources = activeSources; self.now = now; self.calendar = calendar
    }

    private var strictOn: Bool { state.strictModeOn(at: now) }
    private var runningSession: FocusSession? { state.session.flatMap { $0.isRunning(at: now) ? $0 : nil } }

    /// Whether any source that is blocking right now is protected by strict mode.
    public var isStrictBlockActive: Bool {
        if runningSession?.isStrict == true { return true }
        return strictOn && !activeSources.isEmpty
    }

    public var isAnyBlockActive: Bool { !activeSources.isEmpty || runningSession != nil }

    // Sessions
    public var canEndSession: Bool { runningSession.map { !$0.isStrict } ?? true }
    public func canChangeSession(endsAt newEnd: Date) -> Bool {
        guard let s = runningSession else { return true }
        return newEnd >= s.endsAt || !s.isStrict
    }
    public var canExtendSession: Bool { true }

    // Blocking screen
    public var showsUnlockButton: Bool { !isStrictBlockActive }
    public var canStartBreak: Bool {
        !isStrictBlockActive && !(state.breakState?.isActive(at: now) ?? false)
    }

    // Schedules
    public func canWeakenSchedule(_ id: UUID) -> Bool {
        !(strictOn && activeSources.contains(.schedule(id)))
    }

    // Limits
    public func canWeakenLimit(_ id: UUID) -> Bool {
        !(strictOn && activeSources.contains(.limit(id)))
    }
    public func canChangeBudget(of limit: DailyLimit, to minutes: Int) -> Bool {
        minutes <= limit.budgetMinutes || canWeakenLimit(limit.id)
    }

    // Lists: removing items or deleting is weakening if the list feeds an active source.
    public func isListInActiveBlock(_ listID: UUID) -> Bool {
        activeSources.contains { source in
            switch source {
            case .session: runningSession?.listIDs.contains(listID) ?? false
            case .schedule(let id): state.schedules.first { $0.id == id }?.listIDs.contains(listID) ?? false
            case .limit(let id): state.limits.first { $0.id == id }?.listID == listID
            }
        }
    }
    public func canWeakenList(_ listID: UUID) -> Bool {
        if runningSession?.isStrict == true, runningSession?.listIDs.contains(listID) == true { return false }
        return !(strictOn && isListInActiveBlock(listID))
    }

    // Strict mode itself
    public var canTurnOffStrictMode: Bool { !isAnyBlockActive }
}
