import Foundation
import Testing
@testable import StillBitCore

@Suite struct BlockingEngineTests {
    // MARK: Sessions

    @Test func startingASessionShieldsAndMonitors() throws {
        let h = Harness()
        let list = h.addList()
        let s = try h.engine.startSession(listIDs: [list.id], minutes: 30)
        #expect(s.endsAt == monday(10, 30))
        #expect(h.shields.sources == [.session])
        #expect(h.shields.applied[.session]?.selections == [list.selectionData])
        #expect(h.scheduler.monitored["session"]?.repeats == false)
        #expect(h.store.widget?.activeKind == .session)
        #expect(h.store.widget?.activeEndsAt == monday(10, 30))
    }

    @Test func sessionRules() {
        let h = Harness()
        let list = h.addList()
        #expect(throws: BlockingError.durationTooShort) { try h.engine.startSession(listIDs: [list.id], minutes: 10) }
        #expect(throws: BlockingError.noLists) { try h.engine.startSession(listIDs: [UUID()], minutes: 30) }
        h.store.lists.append(makeList("Empty", empty: true))
        #expect(throws: BlockingError.noLists) { try h.engine.startSession(listIDs: [h.store.lists[1].id], minutes: 30) }
        _ = try? h.engine.startSession(listIDs: [list.id], minutes: 30)
        #expect(throws: BlockingError.sessionAlreadyRunning) { try h.engine.startSession(listIDs: [list.id], minutes: 30) }
    }

    @Test func schedulerFailureLeavesNoSession() {
        let h = Harness()
        let list = h.addList()
        h.scheduler.failNextStart = true
        #expect(throws: BlockingError.self) { try h.engine.startSession(listIDs: [list.id], minutes: 30) }
        #expect(h.store.session == nil)
        #expect(h.shields.sources.isEmpty)
    }

    @Test func nonStrictSessionCanEnd() throws {
        let h = Harness()
        let list = h.addList()
        try h.engine.startSession(listIDs: [list.id], minutes: 30)
        try h.engine.endSession()
        #expect(h.shields.sources.isEmpty)
        #expect(h.store.session == nil)
        #expect(h.scheduler.monitored["session"] == nil)
    }

    @Test func strictSessionCannotEndButCanExtend() throws {
        let h = Harness()
        let list = h.addList()
        h.store.settings.strictMode = true
        try h.engine.startSession(listIDs: [list.id], minutes: 30)
        #expect(throws: BlockingError.forbiddenByStrictMode) { try h.engine.endSession() }
        #expect(h.shields.sources == [.session])
        try h.engine.extendSession(byMinutes: 15)
        #expect(h.store.session?.endsAt == monday(10, 45))
    }

    @Test func sessionIntervalEndLiftsShield() throws {
        let h = Harness()
        let list = h.addList()
        try h.engine.startSession(listIDs: [list.id], minutes: 30)
        h.clock.set(monday(10, 30).addingTimeInterval(-0.5)) // callback slightly early
        h.engine.intervalDidEnd("session")
        #expect(h.shields.sources.isEmpty)
        #expect(h.store.session == nil)
    }

    @Test func staleIntervalEndAfterExtensionIsIgnored() throws {
        let h = Harness()
        let list = h.addList()
        try h.engine.startSession(listIDs: [list.id], minutes: 30)
        try h.engine.extendSession(byMinutes: 30)
        h.clock.set(monday(10, 30))
        h.engine.intervalDidEnd("session")
        #expect(h.shields.sources == [.session])
    }

    @Test func reconcileRepairsAMissedEndCallback() throws {
        let h = Harness()
        let list = h.addList()
        try h.engine.startSession(listIDs: [list.id], minutes: 30)
        h.clock.set(monday(11))
        h.engine.reconcile()
        #expect(h.shields.sources.isEmpty)
        #expect(h.store.session == nil)
    }

    // MARK: Breaks

    @Test func breakLiftsNonStrictBlocksThenRestoresThem() throws {
        let h = Harness()
        let list = h.addList()
        try h.engine.startSession(listIDs: [list.id], minutes: 60)
        try h.engine.startBreak()
        #expect(h.shields.sources.isEmpty)
        #expect(h.scheduler.monitored["break"] != nil)
        h.clock.advance(minutes: 15)
        h.engine.intervalDidEnd("break")
        #expect(h.shields.sources == [.session])
        #expect(h.store.breakState == nil)
    }

