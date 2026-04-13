import Foundation
import SwiftData

/// A named timer configuration with work/break durations and an optional app block list.
@Model
final class TimerProfile {
    /// Unique identifier.
    @Attribute(.unique) var id: UUID
    /// User-facing profile name (max 30 characters, unique).
    var name: String
    /// Work interval length in seconds (60–7200).
    var workDurationSeconds: Int
    /// Short break length in seconds (60–1800).
    var shortBreakDurationSeconds: Int
    /// Long break length in seconds (60–3600).
    var longBreakDurationSeconds: Int
    /// Number of work intervals before a long break (1–10).
    var cyclesBeforeLongBreak: Int
    /// Serialized `FamilyActivitySelection` — opaque tokens for blocked apps.
    var blockedApps: Data?
    /// When this profile was created.
    var createdAt: Date
    /// Whether this profile loads by default on app launch.
    var isDefault: Bool

    /// Sessions that used this profile.
    @Relationship(deleteRule: .nullify, inverse: \FocusSession.profile)
    var sessions: [FocusSession]

    init(
        id: UUID = UUID(),
        name: String,
        workDurationSeconds: Int = 1500,
        shortBreakDurationSeconds: Int = 300,
        longBreakDurationSeconds: Int = 900,
        cyclesBeforeLongBreak: Int = 4,
        blockedApps: Data? = nil,
        createdAt: Date = .now,
        isDefault: Bool = false
    ) {
        self.id = id
        self.name = name
        self.workDurationSeconds = workDurationSeconds
        self.shortBreakDurationSeconds = shortBreakDurationSeconds
        self.longBreakDurationSeconds = longBreakDurationSeconds
        self.cyclesBeforeLongBreak = cyclesBeforeLongBreak
        self.blockedApps = blockedApps
        self.createdAt = createdAt
        self.isDefault = isDefault
        self.sessions = []
    }
}
