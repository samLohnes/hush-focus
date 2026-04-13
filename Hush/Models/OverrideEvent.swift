import Foundation
import SwiftData

/// A single override event where the user broke focus during a work interval.
@Model
final class OverrideEvent {
    /// Unique identifier.
    @Attribute(.unique) var id: UUID
    /// The session this override occurred in.
    var session: FocusSession?
    /// When the override happened.
    var occurredAt: Date
    /// Which work interval (1-based).
    var workIntervalNumber: Int
    /// How many seconds into the work interval the override occurred.
    var secondsIntoInterval: Int

    init(
        id: UUID = UUID(),
        session: FocusSession? = nil,
        occurredAt: Date = .now,
        workIntervalNumber: Int = 1,
        secondsIntoInterval: Int = 0
    ) {
        self.id = id
        self.session = session
        self.occurredAt = occurredAt
        self.workIntervalNumber = workIntervalNumber
        self.secondsIntoInterval = secondsIntoInterval
    }
}
