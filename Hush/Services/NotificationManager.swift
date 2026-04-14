import Foundation
import UserNotifications

/// Manages local notification scheduling for session events.
final class NotificationManager {
    private let center = UNUserNotificationCenter.current()

    /// Requests notification permission. Non-blocking — returns immediately.
    func requestPermissionIfNeeded() {
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    /// Pre-schedules all interval-end notifications for an entire session cycle.
    func scheduleSessionNotifications(for profile: TimerProfile) {
        let cycles = profile.cyclesBeforeLongBreak
        var cumulativeSeconds: TimeInterval = 0

        for i in 1...cycles {
            // Work interval end
            cumulativeSeconds += TimeInterval(profile.workDurationSeconds)
            scheduleNotification(
                id: "hush-work-\(i)-end",
                title: "Time for a break!",
                body: "You completed a focus interval. Take a breather.",
                afterSeconds: cumulativeSeconds
            )

            // Break interval end
            let isLast = i == cycles
            let breakDuration = isLast
                ? profile.longBreakDurationSeconds
                : profile.shortBreakDurationSeconds
            cumulativeSeconds += TimeInterval(breakDuration)

            if isLast {
                // Session complete notification instead of break-end
                let totalFocusMinutes = (profile.workDurationSeconds * cycles) / 60
                scheduleNotification(
                    id: "hush-session-complete",
                    title: "Session complete!",
                    body: "You focused for \(totalFocusMinutes) minutes. Great work.",
                    afterSeconds: cumulativeSeconds
                )
            } else {
                scheduleNotification(
                    id: "hush-break-\(i)-end",
                    title: "Break's over",
                    body: "Ready to focus? Your next interval is starting.",
                    afterSeconds: cumulativeSeconds
                )
            }
        }
    }

    /// Cancels all pending Hush notifications.
    func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }

    private func scheduleNotification(id: String, title: String, body: String, afterSeconds: TimeInterval) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, afterSeconds), repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        center.add(request)
    }
}
