import DeviceActivity
import ManagedSettings
import FamilyControls
import Foundation

/// Monitors device activity schedules to apply/remove app shields.
/// Runs in a separate process — keep it lightweight.
class HushDeviceActivityMonitor: DeviceActivityMonitor {
    private let store = ManagedSettingsStore(named: .init("hush"))
    private let defaults = SharedKeys.sharedDefaults

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)

        let name = activity.rawValue
        if name.hasPrefix("work-") {
            applyShieldsFromSharedState()
        } else if name.hasPrefix("break-") || name == "longbreak" {
            removeShields()
        }
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        // Cleanup handled by the next interval's start or session end.
    }

    /// Reads the active profile's blocked apps from shared UserDefaults and applies shields.
    private func applyShieldsFromSharedState() {
        guard let data = defaults.data(forKey: SharedKeys.activeProfileBlockedApps),
              let selection = try? JSONDecoder().decode(
                  FamilyActivitySelection.self, from: data
              ) else { return }

        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil
            : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil
            : ShieldSettings.ActivityCategoryPolicy.specific(selection.categoryTokens)
    }

    /// Removes all shields.
    private func removeShields() {
        store.shield.applications = nil
        store.shield.applicationCategories = nil
    }
}
