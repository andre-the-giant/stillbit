import StillBitCore
import StillBitDesign
import SwiftUI

/// Schedules and daily limits.
struct RulesView: View {
    @Environment(AppModel.self) private var model
    @State private var editingSchedule: ScheduleDraft?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.xl) {
                if !model.isFull { PausedBanner() }
                SchedulesSection(editing: $editingSchedule)
                LimitsSection()
            }

            .padding(.horizontal, Theme.Space.m)
            .padding(.vertical, Theme.Space.s)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .stillBackground()
        .navigationTitle("Rules")
        .sheet(item: $editingSchedule) { ScheduleEditorView(draft: $0) }
    }
}

/// A schedule being created or edited.
struct ScheduleDraft: Identifiable {
    var schedule: Schedule
    var isNew: Bool
    var id: UUID { schedule.id }
}

private struct SchedulesSection: View {
    @Binding var editing: ScheduleDraft?
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack {
                Text("Schedules")
                    .font(.stillTitle)
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button { if model.requireFull(.schedules) { editing = ScheduleDraft(schedule: ScheduleTemplate.blank(lists: model.sortedLists), isNew: true) } } label: {
                    Label("New schedule", systemImage: "plus")
                }
                .buttonStyle(.stillRing)
            }
            Text("Recurring blocks on the days and hours you choose.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSecondary)

            if model.sortedSchedules.isEmpty {
                VStack(spacing: Theme.Space.s) {
                    ForEach(ScheduleTemplate.allCases, id: \.self) { template in
                        Button {
                            if model.requireFull(.schedules) {
                                editing = ScheduleDraft(schedule: template.schedule(lists: model.sortedLists), isNew: true)
                            }
                        } label: {
                            TemplateRow(template: template)
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                }
            } else {
                VStack(spacing: Theme.Space.s) {
                    ForEach(model.sortedSchedules) { s in
                        ScheduleCard(schedule: s) { if model.requireFull(.schedules) { editing = ScheduleDraft(schedule: s, isNew: false) } }
                    }
                }
                .animation(Theme.Motion.smooth, value: model.sortedSchedules)
            }
        }
    }
}

private struct ScheduleCard: View {
    let schedule: Schedule
    let edit: () -> Void
    @Environment(AppModel.self) private var model

    private var isActive: Bool { model.activeSources.contains(.schedule(schedule.id)) }
    private var locked: Bool { !model.policy.canWeakenSchedule(schedule.id) }

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Space.m) {
            Button(action: edit) {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    HStack(spacing: Theme.Space.xs) {
                        Text(schedule.name).font(.headline).foregroundStyle(Theme.ink)
                        if isActive { BlockingBadge() }
                    }
                    Text(TimeText.range(schedule.start, schedule.end))
                        .font(.stillNumber(.title3))
                        .foregroundStyle(schedule.isEnabled ? Theme.ink : Theme.inkTertiary)
                    WeekdayStrip(days: schedule.weekdays)
                    Text(listNames)
                        .font(.footnote)
                        .foregroundStyle(Theme.inkSecondary)
                        .lineLimit(2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Edit schedule"))

            Toggle(isOn: Binding(get: { schedule.isEnabled && model.isFull }, set: { on in if model.requireFull(.schedules) { model.setSchedule(schedule.id, enabled: on) } })) {
                Text("On")
            }
            .labelsHidden()
            .toggleStyle(.still)
            .disabled(locked && schedule.isEnabled)
            .accessibilityLabel(Text("\(schedule.name) enabled"))
        }
        .stillCard()
        .opacity(schedule.isEnabled ? 1 : 0.7)
    }

    private var listNames: String {
        let names = schedule.listIDs.compactMap { model.state.list($0)?.name }
        return names.isEmpty ? String(localized: "No list") : names.joined(separator: ", ")
    }
}

/// Seven small day markers; selected days in brass.
struct WeekdayStrip: View {
    let days: Set<Weekday>
    var body: some View {
        HStack(spacing: 6) {
            ForEach(Weekday.ordered(for: .current), id: \.self) { d in
                Text(WeekdayText.veryShort(d))
                    .font(.caption2.weight(.semibold))
                    .frame(width: 20, height: 20)
                    .foregroundStyle(days.contains(d) ? Theme.onAccent : Theme.inkTertiary)
                    .background(days.contains(d) ? Theme.accent : Theme.surfaceRaised, in: .circle)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text(WeekdayText.summary(days)))
    }
}

enum ScheduleTemplate: CaseIterable {
    case work, evening, night

    var title: LocalizedStringResource {
        switch self { case .work: "Work hours"; case .evening: "Evening"; case .night: "Night" }
    }
    var icon: String {
        switch self { case .work: "briefcase"; case .evening: "sunset"; case .night: "moon.stars" }
    }

    func schedule(lists: [BlockList]) -> Schedule {
        let ids = Array(lists.prefix(1).map(\.id))
        return switch self {
        case .work: Schedule(name: String(localized: title), listIDs: ids, weekdays: Weekday.weekdays,
                             start: .init(hour: 9, minute: 0), end: .init(hour: 17, minute: 0))
        case .evening: Schedule(name: String(localized: title), listIDs: ids, weekdays: Weekday.everyDay,
                                start: .init(hour: 19, minute: 0), end: .init(hour: 22, minute: 0))
        case .night: Schedule(name: String(localized: title), listIDs: ids, weekdays: Weekday.everyDay,
                              start: .init(hour: 22, minute: 30), end: .init(hour: 7, minute: 0))
        }
    }

    static func blank(lists: [BlockList]) -> Schedule {
        Schedule(name: "", listIDs: Array(lists.prefix(1).map(\.id)), weekdays: Weekday.weekdays,
                 start: .init(hour: 9, minute: 0), end: .init(hour: 12, minute: 0))
    }
}

private struct TemplateRow: View {
    let template: ScheduleTemplate
    var body: some View {
        let s = template.schedule(lists: [])
        HStack(spacing: Theme.Space.m) {
            IconTile(template.icon)
            VStack(alignment: .leading, spacing: 2) {
                Text(template.title).font(.headline).foregroundStyle(Theme.ink)
                Text("\(WeekdayText.summary(s.weekdays)) · \(TimeText.range(s.start, s.end))")
                    .font(.subheadline).foregroundStyle(Theme.inkSecondary)
            }
            Spacer()
            Image(systemName: "plus.circle")
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
        }
        .stillCard()
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Create this schedule"))
    }
}

/// Shown on Rules when the trial is over (or never started): rules are kept but don't run.
private struct PausedBanner: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            Label {
                Text(model.state.schedules.isEmpty && model.state.limits.isEmpty
                     ? "Schedules and daily limits are part of the full version."
                     : "Your schedules and limits are saved but paused. They need the full version to run.")
            } icon: {
                Image(systemName: "pause.circle")
            }
            .font(.subheadline)
            .foregroundStyle(Theme.ink)
            .fixedSize(horizontal: false, vertical: true)
            Button { model.unlockReason = .schedules } label: {
                Label(model.license.canStartTrial ? "Try free for 7 days" : "See the full version", systemImage: "lock.open")
            }
            .buttonStyle(.stillSecondary)
        }
        .stillCard()
    }
}
