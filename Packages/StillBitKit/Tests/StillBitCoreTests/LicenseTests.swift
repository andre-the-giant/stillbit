import Foundation
import Testing
@testable import StillBitCore

@Suite struct LicenseTests {
    @Test func accessStates() {
        let start = monday(10)
        #expect(License().access(at: start) == .free)
        #expect(License.unlocked.access(at: start) == .unlocked)
        let trial = License(trialStartedAt: start)
        #expect(trial.access(at: start) == .trial(endsAt: start.addingTimeInterval(7 * 86_400)))
        #expect(trial.isFull(at: start.addingTimeInterval(7 * 86_400 - 1)))
        #expect(!trial.isFull(at: start.addingTimeInterval(7 * 86_400)))
        #expect(License(isUnlocked: true, trialStartedAt: start).isFull(at: start.addingTimeInterval(30 * 86_400)))
    }

    @Test func trialReminders() {
        let start = monday(10)
        let trial = License(trialStartedAt: start)
        #expect(trial.trialDaysLeft(at: start) == 7)
        #expect(!trial.trialEndsSoon(at: start.addingTimeInterval(3 * 86_400)))
        #expect(trial.trialEndsSoon(at: start.addingTimeInterval(4 * 86_400)))
        #expect(trial.trialDaysLeft(at: start.addingTimeInterval(6.5 * 86_400)) == 1)
        #expect(trial.trialDaysLeft(at: start.addingTimeInterval(8 * 86_400)) == 0)
        #expect(!trial.canStartTrial)
        #expect(License().canStartTrial)
        #expect(!License.unlocked.canStartTrial)
    }

    @Test func freeTierAllowsOneList() {
        let t = monday(10)
        #expect(FreeTier.canAddList(existing: 0, license: License(), at: t))
        #expect(!FreeTier.canAddList(existing: 1, license: License(), at: t))
        #expect(FreeTier.canAddList(existing: 5, license: .unlocked, at: t))
    }

    @Test func freeVersionIgnoresSchedulesAndLimits() throws {
        let h = Harness(license: License())
        let list = h.addList()
        h.store.schedules = [Schedule(name: "Work", listIDs: [list.id], weekdays: [.monday],
                                      start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0))]
        h.store.limits = [DailyLimit(listID: list.id, budgetMinutes: 30)]
        try h.engine.syncMonitoring()
        #expect(h.scheduler.monitored.isEmpty)
        #expect(h.shields.sources.isEmpty)

        // Sessions still work.
        try h.engine.startSession(listIDs: [list.id], minutes: 30)
        #expect(h.shields.sources == [.session])
    }

    @Test func trialEndLiftsPaidBlocksButKeepsData() throws {
        let h = Harness(license: License(trialStartedAt: monday(10).addingTimeInterval(-7 * 86_400 + 3_600)))
        let list = h.addList()
        let s = Schedule(name: "Work", listIDs: [list.id], weekdays: [.monday],
                         start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0))
        h.store.schedules = [s]
        try h.engine.syncMonitoring()
        #expect(h.shields.sources == [.schedule(s.id)])

        // The trial ends at 11:00. The schedule's own callback at 17:00 is the next one; any
        // reconcile after 11:00 drops the paid block.
        h.clock.set(monday(11, 1))
        h.engine.reconcile()
        #expect(h.shields.sources.isEmpty)
        #expect(h.store.schedules == [s])

        // Buying brings everything back.
        h.store.license = .unlocked
        try h.engine.syncMonitoring()
        #expect(h.shields.sources == [.schedule(s.id)])
    }

    @Test func strictModeNeedsFullVersion() throws {
        let h = Harness(license: License())
        #expect(throws: BlockingError.needsFullVersion) { try h.engine.setStrictMode(true) }

        // Strict mode set during the trial stops applying after it, so the user is never locked in.
        h.store.license = License(trialStartedAt: monday(10))
        try h.engine.setStrictMode(true)
        #expect(h.engine.policy().state.strictModeOn(at: monday(10)))
        h.store.license = License(trialStartedAt: monday(10).addingTimeInterval(-8 * 86_400))
        #expect(!h.engine.policy().state.strictModeOn(at: monday(10)))
        #expect(h.engine.policy().canTurnOffStrictMode)
    }
}
