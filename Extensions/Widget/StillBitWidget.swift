import StillBitCore
import StillBitDesign
import SwiftUI
import WidgetKit

@main
struct StillBitWidgetBundle: WidgetBundle {
    var body: some Widget { StatusWidget() }
}

// MARK: Timeline

struct StatusEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
    let next: (name: String, start: Date)?

    /// Today's total, ignoring a total left over from yesterday.
    var minutesToday: Int? {
        guard let minutes = snapshot.approxMinutesToday else { return nil }
        return snapshot.day == DayKey(date, calendar: .current) ? minutes : 0
    }

    var isActive: Bool { snapshot.activeKind != nil && (snapshot.activeEndsAt ?? .distantFuture) > date }

    static let placeholder = StatusEntry(
        date: .now,
        snapshot: WidgetSnapshot(activeKind: .session, activeName: String(localized: "Social media"),
                                 activeEndsAt: .now.addingTimeInterval(45 * 60), approxMinutesToday: 135),
        next: nil)
}

struct StatusProvider: TimelineProvider {
    func placeholder(in context: Context) -> StatusEntry { .placeholder }

    func getSnapshot(in context: Context, completion: @escaping (StatusEntry) -> Void) {
        completion(context.isPreview ? .placeholder : makeEntry(at: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StatusEntry>) -> Void) {
        let now = Date()
        let entry = makeEntry(at: now)
        let calendar = Calendar.current
        let candidates = [
            entry.snapshot.activeEndsAt,
            entry.next?.start,
            calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)),
            now.addingTimeInterval(30 * 60),
        ].compactMap { $0 }.filter { $0 > now }
        completion(Timeline(entries: [entry], policy: .after(candidates.min() ?? now.addingTimeInterval(1800))))
    }

    private func makeEntry(at date: Date) -> StatusEntry {
        let store = SharedStore.appGroup()
        let snapshot = store.widget ?? WidgetSnapshot(updatedAt: date)
        let next = store.schedules
            .compactMap { s in ScheduleRule.nextStart(s, after: date, calendar: .current).map { (name: s.name, start: $0) } }
            .min { $0.start < $1.start }
        return StatusEntry(date: date, snapshot: snapshot, next: next)
    }
}

// MARK: Widget

struct StatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "StillBitStatus", provider: StatusProvider()) { entry in
            StatusWidgetView(entry: entry)
                .containerBackground(Theme.surface, for: .widget)
                .widgetURL(URL(string: "stillbit://today"))
        }
        .configurationDisplayName("StillBit")
        .description("Today's screen time and the current block.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct StatusWidgetView: View {
    let entry: StatusEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemMedium:
            HStack(alignment: .top, spacing: Theme.Space.m) {
                TotalView(minutes: entry.minutesToday)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Divider().overlay(Theme.hairline)
                BlockView(entry: entry)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        default:
            VStack(alignment: .leading, spacing: Theme.Space.xs) {
                BlockView(entry: entry)
                Spacer(minLength: 0)
                if let minutes = entry.minutesToday {
                    Text("≈ \(DurationLabel.text(minutes)) today")
                        .font(.caption)
                        .foregroundStyle(Theme.inkSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

private struct BlockView: View {
    let entry: StatusEntry

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xxs) {
            HStack(spacing: Theme.Space.xxs) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .widgetAccentable()
                Text(kindLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .lineLimit(1)
            }
            if entry.isActive {
                Text(entry.snapshot.activeName ?? "")
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                if let end = entry.snapshot.activeEndsAt {
                    if entry.snapshot.activeKind == .session {
                        Text(end, style: .timer)
                            .font(.stillNumber(.title2))
                            .foregroundStyle(Theme.ink)
                            .monospacedDigit()
                    } else {
                        Text("until \(end, format: .dateTime.hour().minute())")
                            .font(.subheadline)
                            .foregroundStyle(Theme.inkSecondary)
                    }
                }
            } else if let next = entry.next {
                Text(next.name)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(2)
                Text(next.start, format: .dateTime.weekday(.abbreviated).hour().minute())
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSecondary)
            } else {
                Text("Nothing scheduled")
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private var icon: String {
        guard entry.isActive else { return entry.next == nil ? "circle" : "calendar" }
        if entry.snapshot.isStrict { return "lock.fill" }
        switch entry.snapshot.activeKind {
        case .session: return "circle.circle"
        case .schedule: return "calendar"
        case .limit: return "hourglass.bottomhalf.filled"
        case nil: return "circle"
        }
    }

    private var kindLabel: LocalizedStringKey {
        guard entry.isActive else { return entry.next == nil ? "No block" : "Next" }
        switch entry.snapshot.activeKind {
        case .session: return "Focus"
        case .schedule: return "Schedule"
        case .limit: return "Daily limit"
        case nil: return "No block"
        }
    }
}

private struct TotalView: View {
    let minutes: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xxs) {
            Text("Screen time today")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.inkTertiary)
            if let minutes {
                Text("≈ \(DurationLabel.text(minutes))")
                    .font(.stillNumber(.title))
                    .foregroundStyle(Theme.ink)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            } else {
                Text("Turn on the daily total in StillBit settings.")
                    .font(.caption)
                    .foregroundStyle(Theme.inkSecondary)
            }
            Spacer(minLength: 0)
            StillMark(size: 22)
        }
        .accessibilityElement(children: .combine)
    }
}

enum DurationLabel {
    static func text(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}
