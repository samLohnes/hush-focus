import SwiftUI

/// Settings sheet for managing permissions and override delay.
struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    let blockingManager: any BlockingManaging
    var focusManager: any FocusManaging
    @State private var overrideDelay: Int = 15
    @AppStorage("appearanceMode") private var appearanceMode: Int = 0 // 0=system, 1=light, 2=dark

    var body: some View {
        NavigationStack {
            List {
                appearanceSection
                screenTimeSection
                focusModeSection
                overrideSection
            }
            .scrollContentBackground(.hidden)
            .background(HushColors.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: - Appearance

    private var appearanceSection: some View {
        Section {
            Picker("Appearance", selection: $appearanceMode) {
                Text("System").tag(0)
                Text("Light").tag(1)
                Text("Dark").tag(2)
            }
            .pickerStyle(.segmented)
        } header: {
            Text("Appearance")
        }
    }

    // MARK: - Screen Time

    private var screenTimeSection: some View {
        Section {
            HStack {
                Label("App Blocking", systemImage: "lock.shield.fill")
                Spacer()
                statusBadge(enabled: blockingManager.isAuthorized)
            }

            if blockingManager.isAuthorized {
                Text("Screen Time access is granted. Hush can block apps during focus sessions.")
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)
            } else {
                Text("Screen Time access is required to block apps. Enable it in iOS Settings.")
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)

                Button {
                    openAppSettings()
                } label: {
                    Label("Open Settings", systemImage: "gear")
                }
            }
        } header: {
            Text("Screen Time")
        }
    }

    // MARK: - Focus Mode

    private var focusModeSection: some View {
        Section {
            HStack {
                Label("Do Not Disturb", systemImage: "bell.slash.fill")
                Spacer()
                statusBadge(enabled: focusManager.isSetUp)
            }

            if focusManager.isSetUp {
                Text("Hush Focus is set up. Notifications will be silenced during sessions.")
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)
            } else {
                Text("Create a Focus called \"Hush\" in iOS Settings to silence notifications during sessions.")
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)

                Button {
                    openFocusSettings()
                } label: {
                    Label("Open Focus Settings", systemImage: "bell.slash")
                }

                Button {
                    var fm = focusManager
                    fm.isSetUp = true
                } label: {
                    Text("I've set it up")
                        .font(HushTypography.caption)
                }
            }
        } header: {
            Text("Focus Mode")
        }
    }

    // MARK: - Override Delay

    private var overrideSection: some View {
        Section {
            Stepper(value: $overrideDelay, in: 5...60, step: 5) {
                HStack {
                    Text("Override delay")
                    Spacer()
                    Text("\(overrideDelay)s")
                        .foregroundStyle(HushColors.textSecondary)
                        .monospacedDigit()
                }
            }

            Text("How long you must wait before confirming an override during a focus session.")
                .font(HushTypography.caption)
                .foregroundStyle(HushColors.textSecondary)
        } header: {
            Text("Override")
        }
    }

    // MARK: - Helpers

    private func statusBadge(enabled: Bool) -> some View {
        Text(enabled ? "Enabled" : "Off")
            .font(HushTypography.caption)
            .foregroundStyle(enabled ? HushColors.sage : HushColors.coral)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(
                (enabled ? HushColors.sage : HushColors.coral).opacity(0.12)
            )
            .clipShape(Capsule())
    }

    @MainActor
    private func openAppSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    @MainActor
    private func openFocusSettings() {
        guard let url = URL(string: "App-prefs:FOCUS") else { return }
        UIApplication.shared.open(url)
    }
}
