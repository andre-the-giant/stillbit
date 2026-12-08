import Foundation

/// Part of the day, used to pick a matching background photo and greeting.
public enum DaySlot: String, CaseIterable, Sendable {
    case morning, day, evening, night

    /// Morning 05–11, day 11–17, evening 17–21, night 21–05.
    public static func at(_ date: Date, calendar: Calendar) -> DaySlot {
        switch calendar.component(.hour, from: date) {
        case 5..<11: .morning
        case 11..<17: .day
        case 17..<21: .evening
        default: .night
        }
    }

    /// Picks one item per calendar day, cycling through the list (stable for the whole day).
    public static func dailyPick<T>(_ items: [T], on date: Date, calendar: Calendar) -> T? {
        guard !items.isEmpty else { return nil }
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        return items[day % items.count]
    }
}
