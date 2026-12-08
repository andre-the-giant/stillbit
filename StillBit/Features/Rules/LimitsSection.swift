import StillBitCore
import StillBitDesign
import SwiftUI

struct LimitsSection: View {
    @Environment(AppModel.self) private var model
    @State private var editing: LimitDraft?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.s) {
            HStack {
                Text("Daily limits")
                    .font(.stillTitle)
                    .foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button { if model.requireFull(.limits) { editing = LimitDraft(limit: newLimit(), isNew: true) } } label: {
                    Label("New daily limit", systemImage: "plus")
                }
                .buttonStyle(.stillRing)
                .disabled(model.sortedLists.isEmpty)
            }
            Text("A time budget per list. Once it's used up, the list is blocked until midnight.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)

            if model.sortedLimits.isEmpty {
                Button { if model.requireFull(.limits) { editing = LimitDraft(limit: newLimit(), isNew: true) } } label: {
                    HStack(spacing: Theme.Space.m) {
                        IconTile("hourglass")
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Add a daily limit").font(.headline).foregroundStyle(Theme.ink)
                            Text("For example, 30 minutes of social media a day.")
                                .font(.subheadline).foregroundStyle(Theme.inkSecondary)
                        }
                        Spacer()
                        Image(systemName: "plus.circle").font(.title3).foregroundStyle(Theme.accent).accessibilityHidden(true)
                    }
                    .stillCard()
                    .accessibilityElement(children: .combine)
                }
                .buttonStyle(PressScaleStyle())
                .disabled(model.sortedLists.isEmpty)
            } else {
                VStack(spacing: Theme.Space.s) {
                    ForEach(model.sortedLimits) { limit in
                        LimitCard(limit: limit) { if model.requireFull(.limits) { editing = LimitDraft(limit: limit, isNew: false) } }
                    }
                }
                .animation(Theme.Motion.smooth, value: model.sortedLimits)
            }
        }
        .sheet(item: $editing) { LimitEditorView(draft: $0) }
    }

    private func newLimit() -> DailyLimit {
        let used = Set(model.state.limits.map(\.listID))
        let list = model.sortedLists.first { !used.contains($0.id) } ?? model.sortedLists.first
        return DailyLimit(listID: list?.id ?? UUID(), budgetMinutes: 30)
    }
}

struct LimitDraft: Identifiable {
    var limit: DailyLimit
    var isNew: Bool
    var id: UUID { limit.id }
}

private struct LimitCard: View {
    let limit: DailyLimit
    let edit: () -> Void
    @Environment(AppModel.self) private var model

    private var reached: LimitStatus? { model.reachedToday(limit) }
    private var locked: Bool { !model.policy.canWeakenLimit(limit.id) }

    var body: some View {
        HStack(alignment: .top, spacing: Theme.Space.m) {
            Button(action: edit) {
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    HStack(spacing: Theme.Space.xs) {
                        Text(model.state.list(limit.listID)?.name ?? String(localized: "No list"))
                            .font(.headline).foregroundStyle(Theme.ink)
                        if reached != nil && limit.isEnabled { BlockingBadge() }
                    }
                    Text("\(DurationText.minutes(limit.budgetMinutes)) a day")
                        .font(.stillNumber(.title3))
                        .foregroundStyle(limit.isEnabled ? Theme.ink : Theme.inkTertiary)
                    if let reached, limit.isEnabled {
                        Text("Used up at \(reached.reachedAt, format: .dateTime.hour().minute()). Resets at midnight.")
                            .font(.footnote).foregroundStyle(Theme.inkSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Edit limit"))

            Toggle(isOn: Binding(get: { limit.isEnabled && model.isFull }, set: { on in if model.requireFull(.limits) { model.setLimit(limit.id, enabled: on) } })) { Text("On") }
                .labelsHidden()
                .toggleStyle(.still)
                .disabled(locked && limit.isEnabled)
                .accessibilityLabel(Text("Limit enabled"))
        }
        .stillCard()
        .opacity(limit.isEnabled ? 1 : 0.7)
    }
}

struct LimitEditorView: View {
    let isNew: Bool
    let original: DailyLimit
    @State private var limit: DailyLimit
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    init(draft: LimitDraft) {
        isNew = draft.isNew
        original = draft.limit
        _limit = State(initialValue: draft.limit)
    }

    private var policy: StrictPolicy { model.policy }
    private var locked: Bool { !isNew && !policy.canWeakenLimit(limit.id) }
    private var duplicate: Bool { model.state.limits.contains { $0.listID == limit.listID && $0.id != limit.id } }
    private var listExists: Bool { model.state.list(limit.listID) != nil }
    private var budgetAllowed: Bool { isNew || policy.canChangeBudget(of: original, to: limit.budgetMinutes) }
    private var canSave: Bool { listExists && !duplicate && budgetAllowed && LimitRule.isValidBudget(limit.budgetMinutes) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    if locked {
                        Label("Strict mode: this limit is blocking right now. You can lower the budget, but not raise it or turn it off until midnight.", systemImage: "lock.fill")
                            .font(.callout).foregroundStyle(Theme.inkSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .stillCard()
                    }
                    listSection.disabled(locked)
                    budgetSection
                    Label("Usage so far today is shown in Stats. iOS doesn't share it with StillBit.", systemImage: "info.circle")
                        .font(.footnote).foregroundStyle(Theme.inkTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                    if !isNew {
                        Button(role: .destructive) { confirmDelete = true } label: {
                            Label("Delete limit", systemImage: "trash")
                        }
                        .buttonStyle(.stillDestructive)
                        .disabled(locked)
                    }
                }
                .padding(Theme.Space.m)
            }
            .stillBackground()
            .navigationTitle(isNew ? Text("New daily limit") : Text("Edit limit"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { if model.saveLimit(limit) { dismiss() } }
                        .fontWeight(.semibold)
                        .disabled(!canSave)
                }
            }
            .confirmationDialog(Text("Delete this limit?"), isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete limit", role: .destructive) {
                    model.deleteLimit(limit.id)
                    dismiss()
                }
            }
        }
    }

    private var listSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("List")
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                FlowLayout(spacing: Theme.Space.xs) {
                    ForEach(model.sortedLists) { list in
                        DotChip(list.name, isOn: limit.listID == list.id) { limit.listID = list.id }
                    }
                }
                if duplicate {
                    Label("This list already has a daily limit.", systemImage: "exclamationmark.circle")
                        .font(.footnote).foregroundStyle(Theme.danger)
                }
            }
            .stillCard()
        }
    }

    private var budgetSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("Daily budget")
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                Text(DurationText.minutes(limit.budgetMinutes))
                    .font(.stillNumber(.largeTitle))
                    .foregroundStyle(Theme.ink)
                    .contentTransition(.numericText(value: Double(limit.budgetMinutes)))
                    .animation(Theme.Motion.snappy, value: limit.budgetMinutes)
                    .accessibilityHidden(true)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Theme.Space.xs) {
                        ForEach(LimitRule.presets, id: \.self) { m in
                            DotChip(DurationText.minutes(m), isOn: limit.budgetMinutes == m) { limit.budgetMinutes = m }
                                .disabled(!isNew && !policy.canChangeBudget(of: original, to: m))
                        }
                    }
                }
                StillStepper(value: $limit.budgetMinutes,
                             in: LimitRule.minimumBudget...(locked ? original.budgetMinutes : LimitRule.maximumBudget),
                             step: LimitRule.budgetStep, format: DurationText.minutes)
                    .accessibilityLabel(Text("Daily budget"))
            }
            .stillCard()
        }
    }
}
