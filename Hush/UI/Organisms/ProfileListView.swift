import SwiftUI
import SwiftData

/// The complete Profiles tab with list, creation/edit sheet, and management actions.
struct ProfileListView: View {
    @Environment(\.modelContext) private var modelContext
    let dataManager: DataManager
    let blockingManager: any BlockingManaging
    let focusManager: any FocusManaging
    var isSessionActive: Bool = false

    @Query(sort: \TimerProfile.createdAt) private var profiles: [TimerProfile]
    @State private var activeProfileId: UUID?
    @State private var showCreateSheet = false
    @State private var editingProfile: TimerProfile?
    @State private var deleteTarget: TimerProfile?
    @State private var showDeleteConfirm = false
    @State private var showDeleteError = false
    @State private var deleteErrorMessage = ""
    @State private var showSettings = false

    var body: some View {
        NavigationStack {
            List {
                if isSessionActive {
                    Section {
                        Text("Profiles are locked during a focus session.")
                            .font(HushTypography.caption)
                            .foregroundStyle(HushColors.textSecondary)
                    }
                }

                ForEach(profiles) { profile in
                    ProfileRow(profile: profile, isActive: profile.id == activeProfileId)
                        .opacity(isSessionActive ? 0.6 : 1)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            guard !isSessionActive else { return }
                            editingProfile = profile
                        }
                        .contextMenu {
                            if !isSessionActive {
                                Button {
                                    setActive(profile)
                                } label: {
                                    Label("Set as Active", systemImage: "checkmark.circle")
                                }
                            }
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                            if !isSessionActive {
                                Button(role: .destructive) {
                                    deleteTarget = profile
                                    showDeleteConfirm = true
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                        .swipeActions(edge: .leading, allowsFullSwipe: false) {
                            if !isSessionActive {
                                Button {
                                    duplicate(profile)
                                } label: {
                                    Label("Duplicate", systemImage: "doc.on.doc")
                                }
                                .tint(HushColors.teal)
                            }
                        }
                }
            }
            .scrollContentBackground(.hidden)
            .background(HushColors.background)
            .navigationTitle("Profiles")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gear")
                    }
                }
                if !isSessionActive {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showCreateSheet = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showCreateSheet) {
                ProfileEditorSheet(
                    dataManager: dataManager,
                    blockingManager: blockingManager
                )
            }
            .sheet(item: $editingProfile) { profile in
                ProfileEditorSheet(
                    dataManager: dataManager,
                    blockingManager: blockingManager,
                    existingProfile: profile
                )
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet(
                    blockingManager: blockingManager,
                    focusManager: focusManager
                )
            }
            .alert("Delete \(deleteTarget?.name ?? "")?", isPresented: $showDeleteConfirm) {
                Button("Delete", role: .destructive) { confirmDelete() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Session history using this profile will be kept.")
            }
            .alert("Cannot Delete", isPresented: $showDeleteError) {
                Button("OK") {}
            } message: {
                Text(deleteErrorMessage)
            }
            .onAppear {
                if activeProfileId == nil {
                    activeProfileId = profiles.first?.id
                }
            }
        }
    }

    // MARK: - Actions

    private func setActive(_ profile: TimerProfile) {
        HushHaptics.impact()
        activeProfileId = profile.id
        Task { try? await dataManager.setActiveProfile(id: profile.id) }
    }

    private func duplicate(_ profile: TimerProfile) {
        Task { try? await dataManager.duplicateProfile(id: profile.id) }
    }

    private func confirmDelete() {
        guard let profile = deleteTarget else { return }
        Task {
            do {
                let wasActive = profile.id == activeProfileId
                try await dataManager.deleteProfile(id: profile.id)
                if wasActive {
                    activeProfileId = profiles.first(where: { $0.id != profile.id })?.id
                }
            } catch let error as DataManagerError {
                deleteErrorMessage = error.errorDescription ?? "Cannot delete."
                showDeleteError = true
            } catch {
                deleteErrorMessage = "An unexpected error occurred."
                showDeleteError = true
            }
            deleteTarget = nil
        }
    }
}
