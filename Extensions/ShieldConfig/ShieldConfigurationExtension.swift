import ManagedSettings
import ManagedSettingsUI
import UIKit

/// Builds StillBit's blocking screen.
final class ShieldConfigurationExtension: ShieldConfigurationDataSource {
    override func configuration(shielding application: Application) -> ShieldConfiguration {
        ShieldConfiguration()
    }
}
