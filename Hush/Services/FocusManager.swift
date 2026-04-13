import Foundation
import AppIntents
import UIKit

// MARK: - HushFocusFilter

/// App Intent that iOS calls when the user's "Hush" Focus activates or deactivates.
/// Declaring this makes the app appear as a Focus filter provider in Settings > Focus.
struct HushFocusFilter: SetFocusFilterIntent {
    static var title: LocalizedStringResource = "Hush Focus Filter"
    static var description: IntentDescription = "Silences notifications during Hush focus sessions."

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "Hush Focus", subtitle: "Silence notifications during focus sessions")
    }

    /// Called by iOS when the Focus activates. No configuration needed — the app
    /// manages its own state via SessionCoordinator.
    func perform() async throws -> some IntentResult {
        .result()
    }
}

/// Protocol for Focus mode operations, enabling test mocks.
protocol FocusManaging {
    var isSetUp: Bool { get set }
    func activateFocus()
    func deactivateFocus()
}

// MARK: - FocusManager

/// Manages iOS Focus mode (DND) integration.
///
/// iOS does not allow apps to programmatically create or toggle a Focus.
/// Instead, Hush uses a guided setup: the user creates a "Hush" Focus in
/// Settings and links it to this app's Focus filter. Once set up, the Focus
/// can be activated via Shortcuts automations triggered by the app.
///
/// Consumed by SessionCoordinator — not called directly from UI.
final class FocusManager: FocusManaging {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = SharedKeys.sharedDefaults) {
        self.defaults = defaults
    }

    /// Whether the user has completed the guided Focus setup in Settings.
    var isSetUp: Bool {
        get { defaults.bool(forKey: "focusModeSetUp") }
        set { defaults.set(newValue, forKey: "focusModeSetUp") }
    }

    /// Signals that a focus session has started. If Focus is set up,
    /// writes shared state that Shortcuts automations can observe.
    /// No-op if Focus is not set up.
    func activateFocus() {
        guard isSetUp else { return }
        defaults.set(true, forKey: SharedKeys.isSessionActive)
    }

    /// Signals that a focus session has ended.
    /// No-op if Focus is not set up.
    func deactivateFocus() {
        guard isSetUp else { return }
        defaults.set(false, forKey: SharedKeys.isSessionActive)
    }

    /// Deep-links to Settings > Focus where the user can create a "Hush" Focus.
    @MainActor
    func openFocusSettings() {
        guard let url = URL(string: "App-prefs:FOCUS") else { return }
        UIApplication.shared.open(url)
    }
}
