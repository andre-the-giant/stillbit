import SwiftUI

// MARK: Buttons
//
// StillBit's buttons are built from the brand mark: a ring around a still dot.
// Primary: filled capsule with a "dot" holding the icon; a ring ripples out of it on press.
// Secondary: same shape, with an empty ring. Labels are New York, left-aligned.
// Always give these buttons a Label with an SF Symbol: the icon sits in the dot.

public struct StillButtonStyle: ButtonStyle {
    public enum Kind { case primary, secondary, destructive }
    let kind: Kind
    public init(_ kind: Kind) { self.kind = kind }

    public func makeBody(configuration: Configuration) -> some View {
        StillButtonBody(configuration: configuration, kind: kind)
    }
}

private struct StillButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let kind: StillButtonStyle.Kind
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = 0

    private var fill: Color {
        switch kind {
        case .primary: Theme.accent
        case .secondary: Theme.surface
        case .destructive: Theme.danger.opacity(0.1)
        }
    }
    private var foreground: Color {
        switch kind {
        case .primary: Theme.onAccent
        case .secondary: Theme.ink
        case .destructive: Theme.danger
        }
    }

    var body: some View {
        let pressed = configuration.isPressed
        let rippleColor = foreground
        HStack(spacing: Theme.Space.s) {
            // The "dot": filled on primary, an empty ring on secondary, holding the icon.
            ZStack {
                if kind == .primary {
                    Circle().fill(foreground.opacity(0.16))
                } else {
                    Circle().strokeBorder(foreground.opacity(0.45), lineWidth: 1.5)
                }
                configuration.label
                    .labelStyle(.iconOnly)
                    .font(.subheadline.weight(.bold))
            }
            .frame(width: 34, height: 34)
            .scaleEffect(pressed && !reduceMotion ? 1.1 : 1)
            // Ripple: a ring leaves the dot each time the button is pressed.
            .keyframeAnimator(initialValue: 0.0, trigger: pulse) { content, t in
                content.overlay {
                    Circle()
                        .stroke(rippleColor.opacity(0.55 * (1 - t)), lineWidth: 1.5)
                        .scaleEffect(1 + t * 0.9)
                        .opacity(t == 0 ? 0 : 1)
                }
            } keyframes: { _ in
                LinearKeyframe(0.0, duration: 0.001)
                CubicKeyframe(1.0, duration: 0.5)
            }

            configuration.label
                .labelStyle(.titleOnly)
                .font(.system(.headline, design: .serif, weight: .semibold))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .foregroundStyle(foreground)
        .padding(.leading, Theme.Space.xs + 2)
        .padding(.trailing, Theme.Space.l)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(fill, in: .capsule)
        .overlay {
            if kind == .secondary { Capsule().strokeBorder(Theme.hairline, lineWidth: 1) }
        }
        .opacity(isEnabled ? (pressed ? 0.92 : 1) : 0.4)
        .scaleEffect(pressed ? 0.98 : 1)
        .animation(Theme.Motion.snappy, value: pressed)
        .contentShape(.capsule)
        .onChange(of: pressed) { _, isPressed in
            if isPressed && !reduceMotion { pulse += 1 }
        }
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: pressed) { _, new in new }
    }
}

/// Text action: semibold label with an underline that draws in on press.
public struct QuietButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.ink)
            .padding(.bottom, 3)
            .overlay(alignment: .bottomLeading) {
                Capsule()
                    .fill(Theme.ink.opacity(0.6))
                    .frame(height: 1.5)
                    .scaleEffect(x: configuration.isPressed ? 1 : 0.25, anchor: .leading)
                    .animation(Theme.Motion.snappy, value: configuration.isPressed)
            }
            .frame(minHeight: 44)
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(.rect)
    }
}

/// Round icon button: an icon inside a hairline ring.
public struct RingIconButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.body.weight(.semibold))
            .foregroundStyle(Theme.ink)
            .frame(width: 40, height: 40)
            .background(Circle().fill(configuration.isPressed ? Theme.surfaceRaised : .clear))
            .overlay(Circle().strokeBorder(Theme.hairline, lineWidth: 1))
            .frame(width: 44, height: 44)
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(Theme.Motion.snappy, value: configuration.isPressed)
            .contentShape(.circle)
    }
}

