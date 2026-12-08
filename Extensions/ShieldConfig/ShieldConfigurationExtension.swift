import ManagedSettings
import ManagedSettingsUI
import StillBitCore
import StillBitDesign
import UIKit

/// StillBit's blocking screen: brand mark, the app's name, a calm line, and "Close app".
/// The break button appears only when no strict block is active.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        make(name: application.localizedDisplayName)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        make(name: application.localizedDisplayName ?? category.localizedDisplayName)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        make(name: webDomain.domain)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        make(name: webDomain.domain ?? category.localizedDisplayName)
    }

    private func make(name: String?) -> ShieldConfiguration {
        let store = SharedStore.appGroup()
        let now = Date()
        let policy = StrictPolicy(state: store.loadState(), activeSources: store.appliedSources, now: now, calendar: .current)

        let title = name.map { String(localized: "\($0) is paused") } ?? String(localized: "Paused for now")
        var subtitle = ShieldCopy.message(at: now)
        if let end = store.widget?.activeEndsAt, end > now {
            subtitle += "\n\n" + String(localized: "Until \(end.formatted(.dateTime.hour().minute()))")
        }

        return ShieldConfiguration(
            backgroundBlurStyle: .systemChromeMaterial,
            backgroundColor: UIColor.Still.background,
            icon: ShieldMark.image,
            title: .init(text: title, color: UIColor.Still.ink),
            subtitle: .init(text: subtitle, color: UIColor.Still.inkSecondary),
            primaryButtonLabel: .init(text: String(localized: "Close app"), color: UIColor.Still.onAccent),
            primaryButtonBackgroundColor: UIColor.Still.accent,
            secondaryButtonLabel: policy.showsUnlockButton
                ? .init(text: String(localized: "Take a 15-min break"), color: UIColor.Still.accent)
                : nil
        )
    }
}

enum ShieldCopy {
    static func message(at date: Date) -> String {
        let messages = [
            String(localized: "Take a breath. This can wait."),
            String(localized: "You set this block for a reason."),
            String(localized: "Your attention is worth protecting."),
            String(localized: "Back to what you came here for."),
            String(localized: "Stillness is a skill. You're practicing it."),
        ]
        let index = Calendar.current.component(.minute, from: date) % messages.count
        return messages[index]
    }
}

/// The StillBit mark (ring and dot), drawn in code so no image asset is needed.
enum ShieldMark {
    static var image: UIImage {
        let size = CGSize(width: 120, height: 120)
        return UIGraphicsImageRenderer(size: size).image { ctx in
            let accent = UIColor.Still.accent.resolvedColor(with: UITraitCollection.current)
            accent.setStroke()
            accent.setFill()
            let line: CGFloat = 7
            ctx.cgContext.setLineWidth(line)
            ctx.cgContext.strokeEllipse(in: CGRect(origin: .zero, size: size).insetBy(dx: line / 2 + 4, dy: line / 2 + 4))
            let dot: CGFloat = 22
            ctx.cgContext.fillEllipse(in: CGRect(x: (size.width - dot) / 2, y: (size.height - dot) / 2, width: dot, height: dot))
        }
    }
}
