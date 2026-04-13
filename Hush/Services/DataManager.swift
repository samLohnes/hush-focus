import Foundation
import SwiftData

// MARK: - Supporting Types

/// Time range for stats queries.
enum DateRange {
    case today
    case thisWeek
    case thisMonth
    case allTime

    /// Returns the start and end dates for this range in local time, or nil for `.allTime`.
    func dateInterval(calendar: Calendar = .current) -> (start: Date, end: Date)? {
        let now = Date.now
        switch self {
        case .today:
            let start = calendar.startOfDay(for: now)
            let end = calendar.date(byAdding: .day, value: 1, to: start)!
            return (start, end)
        case .thisWeek:
            // Monday 00:00 to next Monday 00:00
            var components = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
            components.weekday = 2 // Monday
            let start = calendar.date(from: components)!
            let end = calendar.date(byAdding: .day, value: 7, to: start)!
            return (start, end)
        case .thisMonth:
            let components = calendar.dateComponents([.year, .month], from: now)
            let start = calendar.date(from: components)!
            let end = calendar.date(byAdding: .month, value: 1, to: start)!
            return (start, end)
        case .allTime:
            return nil
        }
    }
}

/// Aggregated stats for a date range.
struct SessionStats {
    /// Total seconds spent in work intervals.
    let totalFocusSeconds: Int
    /// Number of sessions completed fully.
    let sessionsCompleted: Int
    /// Number of sessions stopped early.
    let sessionsAbandoned: Int
    /// Total override events.
    let overrideCount: Int
    /// Total work intervals across all sessions.
    let totalWorkIntervals: Int

    /// Override rate as a percentage (0–100). Returns 0 when no work intervals.
    var overrideRate: Double {
        guard totalWorkIntervals > 0 else { return 0 }
        return Double(overrideCount) / Double(totalWorkIntervals) * 100
    }
}

/// Errors returned by DataManager operations.
enum DataManagerError: LocalizedError, Equatable {
    case profileNameEmpty
    case profileNameTooLong
    case profileNameDuplicate(String)
    case profileNotFound
    case sessionNotFound
    case cannotDeleteLastProfile
    case settingsNotFound

    var errorDescription: String? {
        switch self {
        case .profileNameEmpty:
            return "Profile name cannot be empty."
        case .profileNameTooLong:
            return "Profile name must be 30 characters or fewer."
        case .profileNameDuplicate(let name):
            return "A profile with the name \"\(name)\" already exists."
        case .profileNotFound:
            return "Profile not found."
        case .sessionNotFound:
            return "Session not found."
        case .cannotDeleteLastProfile:
            return "Cannot delete the last remaining profile."
        case .settingsNotFound:
            return "User settings not found."
        }
    }
}

// MARK: - DataManager

