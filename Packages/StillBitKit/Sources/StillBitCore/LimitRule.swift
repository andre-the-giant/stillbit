import Foundation

/// Pure rules for daily limits.
public enum LimitRule {
    public static let minimumBudget = 5
    public static let maximumBudget = 12 * 60
    public static let budgetStep = 5
    public static let presets = [15, 30, 45, 60, 90, 120, 180]

    public static func isValidBudget(_ minutes: Int) -> Bool {
        (minimumBudget...maximumBudget).contains(minutes) && minutes % budgetStep == 0
    }

    public static func isReached(_ limit: DailyLimit, statuses: [LimitStatus], at date: Date, calendar: Calendar) -> Bool {
        let today = DayKey(date, calendar: calendar)
        return statuses.contains { $0.limitID == limit.id && $0.day == today }
    }

    /// Guard against thresholds that iOS sometimes fires right after monitoring starts.
    /// Without `includesPastActivity`, usage is counted from `countingSince`, so the budget
    /// can't really be used up before that much wall-clock time has passed.
    public static func shouldAcceptThreshold(budgetMinutes: Int, countingSince: Date?, now: Date,
                                             includesPastActivity: Bool) -> Bool {
        if includesPastActivity { return true }
        guard let countingSince else { return true }
        return now.timeIntervalSince(countingSince) >= Double(budgetMinutes * 60) - 1
    }

    /// Keeps only today's statuses (older ones are useless).
    public static func pruned(_ statuses: [LimitStatus], at date: Date, calendar: Calendar) -> [LimitStatus] {
        let today = DayKey(date, calendar: calendar)
        return statuses.filter { $0.day == today }
    }

    /// DeviceActivity spec: a whole-day repeating activity with one budget threshold.
    public static func activitySpec(for limit: DailyLimit, selectionData: Data) -> ActivitySpec {
        ActivitySpec(id: .limit(limit.id),
                     start: DateComponents(hour: 0, minute: 0, second: 0),
                     end: DateComponents(hour: 23, minute: 59, second: 59),
                     repeats: true,
                     events: [EventSpec(name: EventID.limitBudget, selectionData: selectionData,
                                        thresholdMinutes: limit.budgetMinutes)])
    }
}

/// The widget's approximate daily total.
public enum TrackingRule {
    public static let stepMinutes = 15

    public static func activitySpec(selectionData: Data) -> ActivitySpec {
        let events = stride(from: stepMinutes, through: 24 * 60 - stepMinutes, by: stepMinutes).map {
            EventSpec(name: EventID.tracking(minutes: $0), selectionData: selectionData, thresholdMinutes: $0)
        }
        return ActivitySpec(id: .tracking,
                            start: DateComponents(hour: 0, minute: 0, second: 0),
                            end: DateComponents(hour: 23, minute: 59, second: 59),
                            repeats: true, events: events)
    }
}

/// Apple allows 20 monitored activities per app. Session, break and tracking are reserved.
public enum ActivityBudget {
    public static let appleLimit = 20
    public static let reserved = 3
    /// Keep one slot spare as a margin.
    public static let maxRecurring = appleLimit - reserved - 1

    public static func recurringCount(schedules: [Schedule], limits: [DailyLimit]) -> Int {
        schedules.filter(\.isEnabled).count + limits.filter(\.isEnabled).count
    }

    public static func canEnableAnother(schedules: [Schedule], limits: [DailyLimit]) -> Bool {
        recurringCount(schedules: schedules, limits: limits) < maxRecurring
    }
}