    @Test func breakIsRefusedDuringStrictBlock() throws {
        let h = Harness()
        let list = h.addList()
        h.store.settings.strictMode = true
        try h.engine.startSession(listIDs: [list.id], minutes: 60)
        #expect(throws: BlockingError.forbiddenByStrictMode) { try h.engine.startBreak() }
        #expect(h.shields.sources == [.session])
    }

    // MARK: Schedules

    @Test func scheduleCallbacksApplyOnlyOnSelectedDays() throws {
        let h = Harness(now: monday(8, 59))
        let list = h.addList()
        let s = Schedule(name: "Work", listIDs: [list.id], weekdays: [.monday],
                         start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0))
        h.store.schedules = [s]
        try h.engine.syncMonitoring()
        #expect(h.scheduler.monitored[ActivityID.schedule(s.id).rawValue]?.repeats == true)
        #expect(h.shields.sources.isEmpty)

        h.clock.set(monday(9).addingTimeInterval(-1)) // a second early
        h.engine.intervalDidStart(ActivityID.schedule(s.id).rawValue)
        #expect(h.shields.sources == [.schedule(s.id)])
        #expect(h.store.widget?.activeEndsAt == monday(17))

        h.clock.set(monday(17).addingTimeInterval(-1))
        h.engine.intervalDidEnd(ActivityID.schedule(s.id).rawValue)
        #expect(h.shields.sources.isEmpty)

        // Tuesday: the daily activity fires, but Tuesday isn't selected.
        h.clock.set(at(2026, 12, 8, 9))
        h.engine.intervalDidStart(ActivityID.schedule(s.id).rawValue)
        #expect(h.shields.sources.isEmpty)
    }

    @Test func overlappingSourcesAreIndependent() throws {
        let h = Harness()
        let list = h.addList()
        let s = Schedule(name: "Work", listIDs: [list.id], weekdays: Weekday.everyDay,
                         start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0))
        h.store.schedules = [s]
        try h.engine.syncMonitoring()
        try h.engine.startSession(listIDs: [list.id], minutes: 30)
        #expect(h.shields.sources == [.session, .schedule(s.id)])
        try h.engine.endSession()
        #expect(h.shields.sources == [.schedule(s.id)])
    }

    // MARK: Sync

    @Test func syncDoesNotRestartUnchangedActivities() throws {
        let h = Harness()
        let list = h.addList()
        let s = Schedule(name: "Work", listIDs: [list.id], weekdays: [.monday], start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0))
        h.store.schedules = [s]
        h.store.limits = [DailyLimit(listID: list.id, budgetMinutes: 30)]
        try h.engine.syncMonitoring()
        try h.engine.syncMonitoring()
        #expect(h.scheduler.starts.count == 2)

        h.store.limits[0].budgetMinutes = 45
        try h.engine.syncMonitoring()
        #expect(h.scheduler.starts.count == 3)

        h.store.schedules = []
        try h.engine.syncMonitoring()
        #expect(h.scheduler.monitored[ActivityID.schedule(s.id).rawValue] == nil)
        #expect(h.scheduler.monitored.count == 1)
    }

    @Test func syncSkipsInvalidAndDisabledItemsAndKeepsSessions() throws {
        let h = Harness()
        let list = h.addList()
        try h.engine.startSession(listIDs: [list.id], minutes: 30)
        h.store.schedules = [Schedule(name: "Off", listIDs: [list.id], weekdays: [.monday], start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0), isEnabled: false),
                             Schedule(name: "Bad", listIDs: [], weekdays: [.monday], start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0))]
        h.store.limits = [DailyLimit(listID: UUID(), budgetMinutes: 30)]
        try h.engine.syncMonitoring()
        #expect(Set(h.scheduler.monitored.keys) == ["session"])
    }

    // MARK: Limits

    @Test func limitThresholdBlocksUntilMidnight() throws {
        let h = Harness(now: at(2026, 12, 7, 0, 0))
        let list = h.addList()
        let limit = DailyLimit(listID: list.id, budgetMinutes: 30)
        h.store.limits = [limit]
        try h.engine.syncMonitoring()
        let raw = ActivityID.limit(limit.id).rawValue

        h.clock.set(monday(10))
        h.engine.eventDidReachThreshold(EventID.limitBudget, activity: raw)
        #expect(h.shields.sources == [.limit(limit.id)])
        #expect(h.store.widget?.activeKind == .limit)
        #expect(h.store.widget?.activeEndsAt == at(2026, 12, 8, 0))

        h.clock.set(at(2026, 12, 7, 23, 59, 59))
        h.engine.intervalDidEnd(raw)
        #expect(h.shields.sources.isEmpty)

        h.clock.set(at(2026, 12, 8, 0, 0, 1))
        h.engine.intervalDidStart(raw)
        #expect(h.shields.sources.isEmpty)
        #expect(h.store.limitStatuses.isEmpty)
    }

    @Test func earlyLimitThresholdIsIgnored() throws {
        let h = Harness()
        let list = h.addList()
        let limit = DailyLimit(listID: list.id, budgetMinutes: 30)
        h.store.limits = [limit]
        try h.engine.syncMonitoring()
        h.clock.advance(minutes: 1)
        h.engine.eventDidReachThreshold(EventID.limitBudget, activity: ActivityID.limit(limit.id).rawValue)
        #expect(h.shields.sources.isEmpty)
    }

    @Test func pastActivityThresholdIsTrusted() throws {
        let h = Harness(includesPastActivity: true)
        let list = h.addList()
        let limit = DailyLimit(listID: list.id, budgetMinutes: 30)
        h.store.limits = [limit]
        try h.engine.syncMonitoring()
        h.engine.eventDidReachThreshold(EventID.limitBudget, activity: ActivityID.limit(limit.id).rawValue)
        #expect(h.shields.sources == [.limit(limit.id)])
    }

    // MARK: Tracking

    @Test func trackingThresholdsFeedTheWidget() throws {
        let h = Harness()
        h.store.settings.trackingSelectionData = Data([1])
        try h.engine.syncMonitoring()
        #expect(h.store.widget?.approxMinutesToday == 0)
        h.engine.eventDidReachThreshold(EventID.tracking(minutes: 45), activity: "tracking")
        h.engine.eventDidReachThreshold(EventID.tracking(minutes: 30), activity: "tracking") // late, out of order
        #expect(h.store.widget?.approxMinutesToday == 45)
        h.clock.set(at(2026, 12, 8, 0, 0, 1))
        h.engine.intervalDidStart("tracking")
        #expect(h.store.widget?.approxMinutesToday == 0)
    }

    @Test func widgetHasNoTotalWithoutTracking() {
        let h = Harness()
        h.engine.reconcile()
        #expect(h.store.widget?.approxMinutesToday == nil)
        #expect(h.store.widget?.activeKind == nil)
    }
}

