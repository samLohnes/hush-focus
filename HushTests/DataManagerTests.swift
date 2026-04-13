import Testing
import Foundation
import SwiftData

/// Creates an in-memory ModelContainer for testing.
private func makeTestContainer() throws -> ModelContainer {
    let schema = Schema([
        TimerProfile.self,
        FocusSession.self,
        OverrideEvent.self,
        UserSettings.self,
    ])
    let config = ModelConfiguration(
        schema: schema,
        isStoredInMemoryOnly: true
    )
    return try ModelContainer(for: schema, configurations: [config])
}

// MARK: - Profile CRUD

@Suite("Profile CRUD")
struct ProfileCRUDTests {

    @Test("Create profile with valid name")
    func createProfile() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Deep Work", workDurationSeconds: 3000)

        #expect(profile.name == "Deep Work")
        #expect(profile.workDurationSeconds == 3000)
        #expect(profile.shortBreakDurationSeconds == 300)

        let all = try await dm.fetchAllProfiles()
        #expect(all.count == 1)
    }

    @Test("Create profile trims whitespace")
    func createProfileTrimsWhitespace() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "  Trimmed  ")
        #expect(profile.name == "Trimmed")
    }

    @Test("Reject empty profile name")
    func rejectEmptyName() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        await #expect(throws: DataManagerError.profileNameEmpty) {
            try await dm.createProfile(name: "")
        }
    }

    @Test("Reject whitespace-only profile name")
    func rejectWhitespaceOnlyName() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        await #expect(throws: DataManagerError.profileNameEmpty) {
            try await dm.createProfile(name: "   ")
        }
    }

    @Test("Reject profile name over 30 characters")
    func rejectLongName() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let longName = String(repeating: "A", count: 31)
        await #expect(throws: DataManagerError.profileNameTooLong) {
            try await dm.createProfile(name: longName)
        }
    }

    @Test("Reject duplicate profile name (case-insensitive)")
    func rejectDuplicateName() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        try await dm.createProfile(name: "Focus")
        await #expect(throws: DataManagerError.self) {
            try await dm.createProfile(name: "focus")
        }
    }

    @Test("Update profile fields")
    func updateProfile() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Original")
        try await dm.updateProfile(id: profile.id, name: "Renamed", workDurationSeconds: 6000)

        let all = try await dm.fetchAllProfiles()
        #expect(all.first?.name == "Renamed")
        #expect(all.first?.workDurationSeconds == 6000)
    }

    @Test("Update profile name rejects duplicate")
    func updateProfileRejectsDuplicate() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        try await dm.createProfile(name: "Alpha")
        let beta = try await dm.createProfile(name: "Beta")

        await #expect(throws: DataManagerError.self) {
            try await dm.updateProfile(id: beta.id, name: "Alpha")
        }
    }

    @Test("Update profile can keep same name")
    func updateProfileKeepsSameName() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Same")
        try await dm.updateProfile(id: profile.id, name: "Same", workDurationSeconds: 9999)

        let all = try await dm.fetchAllProfiles()
        #expect(all.first?.workDurationSeconds == 9999)
    }

    @Test("Duplicate profile appends (Copy)")
    func duplicateProfile() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let original = try await dm.createProfile(name: "Work", workDurationSeconds: 1800)
        let copy = try await dm.duplicateProfile(id: original.id)

        #expect(copy.name == "Work (Copy)")
        #expect(copy.workDurationSeconds == 1800)
        #expect(copy.id != original.id)
    }

    @Test("Duplicate profile handles name collision")
    func duplicateProfileHandlesCollision() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        try await dm.createProfile(name: "Work")
        try await dm.createProfile(name: "Work (Copy)")
        let original = try await dm.fetchAllProfiles().first!
        let copy = try await dm.duplicateProfile(id: original.id)

        #expect(copy.name == "Work (Copy 2)")
    }

    @Test("Set active profile")
    func setActiveProfile() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)
        let context = ModelContext(container)

        let profile = try await dm.createProfile(name: "Active")
        try await dm.setActiveProfile(id: profile.id)

        let settings = try UserSettings.fetchOrCreate(context: context)
        #expect(settings.activeProfileId == profile.id)
    }
}