public extension ButtonStyle where Self == StillButtonStyle {
    static var stillPrimary: StillButtonStyle { .init(.primary) }
    static var stillSecondary: StillButtonStyle { .init(.secondary) }
    static var stillDestructive: StillButtonStyle { .init(.destructive) }
}
public extension ButtonStyle where Self == QuietButtonStyle { static var stillQuiet: QuietButtonStyle { .init() } }
public extension ButtonStyle where Self == RingIconButtonStyle { static var stillRing: RingIconButtonStyle { .init() } }

// MARK: Chips

/// A selectable capsule with the brand mark: empty ring when off, filled dot when on
/// (selection is visible without relying on color).
public struct DotChip: View {
    let title: String
    let isOn: Bool
    let action: () -> Void

    public init(_ title: String, isOn: Bool, action: @escaping () -> Void) {
        self.title = title; self.isOn = isOn; self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: Theme.Space.xs) {
                ZStack {
                    Circle().strokeBorder(isOn ? Theme.onAccent : Theme.inkTertiary, lineWidth: 1.5)
                    Circle().fill(isOn ? Theme.onAccent : .clear).padding(3.5)
                        .scaleEffect(isOn ? 1 : 0.2)
                }
                .frame(width: 14, height: 14)
                Text(title)
                    .font(.subheadline.weight(isOn ? .semibold : .medium))
                    .lineLimit(1)
            }
            .foregroundStyle(isOn ? Theme.onAccent : Theme.ink)
            .padding(.horizontal, Theme.Space.m)
            .frame(minHeight: 44)
            .background(isOn ? Theme.accent : Theme.surfaceRaised, in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(PressScaleStyle())
        .animation(Theme.Motion.snappy, value: isOn)
        .accessibilityAddTraits(isOn ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: isOn)
    }
}

/// Subtle press feedback for custom tappable views.
public struct PressScaleStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(Theme.Motion.snappy, value: configuration.isPressed)
    }
}

// MARK: Switch

/// Switch in the brand language: the knob is an empty ring when off and a dot when on.
public struct StillToggleStyle: ToggleStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Theme.Space.s) {
            configuration.label
            Spacer(minLength: 0)
            StillSwitchTrack(isOn: configuration.isOn)
                .onTapGesture { configuration.isOn.toggle() }
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityValue(Text(configuration.isOn ? "1" : "0"))
        .accessibilityAction { configuration.isOn.toggle() }
    }
}

private struct StillSwitchTrack: View {
    let isOn: Bool
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? Theme.toggleOn : Theme.surfaceRaised)
                .overlay(Capsule().strokeBorder(isOn ? .clear : Theme.hairline, lineWidth: 1))
            ZStack {
                Circle().fill(.white).shadow(color: .black.opacity(0.18), radius: 2, y: 1)
                if isOn {
                    Circle().fill(Theme.toggleOn).frame(width: 8, height: 8).transition(.scale)
                } else {
                    Circle().strokeBorder(Color(light: 0x94A3B8, dark: 0x94A3B8), lineWidth: 1.5)
                        .frame(width: 12, height: 12).transition(.scale)
                }
            }
            .frame(width: 26, height: 26)
            .padding(3)
        }
        .frame(width: 52, height: 32)
        .frame(minWidth: 52, minHeight: 44)
        .opacity(isEnabled ? 1 : 0.45)
        .animation(Theme.Motion.snappy, value: isOn)
        .sensoryFeedback(.selection, trigger: isOn)
    }
}

public extension ToggleStyle where Self == StillToggleStyle { static var still: StillToggleStyle { .init() } }

// MARK: Stepper

/// − value + with ring buttons. Adjustable for VoiceOver (swipe up/down).
public struct StillStepper: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let step: Int
    let format: (Int) -> String

    public init(value: Binding<Int>, in range: ClosedRange<Int>, step: Int, format: @escaping (Int) -> String) {
        _value = value; self.range = range; self.step = step; self.format = format
    }

    public var body: some View {
        HStack(spacing: Theme.Space.m) {
            Button { change(-step) } label: { Label("−", systemImage: "minus") }
                .buttonStyle(.stillRing)
                .disabled(value - step < range.lowerBound)
            Text(format(value))
                .font(.stillNumber(.title2))
                .foregroundStyle(Theme.ink)
                .contentTransition(.numericText(value: Double(value)))
                .animation(Theme.Motion.snappy, value: value)
                .frame(maxWidth: .infinity)
            Button { change(step) } label: { Label("+", systemImage: "plus") }
                .buttonStyle(.stillRing)
                .disabled(value + step > range.upperBound)
        }
        .accessibilityElement()
        .accessibilityValue(Text(format(value)))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: change(step)
            case .decrement: change(-step)
            @unknown default: break
            }
        }
        .sensoryFeedback(.selection, trigger: value)
    }

    private func change(_ delta: Int) {
        value = min(max(value + delta, range.lowerBound), range.upperBound)
    }
}

