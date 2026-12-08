import Foundation
import Testing
@testable import StillBitCore

@Suite struct SharedStoreTests {
    @Test func roundTripsEveryCollection() {
        let store = makeStore()
        let list = makeList()
        store.lists = [list]
        store.schedules = [Schedule(name: "Night", listIDs: [list.id], weekdays: [.friday], start: .init(hour: 22, minute: 0), end: .init(hour: 7, minute: 0))]
        store.limits = [DailyLimit(listID: list.id, budgetMinutes: 45)]
        store.session = FocusSession(listIDs: [list.id], startedAt: monday(9), endsAt: monday(10), isStrict: true)
        store.settings = AppSettings(onboardingDone: true, strictMode: true)
        store.appliedSources = [.session, .schedule(list.id)]

        let state = store.loadState()
        #expect(state.lists == [list])
        #expect(state.schedules.first?.weekdays == [.friday])
        #expect(state.limits.first?.budgetMinutes == 45)
        #expect(state.session?.isStrict == true)
        #expect(state.settings.onboardingDone)
        #expect(store.appliedSources == [.session, .schedule(list.id)])

        store.session = nil
        #expect(store.session == nil)
        store.removeAll()
        #expect(store.lists.isEmpty)
    }

    @Test func defaultsWhenEmpty() {
        let store = makeStore()
        #expect(store.settings == AppSettings())
        #expect(store.lists.isEmpty)
        #expect(store.widget == nil)
    }
}