// MARK: - Profile Deletion

@Suite("Profile Deletion")
struct ProfileDeletionTests {

    @Test("Cannot delete the last remaining profile")
    func cannotDeleteLastProfile() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Only")
        await #expect(throws: DataManagerError.cannotDeleteLastProfile) {
            try await dm.deleteProfile(id: profile.id)
        }
    }

    @Test("Deleting active profile activates oldest remaining")
    func deleteActiveProfileFallsBack() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)
        let context = ModelContext(container)

        let older = try await dm.createProfile(name: "Older")
        let newer = try await dm.createProfile(name: "Newer")
        try await dm.setActiveProfile(id: newer.id)

        try await dm.deleteProfile(id: newer.id)

        let settings = try UserSettings.fetchOrCreate(context: context)
        #expect(settings.activeProfileId == older.id)
    }

    @Test("Profile deletion does not cascade-delete sessions")
    func deletionPreservesSessions() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "ToDelete")
        try await dm.createProfile(name: "Keeper")
        let session = try await dm.startSession(profile: profile, totalWorkIntervals: 4)
        try await dm.endSession(sessionId: session.id, wasComplete: true)

        try await dm.deleteProfile(id: profile.id)

        // Session should still exist with profileName snapshot intact
        let sessions = try await dm.fetchSessions(for: .now)
        #expect(sessions.count == 1)
        #expect(sessions.first?.profileName == "ToDelete")

        // Profile should be gone from the profiles list
        let profiles = try await dm.fetchAllProfiles()
        #expect(profiles.count == 1)
        #expect(profiles.first?.name == "Keeper")
    }
}

// MARK: - Session Lifecycle

@Suite("Session Lifecycle")
struct SessionLifecycleTests {

    @Test("Start session snapshots profile name")
    func startSessionSnapshotsName() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Coding")
        let session = try await dm.startSession(profile: profile, totalWorkIntervals: 4)

        #expect(session.profileName == "Coding")
        #expect(session.totalWorkIntervals == 4)
        #expect(session.completedWorkIntervals == 0)
        #expect(session.wasCompletedFully == false)
        #expect(session.endedAt == nil)
    }

    @Test("Complete interval increments count")
    func completeInterval() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Test")
        let session = try await dm.startSession(profile: profile, totalWorkIntervals: 4)

        try await dm.completeInterval(sessionId: session.id)
        try await dm.completeInterval(sessionId: session.id)

        let sessions = try await dm.fetchSessions(for: .now)
        #expect(sessions.first?.completedWorkIntervals == 2)
    }

    @Test("End session marks completion")
    func endSession() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Test")
        let session = try await dm.startSession(profile: profile, totalWorkIntervals: 4)
        try await dm.endSession(sessionId: session.id, wasComplete: true)

        let sessions = try await dm.fetchSessions(for: .now)
        #expect(sessions.first?.wasCompletedFully == true)
        #expect(sessions.first?.endedAt != nil)
    }

    @Test("Record focus seconds accumulates")
    func recordFocusSeconds() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Test")
        let session = try await dm.startSession(profile: profile, totalWorkIntervals: 4)

        try await dm.recordFocusSeconds(sessionId: session.id, seconds: 600)
        try await dm.recordFocusSeconds(sessionId: session.id, seconds: 300)

        let sessions = try await dm.fetchSessions(for: .now)
        #expect(sessions.first?.totalFocusSeconds == 900)
    }
}

// MARK: - Override Logging

@Suite("Override Logging")
struct OverrideLoggingTests {

    @Test("Log override creates event linked to session")
    func logOverride() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Test")
        let session = try await dm.startSession(profile: profile, totalWorkIntervals: 4)

        try await dm.logOverride(sessionId: session.id, intervalNumber: 2, secondsIntoInterval: 450)

        let overrides = try await dm.fetchOverrides(for: session.id)
        #expect(overrides.count == 1)
        #expect(overrides.first?.workIntervalNumber == 2)
        #expect(overrides.first?.secondsIntoInterval == 450)
    }
}

// MARK: - Stats Queries

@Suite("Stats Queries")
struct StatsQueryTests {

