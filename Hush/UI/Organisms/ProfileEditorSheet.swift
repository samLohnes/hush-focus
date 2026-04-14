import SwiftUI
import FamilyControls

/// Bottom sheet for creating or editing a timer profile.
struct ProfileEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let dataManager: DataManager
    let blockingManager: any BlockingManaging

    /// Nil for creation, non-nil for editing.
    var existingProfile: TimerProfile?

    @State private var name: String = ""
    @State private var workMinutes: Int = 25
    @State private var shortBreakMinutes: Int = 5
    @State private var longBreakMinutes: Int = 15
    @State private var cycles: Int = 4
    @State private var selectedPreset: String?
    @State private var nameError: String?
    @State private var isSaving: Bool = false
    @State private var activitySelection = FamilyActivitySelection()
    @State private var showAppPicker = false

    private var isEditing: Bool { existingProfile != nil }

    var body: some View {
        NavigationStack {
            Form {
                presetSection
                nameSection
                durationSection
                appBlockingSection
            }
            .scrollContentBackground(.hidden)
            .background(HushColors.background)
            .navigationTitle(isEditing ? "Edit Profile" : "New Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || isSaving)
                }
            }
            .onAppear { populateFromExisting() }
        }
    }

    // MARK: - Sections

    private var presetSection: some View {
        Section {
            PresetBar(selectedPreset: selectedPreset) { w, sb, lb, c in
                workMinutes = w
                shortBreakMinutes = sb
                longBreakMinutes = lb
                cycles = c
                selectedPreset = matchPresetName(w, sb, lb, c)
            }
        }
    }

    private var nameSection: some View {
        Section {
            TextField("e.g., Deep Coding, Light Admin", text: $name)
                .onChange(of: name) { _, newValue in
                    if newValue.count > 30 {
                        name = String(newValue.prefix(30))
                    }
                    nameError = nil
                    selectedPreset = nil
                }

            if let nameError {
                Text(nameError)
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.coral)
            }
        }
    }

    private var durationSection: some View {
        Section("Timer Settings") {
            DurationPicker(label: "Work", value: $workMinutes, range: 1...120)
            DurationPicker(label: "Short break", value: $shortBreakMinutes, range: 1...30)
            DurationPicker(label: "Long break", value: $longBreakMinutes, range: 1...60)
            DurationPicker(label: "Cycles", value: $cycles, range: 1...10, unit: "")
        }
        .onChange(of: workMinutes) { _, _ in selectedPreset = nil }
        .onChange(of: shortBreakMinutes) { _, _ in selectedPreset = nil }
        .onChange(of: longBreakMinutes) { _, _ in selectedPreset = nil }
        .onChange(of: cycles) { _, _ in selectedPreset = nil }
    }

    private var appBlockingSection: some View {
        Section("Apps to Block") {
            if blockingManager.isAuthorized {
                Button {
                    showAppPicker = true
                } label: {
                    HStack {
                        Text("Select Apps")
                        Spacer()
                        Text(appSummary)
                            .foregroundStyle(HushColors.textSecondary)
                    }
                }
                .familyActivityPicker(
                    isPresented: $showAppPicker,
                    selection: $activitySelection
                )
            } else {
                Text("App blocking requires Screen Time permission")
                    .font(HushTypography.caption)
                    .foregroundStyle(HushColors.textSecondary)
            }
        }
    }

    // MARK: - Helpers

    private var appSummary: String {
        let count = activitySelection.applicationTokens.count
            + activitySelection.categoryTokens.count
        if count == 0 { return "None" }
        return "\(count) selected"
    }

    private func populateFromExisting() {
        guard let profile = existingProfile else { return }
        name = profile.name
        workMinutes = profile.workDurationSeconds / 60
        shortBreakMinutes = profile.shortBreakDurationSeconds / 60
        longBreakMinutes = profile.longBreakDurationSeconds / 60
        cycles = profile.cyclesBeforeLongBreak
        selectedPreset = matchPresetName(workMinutes, shortBreakMinutes, longBreakMinutes, cycles)

        if let data = profile.blockedApps,
           let decoded = try? JSONDecoder().decode(FamilyActivitySelection.self, from: data) {
            activitySelection = decoded
        }
    }

    private func matchPresetName(_ w: Int, _ sb: Int, _ lb: Int, _ c: Int) -> String? {
        let presets: [(String, Int, Int, Int, Int)] = [
            ("Classic", 25, 5, 15, 4),
            ("Deep Work", 50, 10, 20, 3),
            ("Sprint", 15, 3, 10, 6),
        ]
        return presets.first { $0.1 == w && $0.2 == sb && $0.3 == lb && $0.4 == c }?.0
    }

    private func save() {
        isSaving = true
        let trimmed = name.trimmingCharacters(in: .whitespaces)

        let blockedData = try? JSONEncoder().encode(activitySelection)

        Task {
            do {
                if let existing = existingProfile {
                    try await dataManager.updateProfile(
                        id: existing.id,
                        name: trimmed,
                        workDurationSeconds: workMinutes * 60,
                        shortBreakDurationSeconds: shortBreakMinutes * 60,
                        longBreakDurationSeconds: longBreakMinutes * 60,
                        cyclesBeforeLongBreak: cycles,
                        blockedApps: blockedData
                    )
                } else {
                    try await dataManager.createProfile(
                        name: trimmed,
                        workDurationSeconds: workMinutes * 60,
                        shortBreakDurationSeconds: shortBreakMinutes * 60,
                        longBreakDurationSeconds: longBreakMinutes * 60,
                        cyclesBeforeLongBreak: cycles,
                        blockedApps: blockedData
                    )
                }
                dismiss()
            } catch let error as DataManagerError {
                nameError = error.errorDescription
                isSaving = false
            } catch {
                nameError = "An unexpected error occurred."
                isSaving = false
            }
        }
    }
}
