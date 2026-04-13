import DeviceActivity
import ManagedSettings

/// Monitors device activity schedules to apply/remove app shields.
/// Runs as a background extension — maintains blocking even when the main app isn't active.
/// Full implementation in Task 4.
class HushDeviceActivityMonitor: DeviceActivityMonitor {
    let store = ManagedSettingsStore(named: .init("hush"))

    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
        // TODO: Apply shields (Task 4)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
        // TODO: Remove shields (Task 4)
    }
}
