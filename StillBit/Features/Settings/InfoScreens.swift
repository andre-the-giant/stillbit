import StillBitDesign
import SwiftUI

/// A Settings row that opens a screen: icon, title, chevron.
struct InfoRow<Destination: View>: View {
    let title: LocalizedStringResource
    let icon: String
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        NavigationLink(destination: destination) {
            HStack(spacing: Theme.Space.m) {
                IconTile(icon)
                Text(title).font(.headline).foregroundStyle(Theme.ink)
                Spacer(minLength: Theme.Space.xs)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.inkTertiary)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, Theme.Space.s)
            .contentShape(.rect)
        }
        .buttonStyle(PressScaleStyle())
    }
}

/// Shared layout for the three info screens.
private struct InfoPage<Content: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder let content: () -> Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Space.l) { content() }
                .padding(.horizontal, Theme.Space.m)
                .padding(.vertical, Theme.Space.m)
                .frame(maxWidth: 640, alignment: .leading)
                .frame(maxWidth: .infinity)
        }
        .stillBackground()
        .navigationTitle(Text(title))
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct InfoSection<Content: View>: View {
    let title: LocalizedStringResource
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Space.xs) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            content()
                .font(.body)
                .foregroundStyle(Theme.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: Credits

struct CreditsView: View {
    var body: some View {
        InfoPage(title: "Credits") {
            InfoSection(title: "Photos") {
                VStack(alignment: .leading, spacing: Theme.Space.s) {
                    Text("The backdrops are photos from Unsplash, used under the Unsplash License. Thank you to:")
                    VStack(alignment: .leading, spacing: Theme.Space.xs) {
                        ForEach(BackdropCatalog.photographers, id: \.self) { name in
                            Label { Text(verbatim: name).foregroundStyle(Theme.ink) } icon: {
                                Image(systemName: "camera.aperture").foregroundStyle(Theme.inkTertiary)
                            }
                        }
                    }
                    .stillCard()
                    Link(destination: URL(string: "https://unsplash.com")!) {
                        Label { Text(verbatim: "unsplash.com") } icon: { Image(systemName: "arrow.up.right") }
                    }
                    .buttonStyle(.stillQuiet)
                }
            }
            InfoSection(title: "Quotes") {
                Text("Each daily quote is shown with its author. Quotes come from their published works.")
            }
            InfoSection(title: "Typefaces") {
                Text("New York and SF Pro, by Apple.")
            }
            InfoSection(title: "Design and development") {
                Text(verbatim: "Your Web Squad")
            }
        }
    }
}

// MARK: Privacy

struct PrivacyView: View {
    var body: some View {
        InfoPage(title: "Privacy") {
            VStack(alignment: .leading, spacing: Theme.Space.s) {
                Image(systemName: "lock.shield")
                    .font(.largeTitle)
                    .foregroundStyle(Theme.ink)
                    .accessibilityHidden(true)
                Text("StillBit collects no data. Nothing leaves your iPhone.")
                    .font(.stillTitle)
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
            }
            InfoSection(title: "What stays on your iPhone") {
                Text("Your lists, schedules, daily limits, focus sessions and settings are stored only on this iPhone. The apps and websites you pick are saved as private tokens created by iOS: StillBit can't read their names or send them anywhere.")
            }
            InfoSection(title: "Screen Time data") {
                Text("Your usage statistics are computed by iOS and shown in a protected Apple view. StillBit can't export them, and never tries to.")
            }
            InfoSection(title: "Purchases") {
                Text("Apple handles the free trial and the purchase through the App Store. StillBit never sees your payment details or your Apple ID.")
            }
            InfoSection(title: "What StillBit doesn't do") {
                Text("No account. No ads. No analytics. No tracking. No third-party code. Nothing is sent to us or to anyone else.")
            }
            InfoSection(title: "Your control") {
                Text("Delete StillBit to erase all of its data and lift every block. You can also turn off its Screen Time access at any time in Settings › Screen Time.")
            }
            Text("StillBit is made by Your Web Squad LTD, Canada.")
                .font(.footnote)
                .foregroundStyle(Theme.inkTertiary)
        }
    }
}

// MARK: About

struct AboutView: View {
    var body: some View {
        InfoPage(title: "About") {
            VStack(spacing: Theme.Space.s) {
                StillMark(size: 72)
                Text(verbatim: "StillBit")
                    .font(.stillDisplay)
                    .foregroundStyle(Theme.ink)
                Text("Version \(Bundle.main.shortVersion) (\(Bundle.main.buildNumber))")
                    .font(.footnote)
                    .foregroundStyle(Theme.inkTertiary)
                Text("A calm Screen Time blocker, made to give you back your time.")
                    .font(.body)
                    .foregroundStyle(Theme.inkSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, Theme.Space.m)

            VStack(alignment: .leading, spacing: Theme.Space.m) {
                Image("YourWebSquadLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 26)
                    .accessibilityLabel(Text(verbatim: "Your Web Squad"))
                Text("We develop apps with respect for your privacy. No tracking, ever.")
                    .font(.body.weight(.medium))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Your Web Squad is a small studio in Canada. We make simple, honest apps: no subscriptions, no ads, and no data collected.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Link(destination: Website.home) {
                    Label { Text(verbatim: "yourwebsquad.com") } icon: { Image(systemName: "arrow.up.right") }
                }
                .buttonStyle(.stillQuiet)
                .accessibilityHint(Text("Opens our website in Safari."))
            }
            .stillCard()
        }
    }
}

extension Bundle {
    var buildNumber: String { infoDictionary?["CFBundleVersion"] as? String ?? "1" }
}

/// Pages on yourwebsquad.com. They live under /{locale}/apps/, in the app's current language.
enum Website {
    static let home = URL(string: "https://yourwebsquad.com")!

    /// "fr" when StillBit runs in French, "en" otherwise.
    static var locale: String { Bundle.main.preferredLocalizations.first == "fr" ? "fr" : "en" }

    static var apps: URL { home.appending(path: "\(locale)/apps/") }
}
