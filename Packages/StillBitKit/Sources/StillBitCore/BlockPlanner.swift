import Foundation

/// Pure function: which sources should be shielding at a given moment.
public enum BlockPlanner {
    /// - Parameter overrides: forced values from DeviceActivity callbacks, which can fire a little
    ///   before or after the exact boundary time.
    public static func desiredSources(state: BlockingState, at now: Date, calendar: Calendar,
                                      overrides: [BlockSource: Bool] = [:]) -> Set<BlockSource> {
        var result: Set<BlockSource> = []

        if let s = state.session, s.isRunning(at: now), hasSelection(s.listIDs, in: state) {
            result.insert(.session)
        }
        let full = state.license.isFull(at: now)
        if full {
            for s in state.schedules where ScheduleRule.isActive(s, at: now, calendar: calendar) {
                if hasSelection(s.listIDs, in: state) { result.insert(.schedule(s.id)) }
            }
            for l in state.limits where l.isEnabled && LimitRule.isReached(l, statuses: state.limitStatuses, at: now, calendar: calendar) {
                if hasSelection([l.listID], in: state) { result.insert(.limit(l.id)) }
            }
        }

        for (source, on) in overrides {
            if on, isConfigured(source, in: state), full || source == .session { result.insert(source) } else if !on { result.remove(source) }
        }

        // A break lifts every block that strict mode does not protect.
        if let b = state.breakState, b.isActive(at: now) {
            result = result.filter { isStrict($0, state: state, at: now) }
        }
        return result
    }

    public static func isStrict(_ source: BlockSource, state: BlockingState, at now: Date) -> Bool {
        switch source {
        case .session: state.session?.isStrict ?? false
        case .schedule, .limit: state.strictModeOn(at: now)
        }
    }

    static func hasSelection(_ listIDs: [UUID], in state: BlockingState) -> Bool {
        listIDs.contains { state.list($0)?.isEmpty == false }
    }

    static func isConfigured(_ source: BlockSource, in state: BlockingState) -> Bool {
        switch source {
        case .session: state.session != nil
        case .schedule(let id): state.schedules.contains { $0.id == id && $0.isEnabled }
        case .limit(let id): state.limits.contains { $0.id == id && $0.isEnabled }
        }
    }

    /// The selections a source shields.
    public static func shieldSpec(for source: BlockSource, state: BlockingState) -> ShieldSpec {
        let ids: [UUID] = switch source {
        case .session: state.session?.listIDs ?? []
        case .schedule(let id): state.schedules.first { $0.id == id }?.listIDs ?? []
        case .limit(let id): state.limits.first { $0.id == id }.map { [$0.listID] } ?? []
        }
        return ShieldSpec(selections: ids.compactMap { state.list($0) }.filter { !$0.isEmpty }.map(\.selectionData))
    }
}
