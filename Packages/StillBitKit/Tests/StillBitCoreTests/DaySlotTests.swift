import Foundation
import Testing
@testable import StillBitCore

@Suite struct DaySlotTests {
    @Test func boundaries() {
        #expect(DaySlot.at(monday(4, 59), calendar: testCalendar) == .night)
        #expect(DaySlot.at(monday(5), calendar: testCalendar) == .morning)
        #expect(DaySlot.at(monday(10, 59), calendar: testCalendar) == .morning)
        #expect(DaySlot.at(monday(11), calendar: testCalendar) == .day)
        #expect(DaySlot.at(monday(17), calendar: testCalendar) == .evening)
        #expect(DaySlot.at(monday(21), calendar: testCalendar) == .night)
        #expect(DaySlot.at(monday(0), calendar: testCalendar) == .night)
    }

    @Test func dailyPickIsStableWithinADayAndRotates() {
        let items = ["a", "b", "c"]
        let morning = DaySlot.dailyPick(items, on: monday(6), calendar: testCalendar)
        #expect(DaySlot.dailyPick(items, on: monday(23), calendar: testCalendar) == morning)
        let tuesday = DaySlot.dailyPick(items, on: at(2026, 12, 8, 6), calendar: testCalendar)
        #expect(tuesday != morning)
        #expect(DaySlot.dailyPick([String](), on: monday(6), calendar: testCalendar) == nil)
    }
}
