import Foundation

/// What the user owns: the one-time unlock, and when they started the free trial.
/// The app derives it from StoreKit and caches it in the App Group, so the extensions can read it.
public struct License: Codable, Hashable, Sendable {
    public static let trialDays = 7
    public static let trialLength: TimeInterval = TimeInterval(trialDays) * 86_400
    /// Trial reminders start this long before the end.
    public static let reminderLead: TimeInterval = 3 * 86_400

    public var isUnlocked: Bool
    public var trialStartedAt: Date?

    public init(isUnlocked: Bool = false, trialStartedAt: Date? = nil) {
        self.isUnlocked = isUnlocked; self.trialStartedAt = trialStartedAt
    }

    /// Everything unlocked. Default for tests and previews.
    public static let unlocked = License(isUnlocked: true)

    public var trialEndsAt: Date? { trialStartedAt?.addingTimeInterval(Self.trialLength) }

    public enum Access: Hashable, Sendable {
        /// Never started the trial, never bought.
        case free
        case trial(endsAt: Date)
        case trialEnded(endedAt: Date)
        case unlocked
    }

    public func access(at now: Date) -> Access {
        if isUnlocked { return .unlocked }
        guard let end = trialEndsAt else { return .free }
        return now < end ? .trial(endsAt: end) : .trialEnded(endedAt: end)
    }

    /// Whether the full version's features work right now (bought, or trial running).
    public func isFull(at now: Date) -> Bool {
        switch access(at: now) {
        case .unlocked, .trial: true
        case .free, .trialEnded: false
        }
    }

    public var canStartTrial: Bool { !isUnlocked && trialStartedAt == nil }

    /// The trial ends within `reminderLead`: time to remind, gently.
    public func trialEndsSoon(at now: Date) -> Bool {
        guard case .trial(let end) = access(at: now) else { return false }
        return end.timeIntervalSince(now) <= Self.reminderLead
    }

    /// Whole days left in the trial, rounded up (0 when over or not started).
    public func trialDaysLeft(at now: Date) -> Int {
        guard case .trial(let end) = access(at: now) else { return 0 }
        return Int((end.timeIntervalSince(now) / 86_400).rounded(.up))
    }
}

/// What the free version includes. Everything else needs the full version.
public enum FreeTier {
    /// Lists you can create. Lists made during the trial are kept and keep working in sessions.
    public static let maxLists = 1

    public static func canAddList(existing: Int, license: License, at now: Date) -> Bool {
        license.isFull(at: now) || existing < maxLists
    }
}
