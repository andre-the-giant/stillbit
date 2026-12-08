import FamilyControls
import StillBitCore
import StillBitDesign
import StillBitScreenTime
import SwiftUI

/// Create or edit a block list: a name and a FamilyActivityPicker selection.
struct ListEditorView: View {
    let original: BlockList?

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var selection: FamilyActivitySelection
    @State private var showPicker = false
    @State private var confirmDelete = false
    @State private var strictWarning = false
    @FocusState private var nameFocused: Bool

    init(list: BlockList?) {
        original = list
        _name = State(initialValue: list?.name ?? "")
        _selection = State(initialValue: list.map { SelectionCoding.decode($0.selectionData) } ?? FamilyActivitySelection())
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var itemCount: Int {
        selection.applicationTokens.count + selection.categoryTokens.count + selection.webDomainTokens.count
    }
    private var canSave: Bool { !trimmedName.isEmpty && itemCount > 0 }
    private var isLocked: Bool { original.map { !model.policy.canWeakenList($0.id) } ?? false }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Space.l) {
                    nameSection
                    selectionSection
                    if isLocked { strictNote }
                    if original != nil { deleteButton }
                }
                .padding(Theme.Space.m)
            }
            .stillBackground()
            .navigationTitle(original == nil ? Text("New list") : Text("Edit list"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save).disabled(!canSave).fontWeight(.semibold)
                }
            }
            .familyActivityPicker(isPresented: $showPicker, selection: $selection)
            .confirmationDialog(Text("Delete “\(original?.name ?? "")”?"), isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete list", role: .destructive) {
                    if let id = original?.id { model.deleteList(id) }
                    dismiss()
                }
            } message: {
                Text("Schedules and limits that use this list will stop blocking it.")
            }
            .alert(Text("Strict mode is on"), isPresented: $strictWarning) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("This list is blocking right now. You can add apps to it, but not remove any until the block ends.")
            }
            .onAppear { if original == nil { nameFocused = true } }
        }
    }

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("Name")
            TextField(text: $name, prompt: Text("e.g. Social media")) { Text("Name") }
                .font(.title3)
                .focused($nameFocused)
                .submitLabel(.done)
                .padding(Theme.Space.m)
                .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.control, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous).strokeBorder(Theme.hairline))
            if trimmedName.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: Theme.Space.xs) {
                        ForEach(Self.suggestions, id: \.key) { suggestion in
                            Button { name = String(localized: suggestion) } label: {
                                Text(suggestion)
                                    .font(.subheadline)
                                    .padding(.horizontal, Theme.Space.s)
                                    .frame(minHeight: 44)
                                    .background(Theme.surfaceRaised, in: .capsule)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(Theme.inkSecondary)
                        }
                    }
                }
                .accessibilityLabel(Text("Name suggestions"))
            }
        }
    }

    static let suggestions: [LocalizedStringResource] = ["Social media", "Games", "News", "Video", "Shopping"]

    private var selectionSection: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            SectionLabel("Apps, categories and websites")
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                if itemCount == 0 {
                    Text("Nothing selected yet.")
                        .foregroundStyle(Theme.inkSecondary)
                } else {
                    SelectionPreview(selection: selection)
                    Text(BlockList(name: "", appCount: selection.applicationTokens.count,
                                   categoryCount: selection.categoryTokens.count,
                                   webDomainCount: selection.webDomainTokens.count).summary)
                        .font(.subheadline)
                        .foregroundStyle(Theme.inkSecondary)
                }
                Button { showPicker = true } label: {
                    if itemCount == 0 {
                        Label("Choose apps and websites", systemImage: "square.grid.2x2")
                    } else {
                        Label("Change selection", systemImage: "slider.horizontal.3")
                    }
                }
                    .buttonStyle(itemCount == 0 ? AnyButtonStyle(.stillPrimary) : AnyButtonStyle(.stillSecondary))
            }
            .stillCard()
        }
    }

    private var strictNote: some View {
        Label("Strict mode: while this list is blocking, you can add apps but not remove them.", systemImage: "lock.fill")
            .font(.callout)
            .foregroundStyle(Theme.inkSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var deleteButton: some View {
        Button(role: .destructive) { confirmDelete = true } label: {
            Label("Delete list", systemImage: "trash")
        }
        .buttonStyle(.stillDestructive)
        .disabled(isLocked)
        .padding(.top, Theme.Space.l)
    }

    private func save() {
        if let original, isLocked,
           !SelectionCoding.isSuperset(selection, of: SelectionCoding.decode(original.selectionData)) {
            strictWarning = true
            return
        }
        var list = original ?? BlockList(name: trimmedName)
        list.name = trimmedName
        list.selectionData = SelectionCoding.encode(selection)
        list.appCount = selection.applicationTokens.count
        list.categoryCount = selection.categoryTokens.count
        list.webDomainCount = selection.webDomainTokens.count
        model.saveList(list)
        dismiss()
    }
}

/// Icons of the selected apps, categories and websites (rendered by iOS; names stay private).
private struct SelectionPreview: View {
    let selection: FamilyActivitySelection
    private let maxShown = 12

    var body: some View {
        let apps = Array(selection.applicationTokens.prefix(maxShown))
        let categories = Array(selection.categoryTokens.prefix(max(0, maxShown - apps.count)))
        let shown = apps.count + categories.count
        let total = selection.applicationTokens.count + selection.categoryTokens.count
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 40), spacing: Theme.Space.s)], alignment: .leading, spacing: Theme.Space.s) {
            ForEach(apps, id: \.self) { token in
                Label(token).labelStyle(.iconOnly).frame(width: 40, height: 40)
            }
            ForEach(categories, id: \.self) { token in
                Label(token).labelStyle(.iconOnly).frame(width: 40, height: 40)
            }
            if total > shown {
                Text("+\(total - shown)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.inkSecondary)
                    .frame(width: 40, height: 40)
                    .background(Theme.surfaceRaised, in: .circle)
            }
        }
    }
}

/// Type-erased button style, to switch styles conditionally.
struct AnyButtonStyle: ButtonStyle {
    private let make: (Configuration) -> AnyView
    init<S: ButtonStyle>(_ style: S) { make = { AnyView(style.makeBody(configuration: $0)) } }
    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}
