import Foundation
import FamilyControls
import ManagedSettings
import DeviceActivity

/// Protocol for app blocking operations, enabling test mocks.
protocol BlockingManaging {
    var isAuthorized: Bool { get }
    func requestAuthorization() async -> Bool
    func applyShields(for profile: TimerProfile)
    func removeAllShields()
    func registerSchedules(for profile: TimerProfile, startingAt start: Date)
    func unregisterAllSchedules()
}

/// Manages app blocking via FamilyControls / ManagedSettings / DeviceActivity.
///
/// This is the single owner of all `DeviceActivityCenter` and `ManagedSettingsStore` operations.
/// No other object should interact with these frameworks directly.
final class BlockingManager: BlockingManaging {
    /// Named store for Hush's managed settings.
    private let store = ManagedSettingsStore(named: .init("hush"))
    /// Center for registering device activity schedules.
    private let activityCenter = DeviceActivityCenter()
    /// Shared UserDefaults for extension communication.
    private let defaults = SharedKeys.sharedDefaults

    // MARK: - Authorization

    /// Whether FamilyControls authorization has been granted.
    var isAuthorized: Bool {
        AuthorizationCenter.shared.authorizationStatus == .approved
    }

    /// Requests FamilyControls authorization. Returns true if granted.
    func requestAuthorization() async -> Bool {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            return true
        } catch {
            return false
        }
    }

    // MARK: - Shield Management

    /// Applies shields to the apps/categories in the given profile's block list.
    func applyShields(for profile: TimerProfile) {
        guard let data = profile.blockedApps else { return }

        guard let selection = try? JSONDecoder().decode(
            FamilyActivitySelection.self, from: data
        ) else { return }

        store.shield.applications = selection.applicationTokens.isEmpty
            ? nil
            : selection.applicationTokens
        store.shield.applicationCategories = selection.categoryTokens.isEmpty
            ? nil
            : ShieldSettings.ActivityCategoryPolicy.specific(selection.categoryTokens)

        // Write blocked apps to shared defaults so extensions can read them
        defaults.set(data, forKey: SharedKeys.activeProfileBlockedApps)
    }

    /// Removes all shields, making all apps accessible.
    func removeAllShields() {
        store.shield.applications = nil
        store.shield.applicationCategories = nil
    }

    // MARK: - Device Activity Schedules

    /// Registers device activity schedules for the session's work/break intervals.
    ///
    /// Creates named activities (`work-1`, `break-1`, etc.) so the DeviceActivityMonitor
    /// extension can distinguish interval types and apply/remove shields accordingly.
    func registerSchedules(for profile: TimerProfile, startingAt start: Date) {
        let calendar = Calendar.current
        var cursor = start
        let cycles = profile.cyclesBeforeLongBreak

        for i in 1...cycles {
            // Work interval
            let workEnd = cursor.addingTimeInterval(TimeInterval(profile.workDurationSeconds))
            let workName = DeviceActivityName("work-\(i)")
            let workSchedule = DeviceActivitySchedule(
                intervalStart: calendar.dateComponents([.hour, .minute, .second], from: cursor),
                intervalEnd: calendar.dateComponents([.hour, .minute, .second], from: workEnd),
                repeats: false
            )
            try? activityCenter.startMonitoring(workName, during: workSchedule)
            cursor = workEnd

            // Break interval
            let isLastCycle = i == cycles
            let breakDuration = isLastCycle
                ? profile.longBreakDurationSeconds
                : profile.shortBreakDurationSeconds
            let breakEnd = cursor.addingTimeInterval(TimeInterval(breakDuration))
            let breakName = DeviceActivityName(isLastCycle ? "longbreak" : "break-\(i)")
            let breakSchedule = DeviceActivitySchedule(
                intervalStart: calendar.dateComponents([.hour, .minute, .second], from: cursor),
                intervalEnd: calendar.dateComponents([.hour, .minute, .second], from: breakEnd),
                repeats: false
            )
            try? activityCenter.startMonitoring(breakName, during: breakSchedule)
            cursor = breakEnd
        }
    }

    /// Removes all registered device activity schedules.
    func unregisterAllSchedules() {
        activityCenter.stopMonitoring()
    }
}
