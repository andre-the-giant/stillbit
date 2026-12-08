import StillBitDesign
import SwiftUI

/// User guide: a list of topics, each opening a short page.
struct GuideView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    StillMark(size: 40)
                    Text("User guide")
                        .font(.stillDisplay)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text("Everything StillBit can do, in a few minutes.")
                        .font(.body)
                        .foregroundStyle(Theme.inkSecondary)
                }
                .padding(.top, Theme.Space.s)

                VStack(spacing: Theme.Space.s) {
                    ForEach(Guide.topics) { topic in
                        NavigationLink {
                            GuideTopicView(topic: topic)
                        } label: {
                            GuideRow(topic: topic)
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                }
            }
            .padding(.horizontal, Theme.Space.m)
            .padding(.bottom, Theme.Space.l)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .stillBackground()
        .navigationTitle(Text("User guide"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct GuideRow: View {
    let topic: GuideTopic

    var body: some View {
        HStack(spacing: Theme.Space.m) {
            IconTile(topic.icon)
            VStack(alignment: .leading, spacing: 2) {
                Text(topic.title).font(.headline).foregroundStyle(Theme.ink)
                Text(topic.summary).font(.subheadline).foregroundStyle(Theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: Theme.Space.xs)
            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.inkTertiary)
                .accessibilityHidden(true)
        }
        .stillCard()
        .accessibilityElement(children: .combine)
    }
}

struct GuideTopicView: View {
    let topic: GuideTopic

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) {
                IconTile(topic.icon)
                VStack(alignment: .leading, spacing: Theme.Space.xs) {
                    Text(topic.title)
                        .font(.stillDisplay)
                        .foregroundStyle(Theme.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(topic.summary)
                        .font(.title3)
                        .foregroundStyle(Theme.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(Array(topic.blocks.enumerated()), id: \.offset) { _, block in
                    BlockView(block: block)
                }
            }
            .padding(.horizontal, Theme.Space.l)
            .padding(.vertical, Theme.Space.m)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .stillBackground()
        .navigationTitle(Text(topic.title))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct BlockView: View {
    let block: GuideTopic.Block

    var body: some View {
        switch block {
        case .paragraph(let text):
            Text(text)
                .font(.body)
                .foregroundStyle(Theme.ink)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

        case .steps(let steps):
            VStack(alignment: .leading, spacing: Theme.Space.m) {
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .firstTextBaseline, spacing: Theme.Space.s) {
                        // Step number in a ring: the brand's ring-and-dot language.
                        Text("\(index + 1)")
                            .font(.footnote.weight(.bold).monospacedDigit())
                            .foregroundStyle(Theme.ink)
                            .frame(width: 28, height: 28)
                            .overlay(Circle().strokeBorder(Theme.inkTertiary.opacity(0.6), lineWidth: 1.5))
                            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 5 }
                            .accessibilityHidden(true)
                        Text(step)
                            .font(.body)
                            .foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(Text("Step \(index + 1) of \(steps.count)") + Text(verbatim: ". ") + Text(step))
                }
            }
            .stillCard()

        case .tip(let text):
            HStack(alignment: .top, spacing: Theme.Space.s) {
                Image(systemName: "circle.circle")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
                Text(text)
                    .font(.callout)
                    .foregroundStyle(Theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(Theme.Space.m)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.accentSoft, in: .rect(cornerRadius: Theme.Radius.control, style: .continuous))
            .accessibilityElement(children: .combine)

        case .question(let question, let answer):
            VStack(alignment: .leading, spacing: Theme.Space.xxs) {
                Text(question)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(answer)
                    .font(.body)
                    .foregroundStyle(Theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
