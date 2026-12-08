import SwiftUI

// MARK: Buttons

/// Filled brass capsule. The one primary action of a screen.
public struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.onAccent)
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, Theme.Space.l)
            .background(Theme.accent.opacity(isEnabled ? 1 : 0.4), in: .capsule)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .animation(Theme.Motion.snappy, value: configuration.isPressed)
            .contentShape(.capsule)
    }
}

/// Quiet outlined capsule for secondary actions.
public struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.ink.opacity(isEnabled ? 1 : 0.4))
            .frame(maxWidth: .infinity, minHeight: 54)
            .padding(.horizontal, Theme.Space.l)
            .background(Theme.surface, in: .capsule)
            .overlay(Capsule().strokeBorder(Theme.hairline, lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.8 : 1)
            .animation(Theme.Motion.snappy, value: configuration.isPressed)
            .contentShape(.capsule)
    }
}

/// Text-only action in the accent color.
public struct QuietButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .frame(minHeight: 44)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(.rect)
    }
}

public extension ButtonStyle where Self == PrimaryButtonStyle { static var stillPrimary: PrimaryButtonStyle { .init() } }
public extension ButtonStyle where Self == SecondaryButtonStyle { static var stillSecondary: SecondaryButtonStyle { .init() } }
public extension ButtonStyle where Self == QuietButtonStyle { static var stillQuiet: QuietButtonStyle { .init() } }

// MARK: Surfaces

public struct CardModifier: ViewModifier {
    var padding: CGFloat
    public func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: .rect(cornerRadius: Theme.Radius.card, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous).strokeBorder(Theme.hairline, lineWidth: 1))
    }
}

public extension View {
    /// A continuous-corner surface with a hairline border.
    func stillCard(padding: CGFloat = Theme.Space.m) -> some View { modifier(CardModifier(padding: padding)) }

    /// The app background, edge to edge.
    func stillBackground() -> some View { background(Theme.background.ignoresSafeArea()) }
}

/// Small uppercase-free section label, secondary ink.
public struct SectionLabel: View {
    let text: LocalizedStringKey
    public init(_ text: LocalizedStringKey) { self.text = text }
    public var body: some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.inkTertiary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// An icon in a soft brass tile, for feature rows.
public struct IconTile: View {
    let systemName: String
    public init(_ systemName: String) { self.systemName = systemName }
    public var body: some View {
        Image(systemName: systemName)
            .font(.title3.weight(.medium))
            .foregroundStyle(Theme.accent)
            .frame(width: 44, height: 44)
            .background(Theme.accentSoft, in: .rect(cornerRadius: Theme.Radius.chip, style: .continuous))
            .accessibilityHidden(true)
    }
}

// MARK: Brand mark

/// The StillBit mark: a quiet ring around a single still dot.
/// When `breathing` is on, the ring slowly expands and settles (off under Reduce Motion).
public struct StillMark: View {
    var size: CGFloat
    var breathing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(size: CGFloat = 96, breathing: Bool = false) {
        self.size = size; self.breathing = breathing
    }

    public var body: some View {
        ZStack {
            if breathing && !reduceMotion {
                PhaseAnimator([false, true]) { expanded in
                    Circle()
                        .stroke(Theme.accent.opacity(expanded ? 0.0 : 0.35), lineWidth: size * 0.03)
                        .scaleEffect(expanded ? 1.35 : 1.0)
                } animation: { expanded in
                    expanded ? .easeOut(duration: 3.2) : .linear(duration: 0.01)
                }
            }
            Circle()
                .stroke(Theme.accent, lineWidth: size * 0.06)
            Circle()
                .fill(Theme.accent)
                .frame(width: size * 0.18, height: size * 0.18)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: Hold to confirm

/// A primary button that must be held for `duration` seconds. The fill shows progress;
/// letting go early resets it. VoiceOver users confirm with a regular activation.
public struct HoldToConfirmButton: View {
    let title: LocalizedStringKey
    let duration: Double
    let action: () -> Void

    @State private var progress: CGFloat = 0
    @State private var holding = false
    @State private var done = false
    @GestureState private var pressing = false

    public init(_ title: LocalizedStringKey, duration: Double = 1.6, action: @escaping () -> Void) {
        self.title = title; self.duration = duration; self.action = action
    }

    public var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Theme.accent.opacity(0.25))
            GeometryReader { geo in
                Capsule().fill(Theme.accent)
                    .frame(width: max(geo.size.height, geo.size.width * progress))
                    .opacity(progress > 0 ? 1 : 0)
            }
            Text(title)
                .font(.headline)
                .foregroundStyle(progress > 0.5 ? Theme.onAccent : Theme.ink)
                .frame(maxWidth: .infinity)
        }
        .frame(minHeight: 54)
        .contentShape(.capsule)
        .scaleEffect(pressing ? 0.98 : 1)
        .animation(Theme.Motion.snappy, value: pressing)
        .gesture(
            LongPressGesture(minimumDuration: duration)
                .updating($pressing) { value, state, _ in state = value }
                .onEnded { _ in finish() }
        )
        .onChange(of: pressing) { _, isPressing in
            if isPressing {
                withAnimation(.linear(duration: duration)) { progress = 1 }
            } else if !done {
                withAnimation(Theme.Motion.exit) { progress = 0 }
            }
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: done) { _, new in new }
        .accessibilityElement()
        .accessibilityLabel(Text(title))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { finish() }
    }

    private func finish() {
        done = true
        progress = 1
        action()
    }
}