@Suite struct StrictModeEngineTests {
    @Test func turningOnMakesTheRunningSessionStrict() throws {
        let h = Harness()
        let list = h.addList()
        try h.engine.startSession(listIDs: [list.id], minutes: 30)
        try h.engine.setStrictMode(true)
        #expect(h.store.session?.isStrict == true)
        #expect(throws: BlockingError.forbiddenByStrictMode) { try h.engine.endSession() }
    }

    @Test func cannotTurnOffWhileBlockingButCanAfterwards() throws {
        let h = Harness()
        let list = h.addList()
        try h.engine.setStrictMode(true)
        try h.engine.startSession(listIDs: [list.id], minutes: 15)
        #expect(throws: BlockingError.forbiddenByStrictMode) { try h.engine.setStrictMode(false) }
        #expect(h.store.settings.strictMode)
        h.clock.advance(minutes: 16)
        try h.engine.setStrictMode(false)
        #expect(!h.store.settings.strictMode)
    }

    @Test func strictModeProtectsActiveSchedulesFromBreaks() throws {
        let h = Harness()
        let list = h.addList()
        let s = Schedule(name: "Work", listIDs: [list.id], weekdays: Weekday.everyDay, start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0))
        h.store.schedules = [s]
        try h.engine.syncMonitoring()
        try h.engine.setStrictMode(true)
        #expect(throws: BlockingError.forbiddenByStrictMode) { try h.engine.startBreak() }
        #expect(h.shields.sources == [.schedule(s.id)])
        #expect(h.store.widget?.isStrict == true)
    }

    @Test func breakStartedBeforeStrictKeepsStrictSourcesShielded() throws {
        let h = Harness()
        let list = h.addList()
        try h.engine.startSession(listIDs: [list.id], minutes: 60)
        try h.engine.startBreak()
        #expect(h.shields.sources.isEmpty)
        try h.engine.setStrictMode(true) // session becomes strict: the break no longer lifts it
        #expect(h.shields.sources == [.session])
    }
}
