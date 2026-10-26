import Foundation
import UserNotifications

/// iOS 18 reminders. These are ordinary notifications, not silent-mode alarms.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }
}

@MainActor
final class AlarmService {
    private let center = UNUserNotificationCenter.current()
    private let presenter = NotificationPresenter()

    init() { center.delegate = presenter }

    func checkCapacity(_ plan: AlarmPlan, replacing ids: [UUID] = []) async throws {
        let pending = await center.pendingNotificationRequests()
        let replaced = Set(ids.map(\.uuidString))
        let retained = pending.filter { !replaced.contains($0.identifier) }.count
        let needed = plan.reminderSchedules(after: Date()).count
        guard retained + needed <= 60 else {
            throw AppError.message("This alarm needs \(needed) notification slots; only \(max(0, 60 - retained)) of 60 are available. Choose a shorter duration or disable another lock screen alarm.")
        }
    }

    func schedule(_ plan: AlarmPlan, soundName: String, record: (UUID) throws -> Void) async throws {
        guard try await center.requestAuthorization(options: [.alert, .sound]) else {
            throw AppError.message("Allow notifications in Settings to use notification reminders. Timed bedside mode does not need notification permission.")
        }
        let settings = await center.notificationSettings()
        guard settings.soundSetting == .enabled else {
            throw AppError.message("Enable Sounds in Settings → Notifications → Shabbos Clock, or choose timed bedside mode.")
        }
        let schedules = plan.reminderSchedules(after: Date())
        guard !schedules.isEmpty else { throw AppError.message("Choose a date and time in the future.") }
        // A longer alarm uses multiple slots for each occurrence.
        try await checkCapacity(plan)
        for schedule in schedules {
            let id = UUID()
            try record(id)
            let content = UNMutableNotificationContent()
            content.title = plan.name
            content.body = "Your Shabbos Clock reminder."
            content.threadIdentifier = plan.id.uuidString
            content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: soundName))
            let trigger = UNCalendarNotificationTrigger(dateMatching: schedule.components, repeats: schedule.repeats)
            try await center.add(UNNotificationRequest(identifier: id.uuidString, content: content, trigger: trigger))
        }
    }

    func cancel(_ ids: [UUID]) throws {
        let identifiers = ids.map(\.uuidString)
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        center.removeDeliveredNotifications(withIdentifiers: identifiers)
    }
}

enum AppError: LocalizedError {
    case message(String)
    var errorDescription: String? { if case .message(let text) = self { return text }; return nil }
}
