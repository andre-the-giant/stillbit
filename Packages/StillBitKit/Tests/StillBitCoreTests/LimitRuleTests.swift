import Foundation
import Testing
@testable import StillBitCore

@Suite struct LimitRuleTests {
    let limit = DailyLimit(listID: UUID(), budgetMinutes: 30)

    @Test func reachedOnlyForToday() {
        let yesterday = LimitStatus(limitID: limit.id, day: DayKey(at(2026, 12, 6, 12), calendar: testCalendar), reachedAt: at(2026, 12, 6, 12))
        #expect(!LimitRule.isReached(limit, statuses: [yesterday], at: monday(10), calendar: testCalendar))
        let today = LimitStatus(limitID: limit.id, day: DayKey(monday(9), calendar: testCalendar), reachedAt: monday(9))
        #expect(LimitRule.isReached(limit, statuses: [today], at: monday(10), calendar: testCalendar))
    }

    @Test func earlyThresholdIsRejectedWithoutPastActivity() {
        let since = monday(10)
        #expect(!LimitRule.shouldAcceptThreshold(budgetMinutes: 30, countingSince: since, now: monday(10, 0).addingTimeInterval(2), includesPastActivity: false))
        #expect(LimitRule.shouldAcceptThreshold(budgetMinutes: 30, countingSince: since, now: monday(10, 30), includesPastActivity: false))
        #expect(LimitRule.shouldAcceptThreshold(budgetMinutes: 30, countingSince: since, now: monday(10, 1), includesPastActivity: true))
        #expect(LimitRule.shouldAcceptThreshold(budgetMinutes: 30, countingSince: nil, now: monday(10), includesPastActivity: false))
    }

    @Test func budgetValidation() {
        #expect(LimitRule.isValidBudget(30))
        #expect(!LimitRule.isValidBudget(0))
        #expect(!LimitRule.isValidBudget(7))
        #expect(!LimitRule.isValidBudget(13 * 60))
        #expect(LimitRule.presets.allSatisfy(LimitRule.isValidBudget))
    }

    @Test func pruneKeepsToday() {
        let old = LimitStatus(limitID: limit.id, day: DayKey(year: 2026, month: 12, day: 1), reachedAt: .distantPast)
        let now = LimitStatus(limitID: limit.id, day: DayKey(monday(9), calendar: testCalendar), reachedAt: monday(9))
        #expect(LimitRule.pruned([old, now], at: monday(10), calendar: testCalendar) == [now])
    }

    @Test func limitSpecCoversTheWholeDay() {
        let spec = LimitRule.activitySpec(for: limit, selectionData: Data([1]))
        #expect(spec.repeats)
        #expect(spec.events.count == 1)
        #expect(spec.events[0].thresholdMinutes == 30)
        #expect(spec.events[0].name == EventID.limitBudget)
    }

    @Test func trackingSpecHasOneEventPerQuarterHour() {
        let spec = TrackingRule.activitySpec(selectionData: Data([1]))
        #expect(spec.events.count == 95)
        #expect(spec.events.first?.thresholdMinutes == 15)
        #expect(spec.events.last?.thresholdMinutes == 1425)
        #expect(EventID.trackingMinutes(from: spec.events[3].name) == 60)
    }

    @Test func activityBudgetStopsBeforeAppleLimit() {
        let schedules = (0..<10).map { _ in Schedule(name: "s", listIDs: [UUID()], weekdays: [.monday], start: .init(hour: 9, minute: 0), end: .init(hour: 10, minute: 0)) }
        let limits = (0..<6).map { _ in DailyLimit(listID: UUID(), budgetMinutes: 30) }
        #expect(ActivityBudget.recurringCount(schedules: schedules, limits: limits) == 16)
        #expect(!ActivityBudget.canEnableAnother(schedules: schedules, limits: limits))
        #expect(ActivityBudget.canEnableAnother(schedules: Array(schedules.dropFirst()), limits: limits))
        #expect(ActivityBudget.maxRecurring + ActivityBudget.reserved < ActivityBudget.appleLimit)
    }

    @Test func activityIDRoundTrips() {
        let id = UUID()
        for a in [ActivityID.session, .breakTime, .tracking, .schedule(id), .limit(id)] {
            #expect(ActivityID(rawValue: a.rawValue) == a)
        }
        #expect(ActivityID(rawValue: "nope.\(id)") == nil)
        #expect(ActivityID(rawValue: "schedule.not-a-uuid") == nil)
    }
}
