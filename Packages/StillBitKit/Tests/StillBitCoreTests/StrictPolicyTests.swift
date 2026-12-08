import Foundation
import Testing
@testable import StillBitCore

@Suite struct StrictPolicyTests {
    let list = makeList()
    var schedule: Schedule { Schedule(name: "Work", listIDs: [list.id], weekdays: Weekday.everyDay, start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0)) }

    func policy(strict: Bool, session: FocusSession? = nil, active: Set<BlockSource> = [], schedules: [Schedule] = [],
                limits: [DailyLimit] = [], breakState: BreakState? = nil) -> StrictPolicy {
        let state = BlockingState(lists: [list], schedules: schedules, limits: limits, session: session,
                                  breakState: breakState, settings: AppSettings(strictMode: strict))
        return StrictPolicy(state: state, activeSources: active, now: monday(10), calendar: testCalendar)
    }

    func session(strict: Bool) -> FocusSession {
        FocusSession(listIDs: [list.id], startedAt: monday(9, 30), endsAt: monday(11), isStrict: strict)
    }

    @Test func strictSessionCannotBeEndedOrShortened() {
        let p = policy(strict: true, session: session(strict: true), active: [.session])
        #expect(!p.canEndSession)
        #expect(!p.canChangeSession(endsAt: monday(10, 30)))
        #expect(p.canChangeSession(endsAt: monday(12)))
        #expect(p.canExtendSession)
        #expect(p.isStrictBlockActive)
        #expect(!p.showsUnlockButton)
        #expect(!p.canStartBreak)
    }

    @Test func sessionKeepsItsStrictSnapshotEvenIfSettingChanges() {
        let p = policy(strict: false, session: session(strict: true), active: [.session])
        #expect(!p.canEndSession)
        #expect(p.isStrictBlockActive)
    }

    @Test func nonStrictSessionCanBeEndedAndUnlocked() {
        let p = policy(strict: false, session: session(strict: false), active: [.session])
        #expect(p.canEndSession)
        #expect(p.canChangeSession(endsAt: monday(10, 15)))
        #expect(p.showsUnlockButton)
        #expect(p.canStartBreak)
    }

    @Test func finishedSessionNeverBlocks() {
        let old = FocusSession(listIDs: [list.id], startedAt: monday(8), endsAt: monday(9), isStrict: true)
        let p = policy(strict: true, session: old)
        #expect(p.canEndSession)
        #expect(!p.isAnyBlockActive)
        #expect(p.canTurnOffStrictMode)
    }

    @Test func activeScheduleCannotBeWeakenedInStrictMode() {
        let s = schedule
        let strict = policy(strict: true, active: [.schedule(s.id)], schedules: [s])
        #expect(!strict.canWeakenSchedule(s.id))
        #expect(strict.canWeakenSchedule(UUID()))
        #expect(!strict.canWeakenList(list.id))
        #expect(strict.canWeakenList(UUID()))
        let relaxed = policy(strict: false, active: [.schedule(s.id)], schedules: [s])
        #expect(relaxed.canWeakenSchedule(s.id))
        #expect(relaxed.canWeakenList(list.id))
    }

    @Test func reachedLimitBudgetCanOnlyGoDownInStrictMode() {
        let l = DailyLimit(listID: list.id, budgetMinutes: 30)
        let p = policy(strict: true, active: [.limit(l.id)], limits: [l])
        #expect(!p.canWeakenLimit(l.id))
        #expect(!p.canChangeBudget(of: l, to: 60))
        #expect(p.canChangeBudget(of: l, to: 15))
        #expect(policy(strict: true, limits: [l]).canChangeBudget(of: l, to: 60))
    }

    @Test func strictModeCannotBeTurnedOffWhileBlocking() {
        #expect(!policy(strict: true, active: [.schedule(UUID())]).canTurnOffStrictMode)
        #expect(policy(strict: true).canTurnOffStrictMode)
    }

    @Test func breakCannotStackOnABreak() {
        let p = policy(strict: false, active: [.session], breakState: BreakState(startedAt: monday(9, 55), endsAt: monday(10, 10)))
        #expect(!p.canStartBreak)
    }
}
