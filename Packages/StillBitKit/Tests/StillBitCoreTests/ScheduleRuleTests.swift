import Foundation
import Testing
@testable import StillBitCore

@Suite struct ScheduleRuleTests {
    let work = Schedule(name: "Work", listIDs: [UUID()], weekdays: Weekday.weekdays,
                        start: TimeOfDay(hour: 9, minute: 0), end: TimeOfDay(hour: 17, minute: 0))
    let night = Schedule(name: "Night", listIDs: [UUID()], weekdays: [.friday],
                         start: TimeOfDay(hour: 22, minute: 0), end: TimeOfDay(hour: 7, minute: 0))

    @Test func daytimeWindowStartIsInclusiveAndEndExclusive() {
        #expect(ScheduleRule.isActive(work, at: monday(9, 0), calendar: testCalendar))
        #expect(ScheduleRule.isActive(work, at: monday(16, 59), calendar: testCalendar))
        #expect(!ScheduleRule.isActive(work, at: monday(17, 0), calendar: testCalendar))
        #expect(!ScheduleRule.isActive(work, at: monday(8, 59), calendar: testCalendar))
    }

    @Test func unselectedWeekdayIsInactive() {
        let saturday = at(2026, 12, 12, 10)
        #expect(!ScheduleRule.isActive(work, at: saturday, calendar: testCalendar))
    }

    @Test func overnightWindowBelongsToTheDayItStarts() {
        let friday2230 = at(2026, 12, 11, 22, 30)
        let saturday0600 = at(2026, 12, 12, 6)
        let saturday0700 = at(2026, 12, 12, 7)
        let saturday2230 = at(2026, 12, 12, 22, 30)
        let friday0600 = at(2026, 12, 11, 6) // belongs to Thursday's window: not selected
        #expect(ScheduleRule.isActive(night, at: friday2230, calendar: testCalendar))
        #expect(ScheduleRule.isActive(night, at: saturday0600, calendar: testCalendar))
        #expect(!ScheduleRule.isActive(night, at: saturday0700, calendar: testCalendar))
        #expect(!ScheduleRule.isActive(night, at: saturday2230, calendar: testCalendar))
        #expect(!ScheduleRule.isActive(night, at: friday0600, calendar: testCalendar))
    }

    @Test func disabledScheduleIsNeverActive() {
        var s = work; s.isEnabled = false
        #expect(!ScheduleRule.isActive(s, at: monday(10), calendar: testCalendar))
    }

    @Test func currentWindowReportsOvernightEnd() {
        let w = ScheduleRule.currentWindow(night, at: at(2026, 12, 12, 1), calendar: testCalendar)
        #expect(w?.start == at(2026, 12, 11, 22))
        #expect(w?.end == at(2026, 12, 12, 7))
    }

    @Test func durationWrapsPastMidnight() {
        #expect(ScheduleRule.durationMinutes(start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0)) == 480)
        #expect(ScheduleRule.durationMinutes(start: .init(hour: 22, minute: 0), end: .init(hour: 7, minute: 0)) == 540)
    }

    @Test func validationCatchesProblems() {
        #expect(ScheduleRule.validate(work).isEmpty)
        let bad = Schedule(name: " ", listIDs: [], weekdays: [], start: .init(hour: 9, minute: 0), end: .init(hour: 9, minute: 10))
        #expect(Set(ScheduleRule.validate(bad)) == [.emptyName, .noList, .noWeekday, .tooShort])
        let same = Schedule(name: "x", listIDs: [UUID()], weekdays: [.monday], start: .init(hour: 9, minute: 0), end: .init(hour: 9, minute: 0))
        #expect(ScheduleRule.validate(same) == [.tooShort])
    }

    @Test func nextStartSkipsUnselectedDays() {
        // Monday 18:00 → Tuesday 09:00
        #expect(ScheduleRule.nextStart(work, after: monday(18), calendar: testCalendar) == at(2026, 12, 8, 9))
        // Friday 18:00 → next Monday 09:00
        #expect(ScheduleRule.nextStart(work, after: at(2026, 12, 11, 18), calendar: testCalendar) == at(2026, 12, 14, 9))
        // Start time itself is not "after"
        #expect(ScheduleRule.nextStart(work, after: monday(9), calendar: testCalendar) == at(2026, 12, 8, 9))
    }

    @Test func activitySpecRepeatsDaily() {
        let spec = ScheduleRule.activitySpec(for: night)
        #expect(spec.repeats)
        #expect(spec.start == DateComponents(hour: 22, minute: 0))
        #expect(spec.end == DateComponents(hour: 7, minute: 0))
        #expect(spec.id == .schedule(night.id))
    }

    @Test func weekdaysOrderFollowsCalendar() {
        #expect(Weekday.ordered(for: testCalendar).first == .monday)
        var us = testCalendar; us.firstWeekday = 1
        #expect(Weekday.ordered(for: us).first == .sunday)
    }
}
