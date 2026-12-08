import Charts
import ManagedSettings
import StillBitDesign
import SwiftUI

// MARK: Today (full, Stats tab)

struct TodayReportView: View {
    let summary: UsageSummary
    nonisolated init(summary: UsageSummary) { self.summary = summary }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                TotalHeader(label: "Screen time today", total: summary.total)
                if summary.pickups > 0 {
                    Text("Picked up \(summary.pickups) times")
                        .font(.subheadline)
                        .foregroundStyle(Theme.inkSecondary)
                }
                if summary.apps.isEmpty {
                    EmptyUsage(text: "No screen time recorded yet today.")
                } else {
                    TopApps(apps: Array(summary.apps.prefix(10)), total: summary.total)
                }
            }
            .padding(Theme.Space.m)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.background)
    }
}

// MARK: Today (compact, Today tab)

struct TodaySummaryView: View {
    let summary: UsageSummary
    nonisolated init(summary: UsageSummary) { self.summary = summary }

    var body: some View {
        // Shows as many top apps as fit (3, 2, 1, or none at large text sizes) instead of overflowing.
        ViewThatFits(in: .vertical) {
            content(apps: 3)
            content(apps: 2)
            content(apps: 1)
            content(apps: 0)
        }
        .padding(.horizontal, Theme.Space.l)
        .padding(.top, Theme.Space.l)
        .padding(.bottom, Theme.Space.m)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .environment(\.colorScheme, .dark) // shown on the photo, inside a glass card
    }

    private func content(apps count: Int) -> some View {
        VStack(alignment: .leading, spacing: Theme.Space.m) {
            TotalHeader(label: "Screen time today", total: summary.total)
            if summary.apps.isEmpty {
                Text("No screen time recorded yet today.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if count > 0 {
                TopApps(apps: Array(summary.apps.prefix(count)), total: summary.total)
            }
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }
}

// MARK: Week

struct WeekReportView: View {
    let summary: UsageSummary
    nonisolated init(summary: UsageSummary) { self.summary = summary }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                HStack(alignment: .top, spacing: Theme.Space.l) {
                    TotalHeader(label: "Last 7 days", total: summary.total)
                    Spacer()
                    VStack(alignment: .trailing, spacing: Theme.Space.xxs) {
                        Text("Daily average")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.inkTertiary)
                        Text(UsageText.duration(summary.dailyAverage))
                            .font(.stillNumber(.title3))
                            .foregroundStyle(Theme.ink)
                    }
                    .accessibilityElement(children: .combine)
                }

                WeekChart(days: summary.days)
                    .frame(height: 200)
                    .padding(Theme.Space.m)
                    .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.card, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous).strokeBorder(Theme.hairline))

                if summary.apps.isEmpty {
                    EmptyUsage(text: "No screen time recorded in the last 7 days.")
                } else {
                    Text("Top apps")
                        .font(.stillTitle)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    TopApps(apps: Array(summary.apps.prefix(10)), total: summary.total)
                }
            }
            .padding(Theme.Space.m)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.background)
    }
}

private struct WeekChart: View {
    let days: [DayUsage]

    var body: some View {
        let today = Calendar.current.startOfDay(for: .now)
        Chart(days) { day in
            BarMark(x: .value("Day", day.day, unit: .day),
                    y: .value("Hours", day.duration / 3600))
                .foregroundStyle(day.day == today ? Theme.accent : Theme.accent.opacity(0.45))
                .clipShape(.rect(cornerRadius: 6, style: .continuous))
                .accessibilityLabel(Text(day.day, format: .dateTime.weekday(.wide)))
                .accessibilityValue(Text(UsageText.duration(day.duration)))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day)) { _ in
                AxisValueLabel(format: .dateTime.weekday(.narrow), centered: true)
                    .foregroundStyle(Theme.inkTertiary)
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine().foregroundStyle(Theme.hairline)
                AxisValueLabel {
                    if let h = value.as(Double.self) { Text("\(Int(h)) h") }
                }
                .foregroundStyle(Theme.inkTertiary)
            }
        }
    }
}

// MARK: Shared pieces

private struct TotalHeader: View {
    let label: LocalizedStringKey
    let total: TimeInterval

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xxs) {
            Text(label)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.inkTertiary)
            Text(UsageText.duration(total))
                .font(.stillNumber(.largeTitle))
                .foregroundStyle(Theme.ink)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct TopApps: View {
    let apps: [AppUsage]
    let total: TimeInterval

    var body: some View {
        let maxDuration = apps.first?.duration ?? 1
        VStack(spacing: Theme.Space.s) {
            ForEach(apps) { app in
                HStack(spacing: Theme.Space.s) {
                    Group {
                        if let token = app.token {
                            Label(token).labelStyle(.iconOnly)
                        } else {
                            Image(systemName: "app").foregroundStyle(Theme.inkTertiary)
                        }
                    }
                    .frame(width: 32, height: 32)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(app.name)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)
                            Spacer()
                            Text(UsageText.duration(app.duration))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(Theme.inkSecondary)
                        }
                        GeometryReader { geo in
                            Capsule().fill(Theme.surfaceRaised)
                                .overlay(alignment: .leading) {
                                    Capsule().fill(Theme.accent)
                                        .frame(width: max(4, geo.size.width * app.duration / maxDuration))
                                }
                        }
                        .frame(height: 4)
                        .accessibilityHidden(true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct EmptyUsage: View {
    let text: LocalizedStringKey
    var body: some View {
        Text(text)
            .font(.body)
            .foregroundStyle(Theme.inkSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
