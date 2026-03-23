import Foundation
import UserNotifications

struct AlertService {
    static let thresholdCategoryID = "SPEND_THRESHOLD"
    static let thresholdNotificationID = "daily-threshold-alert"

    // MARK: - Permission

    static func requestAuthorization() async {
        try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
    }

    // MARK: - Threshold alert

    /// Fires a notification if `currentSpend` exceeds `threshold`.
    /// Fires at most once per calendar day (checked via UserDefaults).
    static func checkThreshold(currentSpend: Double, threshold: Double) {
        guard threshold > 0, currentSpend >= threshold else { return }

        let today = Calendar.current.startOfDay(for: .now)
        let key = "lastThresholdAlertDate"
        if let last = UserDefaults.standard.object(forKey: key) as? Date,
           Calendar.current.isDate(last, inSameDayAs: today) {
            return // Already alerted today
        }

        UserDefaults.standard.set(today, forKey: key)
        scheduleThresholdNotification(spend: currentSpend, threshold: threshold)
    }

    private static func scheduleThresholdNotification(spend: Double, threshold: Double) {
        let content = UNMutableNotificationContent()
        content.title = "ClaudeSpend Alert"
        content.body = String(format: "Today's API spend $%.2f has exceeded your $%.2f daily threshold.", spend, threshold)
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: thresholdNotificationID,
            content: content,
            trigger: nil  // deliver immediately
        )

        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("Notification error: \(error)") }
        }
    }
}