    @Test("Stats with no sessions returns zeroes")
    func emptyStats() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let stats = try await dm.fetchStats(for: .allTime)
        #expect(stats.totalFocusSeconds == 0)
        #expect(stats.sessionsCompleted == 0)
        #expect(stats.sessionsAbandoned == 0)
        #expect(stats.overrideCount == 0)
        #expect(stats.totalWorkIntervals == 0)
        #expect(stats.overrideRate == 0)
    }

    @Test("Override rate is 0 when no work intervals")
    func overrideRateZeroDivision() async throws {
        let stats = SessionStats(
            totalFocusSeconds: 0,
            sessionsCompleted: 0,
            sessionsAbandoned: 0,
            overrideCount: 0,
            totalWorkIntervals: 0
        )
        #expect(stats.overrideRate == 0)
    }

    @Test("Stats aggregate correctly for .allTime")
    func allTimeStats() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Test")

        // Completed session: 3 intervals, 1 override, 2700 focus seconds
        let s1 = try await dm.startSession(profile: profile, totalWorkIntervals: 4)
        try await dm.completeInterval(sessionId: s1.id)
        try await dm.completeInterval(sessionId: s1.id)
        try await dm.completeInterval(sessionId: s1.id)
        try await dm.recordFocusSeconds(sessionId: s1.id, seconds: 2700)
        try await dm.logOverride(sessionId: s1.id, intervalNumber: 1, secondsIntoInterval: 300)
        try await dm.endSession(sessionId: s1.id, wasComplete: true)

        // Abandoned session: 1 interval, 0 overrides, 600 focus seconds
        let s2 = try await dm.startSession(profile: profile, totalWorkIntervals: 4)
        try await dm.completeInterval(sessionId: s2.id)
        try await dm.recordFocusSeconds(sessionId: s2.id, seconds: 600)
        try await dm.endSession(sessionId: s2.id, wasComplete: false)

        let stats = try await dm.fetchStats(for: .allTime)
        #expect(stats.totalFocusSeconds == 3300)
        #expect(stats.sessionsCompleted == 1)
        #expect(stats.sessionsAbandoned == 1)
        #expect(stats.overrideCount == 1)
        #expect(stats.totalWorkIntervals == 4)
        #expect(stats.overrideRate == 25.0)
    }

    @Test("Stats for .today only includes today's sessions")
    func todayStats() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Test")

        // Session started today
        let s1 = try await dm.startSession(profile: profile, totalWorkIntervals: 4)
        try await dm.completeInterval(sessionId: s1.id)
        try await dm.recordFocusSeconds(sessionId: s1.id, seconds: 1500)
        try await dm.endSession(sessionId: s1.id, wasComplete: true)

        let stats = try await dm.fetchStats(for: .today)
        #expect(stats.sessionsCompleted == 1)
        #expect(stats.totalFocusSeconds == 1500)
    }

    @Test("Fetch sessions for a specific date")
    func fetchSessionsForDate() async throws {
        let container = try makeTestContainer()
        let dm = DataManager(modelContainer: container)

        let profile = try await dm.createProfile(name: "Test")
        try await dm.startSession(profile: profile, totalWorkIntervals: 4)
        try await dm.startSession(profile: profile, totalWorkIntervals: 2)

        let sessions = try await dm.fetchSessions(for: .now)
        #expect(sessions.count == 2)
    }
}

// MARK: - UserSettings

@Suite("UserSettings")
struct UserSettingsTests {

    @Test("fetchOrCreate creates singleton on first call")
    func createsSingleton() throws {
        let container = try makeTestContainer()
        let context = ModelContext(container)

        let settings = try UserSettings.fetchOrCreate(context: context)
        #expect(settings.hasCompletedOnboarding == false)
        #expect(settings.overrideDelaySeconds == 15)
        #expect(settings.screenTimePermissionGranted == false)
    }

    @Test("fetchOrCreate returns same record on second call")
    func returnsSameRecord() throws {
        let container = try makeTestContainer()
        let context = ModelContext(container)

        let first = try UserSettings.fetchOrCreate(context: context)
        first.hasCompletedOnboarding = true
        try context.save()

        let second = try UserSettings.fetchOrCreate(context: context)
        #expect(second.hasCompletedOnboarding == true)
        #expect(second.id == first.id)
    }
}
