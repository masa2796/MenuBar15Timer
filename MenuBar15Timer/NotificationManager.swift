import Foundation
import UserNotifications

final class NotificationManager {
    static let shared = NotificationManager()

    private init() {}

    func requestAuthorizationIfNeeded() {
        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            guard settings.authorizationStatus == .notDetermined else { return }
            center.requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
        }
    }

    func sendTimerFinishedNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Timer finished"
        content.body = "Countdown reached 00:00."
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "timer.finished.\(UUID().uuidString)",
            content: content,
            trigger: nil
        )

        UNUserNotificationCenter.current().add(request)
    }
}
