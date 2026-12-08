import StillBitCore
import StillBitDesign
import SwiftUI

struct ListsView: View {
    @Environment(AppModel.self) private var model
    @State private var editing: BlockList?
    @State private var creating = false

    var body: some View {
        ScrollView {
            if model.sortedLists.isEmpty {
                EmptyListsView { creating = true }
                    .padding(.top, Theme.Space.xxl)
            } else {
                LazyVStack(spacing: Theme.Space.s) {
                    ForEach(model.sortedLists) { list in
                        Button { editing = list } label: {
                            ListCard(list: list, isBlocking: model.policy.isListInActiveBlock(list.id))
                        }
                        .buttonStyle(CardPressStyle())
                    }
                }
                .padding(.horizontal, Theme.Space.m)
                .padding(.vertical, Theme.Space.s)
                .animation(Theme.Motion.smooth, value: model.sortedLists)
            }
        }
        .stillBackground()
        .navigationTitle("Lists")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { creating = true } label: { Image(systemName: "plus") }
                    .accessibilityLabel(Text("New list"))
            }
        }
        .sheet(isPresented: $creating) { ListEditorView(list: nil) }
        .sheet(item: $editing) { ListEditorView(list: $0) }
    }
}

private struct ListCard: View {
    let list: BlockList
    let isBlocking: Bool

    var body: some View {
        HStack(spacing: Theme.Space.m) {
            IconTile("square.stack.3d.up")
            VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                Text(list.name)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                Text(list.summary)
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSecondary)
            }
            Spacer(minLength: Theme.Space.xs)
            if isBlocking { BlockingBadge() }
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.inkTertiary)
                .accessibilityHidden(true)
        }
        .stillCard()
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Edit list"))
    }
}

/// "Blocking" chip used on cards.
struct BlockingBadge: View {
    var body: some View {
        Text("Blocking")
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .padding(.horizontal, Theme.Space.xs)
            .padding(.vertical, Theme.Space.xxs)
            .background(Theme.accentSoft, in: .capsule)
    }
}

/// Subtle press feedback for tappable cards.
struct CardPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Theme.Motion.snappy, value: configuration.isPressed)
    }
}

private struct EmptyListsView: View {
    var create: () -> Void

    var body: some View {
        VStack(spacing: Theme.Space.m) {
            StillMark(size: 64)
                .padding(.bottom, Theme.Space.s)
            Text("No lists yet")
                .font(.stillTitle)
                .foregroundStyle(Theme.ink)
            Text("A list groups the apps, categories and websites you want to block together, like “Social” or “Games”.")
                .font(.body)
                .foregroundStyle(Theme.inkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("Create a list", action: create)
                .buttonStyle(.stillPrimary)
                .padding(.top, Theme.Space.s)
        }
        .padding(.horizontal, Theme.Space.l)
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity)
    }
}