// MARK: Segmented

/// Two or three options with a sliding capsule, replacing the system segmented control.
public struct StillSegmented<Tag: Hashable>: View {
    let options: [(title: LocalizedStringKey, tag: Tag)]
    @Binding var selection: Tag
    @Namespace private var space

    public init(_ options: [(title: LocalizedStringKey, tag: Tag)], selection: Binding<Tag>) {
        self.options = options; _selection = selection
    }

    public var body: some View {
        HStack(spacing: 0) {
            ForEach(options.indices, id: \.self) { i in
                let option = options[i]
                let isOn = option.tag == selection
                Button { selection = option.tag } label: {
                    Text(option.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isOn ? Theme.onAccent : Theme.inkSecondary)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background {
                            if isOn {
                                Capsule().fill(Theme.accent).matchedGeometryEffect(id: "pill", in: space)
                            }
                        }
                        .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(3)
        .background(Theme.surfaceRaised, in: .capsule)
        .animation(Theme.Motion.smooth, value: selection)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: Surfaces

public struct CardModifier: ViewModifier {
    var padding: CGFloat
    @Environment(\.colorScheme) private var scheme

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: shape)
            .overlay(shape.strokeBorder(Theme.hairline, lineWidth: scheme == .dark ? 1 : 0))
            .shadow(color: .black.opacity(scheme == .dark ? 0 : 0.05), radius: 14, y: 6)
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

/// Hold for `duration` seconds: the ring around the dot fills, then the capsule floods with the accent.
/// Letting go early resets it. VoiceOver users confirm with a regular activation.
public struct HoldToConfirmButton: View {
    let title: LocalizedStringKey
    let systemImage: String
    let duration: Double
    let action: () -> Void

    @State private var progress: CGFloat = 0
    @State private var done = false
    @GestureState private var pressing = false

    public init(_ title: LocalizedStringKey, systemImage: String = "lock.fill", duration: Double = 1.6,
                action: @escaping () -> Void) {
        self.title = title; self.systemImage = systemImage; self.duration = duration; self.action = action
    }

    public var body: some View {
        HStack(spacing: Theme.Space.s) {
            ZStack {
                Circle().strokeBorder(Theme.ink.opacity(0.25), lineWidth: 2)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(done ? Theme.onAccent : Theme.ink, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .padding(1)
                Image(systemName: systemImage)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(done ? Theme.onAccent : Theme.ink)
            }
            .frame(width: 34, height: 34)
            Text(title)
                .font(.system(.headline, design: .serif, weight: .semibold))
                .foregroundStyle(done ? Theme.onAccent : Theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.leading, Theme.Space.xs + 2)
        .padding(.trailing, Theme.Space.l)
        .frame(maxWidth: .infinity, minHeight: 56)
        .background(done ? Theme.accent : Theme.surface, in: .capsule)
        .overlay(Capsule().strokeBorder(Theme.hairline, lineWidth: done ? 0 : 1))
        .contentShape(.capsule)
        .scaleEffect(pressing ? 0.98 : 1)
        .animation(Theme.Motion.snappy, value: pressing)
        .animation(Theme.Motion.smooth, value: done)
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

// MARK: Glass (on photos)

public struct GlassCardModifier: ViewModifier {
    var padding: CGFloat
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if reduceTransparency {
                    shape.fill(Theme.surface)
                } else {
                    shape.fill(.ultraThinMaterial)
                }
            }
            .overlay(shape.strokeBorder(.white.opacity(reduceTransparency ? 0 : 0.14), lineWidth: 1))
    }
}

public extension View {
    /// Frosted card for content placed over a photo. Solid under Reduce Transparency.
    func stillGlassCard(padding: CGFloat = Theme.Space.l) -> some View { modifier(GlassCardModifier(padding: padding)) }
}
