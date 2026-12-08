import Foundation

/// Pure rules for recurring schedules.
public enum ScheduleRule {
    /// Apple refuses DeviceActivity intervals shorter than this.
    public static let minimumMinutes = 15

    public enum Issue: Hashable, Sendable {
        case noWeekday, noList, tooShort, emptyName
    }

    /// Length of the daily window in minutes. Overnight windows wrap past midnight.
    public static func durationMinutes(start: TimeOfDay, end: TimeOfDay) -> Int {
        let d = end.minutesSinceMidnight - start.minutesSinceMidnight
        return d > 0 ? d : d + 1440
    }

    public static func validate(_ s: Schedule) -> [Issue] {
        var issues: [Issue] = []
        if s.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { issues.append(.emptyName) }
        if s.weekdays.isEmpty { issues.append(.noWeekday) }
        if s.listIDs.isEmpty { issues.append(.noList) }
        if s.start == s.end || durationMinutes(start: s.start, end: s.end) < minimumMinutes { issues.append(.tooShort) }
        return issues
    }

    /// Whether the schedule's window covers `date`. An overnight window belongs to the weekday it starts on.
    public static func isActive(_ s: Schedule, at date: Date, calendar: Calendar) -> Bool {
        currentWindow(s, at: date, calendar: calendar) != nil
    }

    /// The window that contains `date`, if any. Start inclusive, end exclusive.
    public static func currentWindow(_ s: Schedule, at date: Date, calendar: Calendar) -> DateInterval? {
        guard s.isEnabled, !s.weekdays.isEmpty, s.start != s.end else { return nil }
        let today = calendar.startOfDay(for: date)
        // A window can only contain `date` if it started today or yesterday.
        for dayOffset in [0, -1] {
            guard let day = calendar.date(byAdding: .day, value: dayOffset, to: today),
                  s.weekdays.contains(Weekday(day, calendar: calendar)),
                  let window = window(s, startingOn: day, calendar: calendar) else { continue }
            if window.start <= date && date < window.end { return window }
        }
        return nil
    }

    /// The next time the schedule starts strictly after `date`, within the next 8 days.
    public static func nextStart(_ s: Schedule, after date: Date, calendar: Calendar) -> Date? {
        guard s.isEnabled, !s.weekdays.isEmpty else { return nil }
        let today = calendar.startOfDay(for: date)
        for offset in 0...8 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  s.weekdays.contains(Weekday(day, calendar: calendar)),
                  let window = window(s, startingOn: day, calendar: calendar),
                  window.start > date else { continue }
            return window.start
        }
        return nil
    }

    private static func window(_ s: Schedule, startingOn day: Date, calendar: Calendar) -> DateInterval? {
        guard let start = calendar.date(bySettingHour: s.start.hour, minute: s.start.minute, second: 0, of: day) else { return nil }
        let minutes = durationMinutes(start: s.start, end: s.end)
        guard let end = calendar.date(byAdding: .minute, value: minutes, to: start) else { return nil }
        return DateInterval(start: start, end: end)
    }

    /// DeviceActivity spec: one daily-repeating activity per schedule; weekdays are filtered by the engine.
    public static func activitySpec(for s: Schedule) -> ActivitySpec {
        ActivitySpec(id: .schedule(s.id), start: s.start.dateComponents, end: s.end.dateComponents, repeats: true)
    }
}