/// Actor-isolated data access layer for all SwiftData operations.
actor DataManager {
    private let modelContainer: ModelContainer
    private let modelContext: ModelContext

    init(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        self.modelContext = ModelContext(modelContainer)
    }

    // MARK: - Profile CRUD

    /// Creates a new timer profile after validating the name.
    @discardableResult
    func createProfile(
        name: String,
        workDurationSeconds: Int = 1500,
        shortBreakDurationSeconds: Int = 300,
        longBreakDurationSeconds: Int = 900,
        cyclesBeforeLongBreak: Int = 4,
        blockedApps: Data? = nil,
        isDefault: Bool = false
    ) throws -> TimerProfile {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        try validateProfileName(trimmed)

        let profile = TimerProfile(
            name: trimmed,
            workDurationSeconds: workDurationSeconds,
            shortBreakDurationSeconds: shortBreakDurationSeconds,
            longBreakDurationSeconds: longBreakDurationSeconds,
            cyclesBeforeLongBreak: cyclesBeforeLongBreak,
            blockedApps: blockedApps,
            isDefault: isDefault
        )
        modelContext.insert(profile)
        try modelContext.save()
        return profile
    }

    /// Updates an existing profile's fields.
    func updateProfile(
        id: UUID,
        name: String? = nil,
        workDurationSeconds: Int? = nil,
        shortBreakDurationSeconds: Int? = nil,
        longBreakDurationSeconds: Int? = nil,
        cyclesBeforeLongBreak: Int? = nil,
        blockedApps: Data? = nil
    ) throws {
        guard let profile = try fetchProfile(id: id) else {
            throw DataManagerError.profileNotFound
        }

        if let name {
            let trimmed = name.trimmingCharacters(in: .whitespaces)
            try validateProfileName(trimmed, excludingId: id)
            profile.name = trimmed
        }
        if let workDurationSeconds { profile.workDurationSeconds = workDurationSeconds }
        if let shortBreakDurationSeconds { profile.shortBreakDurationSeconds = shortBreakDurationSeconds }
        if let longBreakDurationSeconds { profile.longBreakDurationSeconds = longBreakDurationSeconds }
        if let cyclesBeforeLongBreak { profile.cyclesBeforeLongBreak = cyclesBeforeLongBreak }
        if let blockedApps { profile.blockedApps = blockedApps }

        try modelContext.save()
    }

    /// Deletes a profile by ID. Refuses to delete the last remaining profile.
    /// If the deleted profile was active, activates the oldest remaining profile.
    func deleteProfile(id: UUID) throws {
        let allProfiles = try fetchAllProfiles()
        guard allProfiles.count > 1 else {
            throw DataManagerError.cannotDeleteLastProfile
        }
        guard let profile = allProfiles.first(where: { $0.id == id }) else {
            throw DataManagerError.profileNotFound
        }

        let settings = try UserSettings.fetchOrCreate(context: modelContext)
        let wasActive = settings.activeProfileId == id

        modelContext.delete(profile)

        if wasActive {
            let remaining = allProfiles.filter { $0.id != id }
            let oldest = remaining.min(by: { $0.createdAt < $1.createdAt })
            settings.activeProfileId = oldest?.id
        }

        try modelContext.save()
    }

    /// Duplicates a profile, appending " (Copy)" to the name.
    @discardableResult
    func duplicateProfile(id: UUID) throws -> TimerProfile {
        guard let source = try fetchProfile(id: id) else {
            throw DataManagerError.profileNotFound
        }

        var copyName = "\(source.name) (Copy)"
        // Ensure uniqueness by appending a number if needed
        var attempt = 2
        while try isNameTaken(copyName) {
            copyName = "\(source.name) (Copy \(attempt))"
            attempt += 1
            if attempt > 100 { break }
        }
        // Truncate to 30 chars if the suffix pushed it over
        if copyName.count > 30 {
            copyName = String(copyName.prefix(30))
        }

        let duplicate = TimerProfile(
            name: copyName,
            workDurationSeconds: source.workDurationSeconds,
            shortBreakDurationSeconds: source.shortBreakDurationSeconds,
            longBreakDurationSeconds: source.longBreakDurationSeconds,
            cyclesBeforeLongBreak: source.cyclesBeforeLongBreak,
            blockedApps: source.blockedApps
        )
        modelContext.insert(duplicate)
        try modelContext.save()
        return duplicate
    }

    /// Returns all profiles sorted by creation date.
    func fetchAllProfiles() throws -> [TimerProfile] {
        var descriptor = FetchDescriptor<TimerProfile>(
            sortBy: [SortDescriptor(\.createdAt)]
        )
        descriptor.includePendingChanges = true
        return try modelContext.fetch(descriptor)
    }

    /// Sets the active profile in UserSettings.
    func setActiveProfile(id: UUID) throws {
        guard try fetchProfile(id: id) != nil else {
            throw DataManagerError.profileNotFound
        }
        let settings = try UserSettings.fetchOrCreate(context: modelContext)
        settings.activeProfileId = id
        try modelContext.save()
    }

    // MARK: - Session Lifecycle

    /// Starts a new focus session, snapshotting the profile name.
    @discardableResult
    func startSession(profile: TimerProfile, totalWorkIntervals: Int) throws -> FocusSession {
        let session = FocusSession(
            profile: profile,
            profileName: profile.name,
            totalWorkIntervals: totalWorkIntervals
        )
        modelContext.insert(session)
        try modelContext.save()
        return session
    }

    /// Increments the completed work interval count for a session.
    func completeInterval(sessionId: UUID) throws {
        guard let session = try fetchSession(id: sessionId) else {
            throw DataManagerError.sessionNotFound
        }
        session.completedWorkIntervals += 1
        try modelContext.save()
    }

    /// Ends a session, marking it complete or abandoned.
    func endSession(sessionId: UUID, wasComplete: Bool) throws {
        guard let session = try fetchSession(id: sessionId) else {
            throw DataManagerError.sessionNotFound
        }
        session.endedAt = .now
        session.wasCompletedFully = wasComplete
        try modelContext.save()
    }

    /// Adds focus seconds to a session's running total.
    func recordFocusSeconds(sessionId: UUID, seconds: Int) throws {
        guard let session = try fetchSession(id: sessionId) else {
            throw DataManagerError.sessionNotFound
        }
        session.totalFocusSeconds += seconds
        try modelContext.save()
    }

    // MARK: - Override Logging

    /// Logs an override event for a session.
    func logOverride(sessionId: UUID, intervalNumber: Int, secondsIntoInterval: Int) throws {
        guard let session = try fetchSession(id: sessionId) else {
            throw DataManagerError.sessionNotFound
        }
        let event = OverrideEvent(
            session: session,
            workIntervalNumber: intervalNumber,
            secondsIntoInterval: secondsIntoInterval
        )
        modelContext.insert(event)
        try modelContext.save()
    }

    // MARK: - Stats Queries

    /// Returns aggregated stats for the given date range.
    func fetchStats(for dateRange: DateRange) throws -> SessionStats {
        let sessions = try fetchSessionsInRange(dateRange)

        let totalFocusSeconds = sessions.reduce(0) { $0 + $1.totalFocusSeconds }
        let sessionsCompleted = sessions.filter(\.wasCompletedFully).count
        let sessionsAbandoned = sessions.filter { !$0.wasCompletedFully && $0.endedAt != nil }.count
        let totalWorkIntervals = sessions.reduce(0) { $0 + $1.completedWorkIntervals }

        // Count overrides by querying OverrideEvent directly for reliability
        let overrideCount = try fetchOverrideCount(for: dateRange)

        return SessionStats(
            totalFocusSeconds: totalFocusSeconds,
            sessionsCompleted: sessionsCompleted,
            sessionsAbandoned: sessionsAbandoned,
            overrideCount: overrideCount,
            totalWorkIntervals: totalWorkIntervals
        )
    }

    /// Returns sessions for a specific calendar day, sorted by start time.
    func fetchSessions(for date: Date) throws -> [FocusSession] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: date)
        let end = calendar.date(byAdding: .day, value: 1, to: start)!

        var descriptor = FetchDescriptor<FocusSession>(
            predicate: #Predicate<FocusSession> { session in
                session.startedAt >= start && session.startedAt < end
            },
            sortBy: [SortDescriptor(\.startedAt)]
        )
        descriptor.includePendingChanges = true
        return try modelContext.fetch(descriptor)
    }

    /// Returns override events for a specific session.
    func fetchOverrides(for sessionId: UUID) throws -> [OverrideEvent] {
        var descriptor = FetchDescriptor<OverrideEvent>(
            predicate: #Predicate<OverrideEvent> { event in
                event.session?.id == sessionId
            },
            sortBy: [SortDescriptor(\.occurredAt)]
        )
        descriptor.includePendingChanges = true
        return try modelContext.fetch(descriptor)
    }

    // MARK: - Private Helpers

    /// Counts override events within a date range by querying OverrideEvent directly.
    private func fetchOverrideCount(for dateRange: DateRange) throws -> Int {
        if let interval = dateRange.dateInterval() {
            let start = interval.start
            let end = interval.end
            var descriptor = FetchDescriptor<OverrideEvent>(
                predicate: #Predicate<OverrideEvent> { event in
                    event.occurredAt >= start && event.occurredAt < end
                }
            )
            descriptor.includePendingChanges = true
            return try modelContext.fetch(descriptor).count
        } else {
            var descriptor = FetchDescriptor<OverrideEvent>()
            descriptor.includePendingChanges = true
            return try modelContext.fetch(descriptor).count
        }
    }

    /// Fetches a single profile by ID.
    private func fetchProfile(id: UUID) throws -> TimerProfile? {
        var descriptor = FetchDescriptor<TimerProfile>(
            predicate: #Predicate<TimerProfile> { $0.id == id }
        )
        descriptor.fetchLimit = 1
        descriptor.includePendingChanges = true
        return try modelContext.fetch(descriptor).first
    }

    /// Fetches a single session by ID.
    private func fetchSession(id: UUID) throws -> FocusSession? {
        var descriptor = FetchDescriptor<FocusSession>(
            predicate: #Predicate<FocusSession> { $0.id == id }
        )
        descriptor.fetchLimit = 1
        descriptor.includePendingChanges = true
        return try modelContext.fetch(descriptor).first
    }

    /// Fetches all sessions within a date range, filtered on `startedAt`.
    private func fetchSessionsInRange(_ dateRange: DateRange) throws -> [FocusSession] {
        if let interval = dateRange.dateInterval() {
            let start = interval.start
            let end = interval.end
            var descriptor = FetchDescriptor<FocusSession>(
                predicate: #Predicate<FocusSession> { session in
                    session.startedAt >= start && session.startedAt < end
                },
                sortBy: [SortDescriptor(\.startedAt)]
            )
            descriptor.includePendingChanges = true
            return try modelContext.fetch(descriptor)
        } else {
            // .allTime — no date filter
            var descriptor = FetchDescriptor<FocusSession>(
                sortBy: [SortDescriptor(\.startedAt)]
            )
            descriptor.includePendingChanges = true
            return try modelContext.fetch(descriptor)
        }
    }

    /// Returns true if a profile with this name already exists.
    private func isNameTaken(_ name: String, excludingId: UUID? = nil) throws -> Bool {
        let allProfiles = try fetchAllProfiles()
        return allProfiles.contains { profile in
            profile.name.lowercased() == name.lowercased() && profile.id != excludingId
        }
    }

    /// Validates a profile name for emptiness, length, and uniqueness.
    /// Optionally excludes a profile ID from the uniqueness check (for updates).
    @discardableResult
    private func validateProfileName(_ name: String, excludingId: UUID? = nil) throws -> Bool {
        guard !name.isEmpty else {
            throw DataManagerError.profileNameEmpty
        }
        guard name.count <= 30 else {
            throw DataManagerError.profileNameTooLong
        }

        let allProfiles = try fetchAllProfiles()
        let conflict = allProfiles.first { profile in
            profile.name.lowercased() == name.lowercased() && profile.id != excludingId
        }
        if conflict != nil {
            throw DataManagerError.profileNameDuplicate(name)
        }
        return true
    }
}
