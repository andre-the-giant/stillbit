import StillBitCore
import StillBitDesign
import SwiftUI

struct ScheduleEditorView: View {
    let isNew: Bool
    @State private var schedule: Schedule
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    init(draft: ScheduleDraft) {
        isNew = draft.isNew
        _schedule = State(initialValue: draft.schedule)
    }

    private var issues: [ScheduleRule.Issue] { ScheduleRule.validate(schedule) }
    private var locked: Bool { !isNew && !model.policy.canWeakenSchedule(schedule.id) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    if locked { lockedNote }
                    nameField
                    timeSection
                    daysSection
                    listsSection
                    if !isNew {
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Label("Delete schedule", systemImage: "trash")
                        }
                        .buttonStyle(.stillDestructive)
                        .disabled(locked)
                    }
                }
                .disabled(locked)
                .padding(Theme.Space.m)
            }
            .stillBackground()
            .navigationTitle(isNew ? Text("New schedule") : Text("Edit schedule"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if model.saveSchedule(schedule) { dismiss() }
                    }
                    .fontWeight(.semibold)
                    .disabled(!issues.isEmpty || locked)
                }
            }
            .confirmationDialog(Text("Delete “\(schedule.name)”?"), isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete schedule", role: .destructive) {
                    model.deleteSchedule(schedule.id)
                    dismiss()
                }
            }
        }
    }

    private var lockedNote: some View {
        Label("Strict mode: this schedule is blocking right now and can't be changed until it ends.", systemImage: "lock.fill")
            .font(.callout)
            .foregroundStyle(Theme.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)
            .stillCard()
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("Name")
            TextField(text: $schedule.name, prompt: Text("e.g. Deep work")) { Text("Name") }
                .font(.title3)
                .padding(Theme.Space.m)
                .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.control, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous).strokeBorder(Theme.hairline))
        }
    }

    private var timeSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("Time")
            VStack(spacing: 0) {
                timeRow(title: "Starts", time: $schedule.start)
                Divider().overlay(Theme.hairline)
                timeRow(title: "Ends", time: $schedule.end)
                if schedule.isOvernight {
                    Label("Ends the next day.", systemImage: "moon")
                        .font(.footnote)
                        .foregroundStyle(Theme.inkSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, Theme.Space.xs)
                }
                if issues.contains(.tooShort) {
                    issueText("A schedule must last at least 15 minutes.")
                }
            }
            .stillCard()
        }
    }

    private func timeRow(title: LocalizedStringKey, time: Binding<TimeOfDay>) -> some View {
        DatePicker(selection: Binding(
            get: { TimeText.date(time.wrappedValue) },
            set: { time.wrappedValue = TimeOfDay($0, calendar: .current) }),
            displayedComponents: .hourAndMinute) {
            Text(title).font(.body).foregroundStyle(Theme.ink)
        }
        .frame(minHeight: 44)
    }

    private var daysSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("Days")
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                HStack(spacing: Theme.Space.xxs) {
                    ForEach(Weekday.ordered(for: .current), id: \.self) { d in
                        let on = schedule.weekdays.contains(d)
                        Button {
                            if on { schedule.weekdays.remove(d) } else { schedule.weekdays.insert(d) }
                        } label: {
                            Text(WeekdayText.veryShort(d))
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: 44)
                                .foregroundStyle(on ? Theme.onAccent : Theme.ink)
                                .background(on ? Theme.accent : .clear, in: .circle)
                                .overlay(Circle().strokeBorder(on ? .clear : Theme.inkTertiary.opacity(0.5), lineWidth: 1.5))
                        }
                        .buttonStyle(PressScaleStyle())
                        .accessibilityLabel(Text(WeekdayText.full(d)))
                        .accessibilityAddTraits(on ? .isSelected : [])
                        .sensoryFeedback(.selection, trigger: on)
                    }
                }
                HStack(spacing: Theme.Space.xs) {
                    DotChip(String(localized: "Weekdays"), isOn: schedule.weekdays == Weekday.weekdays) { schedule.weekdays = Weekday.weekdays }
                    DotChip(String(localized: "Weekends"), isOn: schedule.weekdays == Weekday.weekend) { schedule.weekdays = Weekday.weekend }
                    DotChip(String(localized: "Every day"), isOn: schedule.weekdays == Weekday.everyDay) { schedule.weekdays = Weekday.everyDay }
                }
                if issues.contains(.noWeekday) { issueText("Choose at least one day.") }
            }
            .stillCard()
        }
    }

    private var listsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("Block")
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                if model.sortedLists.isEmpty {
                    Text("Create a list of apps to block first.").foregroundStyle(Theme.inkSecondary)
                } else {
                    FlowLayout(spacing: Theme.Space.xs) {
                        ForEach(model.sortedLists) { list in
                            DotChip(list.name, isOn: schedule.listIDs.contains(list.id)) {
                                if let i = schedule.listIDs.firstIndex(of: list.id) { schedule.listIDs.remove(at: i) } else { schedule.listIDs.append(list.id) }
                            }
                        }
                    }
                }
                if issues.contains(.noList) { issueText("Choose at least one list.") }
            }
            .stillCard()
        }
    }

    private func issueText(_ text: LocalizedStringKey) -> some View {
        Label(text, systemImage: "exclamationmark.circle")
            .font(.footnote)
            .foregroundStyle(Theme.danger)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, Theme.Space.xxs)
    }
}
