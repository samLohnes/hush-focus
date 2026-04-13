import Foundation
import SwiftData

/// A recorded focus session (complete or partial).
@Model
final class FocusSession {
    /// Unique identifier.
    @Attribute(.unique) var id: UUID
    /// The profile used for this session (nil if the profile was deleted).
    var profile: TimerProfile?
    /// Snapshot of the profile name at session creation.
    var profileName: String
    /// When the session started.
    var startedAt: Date
    /// When the session ended (nil if still in progress).
    var endedAt: Date?
    /// Number of work intervals that were fully completed.
    var completedWorkIntervals: Int
    /// Number of work intervals that were planned.
    var totalWorkIntervals: Int
    /// Whether the user finished the entire cycle.
    var wasCompletedFully: Bool
    /// Actual seconds spent in work intervals.
    var totalFocusSeconds: Int

    /// Override events that occurred during this session.
    @Relationship(deleteRule: .cascade, inverse: \OverrideEvent.session)
    var overrideEvents: [OverrideEvent]

    init(
        id: UUID = UUID(),
        profile: TimerProfile? = nil,
        profileName: String,
        startedAt: Date = .now,
        endedAt: Date? = nil,
        completedWorkIntervals: Int = 0,
        totalWorkIntervals: Int = 1,
        wasCompletedFully: Bool = false,
        totalFocusSeconds: Int = 0
    ) {
        self.id = id
        self.profile = profile
        self.profileName = profileName
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.completedWorkIntervals = completedWorkIntervals
        self.totalWorkIntervals = totalWorkIntervals
        self.wasCompletedFully = wasCompletedFully
        self.totalFocusSeconds = totalFocusSeconds
        self.overrideEvents = []
    }
}
