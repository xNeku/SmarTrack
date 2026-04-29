//
//  NotificationManager.swift
//  SmarTrack
//

import Foundation
import Combine
import UserNotifications

@MainActor
final class NotificationManager: NSObject, ObservableObject {

    static let shared = NotificationManager()

    @Published var isAuthorized = false

    override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
    }

    // MARK: - Permission

    func requestPermission() async {
        do {
            let granted = try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            isAuthorized = granted
        } catch {
            print("[Notifications] Permission error: \(error)")
        }
    }

    func refreshStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        isAuthorized = settings.authorizationStatus == .authorized
    }

    // MARK: - Tasks

    func scheduleTaskReminder(for task: STTask) {
        guard let due = task.dueDate, !task.isCompleted else { return }
        let fireDate = due.addingTimeInterval(-15 * 60)
        guard fireDate > Date() else { return }

        let content          = UNMutableNotificationContent()
        content.title        = "Task due soon"
        content.subtitle     = task.title
        content.body         = task.notes.isEmpty ? "15 min remaining." : task.notes
        content.sound        = .default
        content.userInfo     = ["type": "task", "id": task.id.uuidString]
        content.categoryIdentifier = "TASK"

        schedule(id: "task-\(task.id.uuidString)", content: content, at: fireDate)
    }

    // MARK: - Routines

    func scheduleRoutineReminder(for routine: STRoutine) {
        guard routine.isActive, let time = routine.scheduledTime else { return }

        let content      = UNMutableNotificationContent()
        content.title    = "Routine reminder"
        content.subtitle = routine.title
        content.body     = "\(routine.frequency.rawValue) · \(routine.streak > 1 ? "🔥 \(routine.streak) day streak" : "Start your streak!")"
        content.sound    = .default
        content.userInfo = ["type": "routine", "id": routine.id.uuidString]

        let components  = Calendar.current.dateComponents([.hour, .minute], from: time)
        let trigger     = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request     = UNNotificationRequest(identifier: "routine-\(routine.id.uuidString)", content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("[Notifications] Routine error: \(error)") }
        }
    }

    // MARK: - Events

    func scheduleEventReminder(for event: STEvent) {
        let fireDate = event.startDate.addingTimeInterval(-15 * 60)
        guard fireDate > Date() else { return }

        let content      = UNMutableNotificationContent()
        content.title    = "Event starting soon"
        content.subtitle = event.title
        content.body     = event.location.isEmpty ? "15 min away." : "📍 \(event.location)"
        content.sound    = .default
        content.userInfo = ["type": "event", "id": event.id.uuidString]

        schedule(id: "event-\(event.id.uuidString)", content: content, at: fireDate)
    }

    // MARK: - Day Review

    func scheduleDayReviews(morningHour: Int = 9, eveningHour: Int = 21) {
        scheduleReview(
            id: "morning-review",
            title: "Good morning ☀️",
            body: "Open SmarTrack to plan your day.",
            hour: morningHour, minute: 0
        )
        scheduleReview(
            id: "evening-review",
            title: "Evening wrap-up 🌙",
            body: "How did your day go? Log your progress.",
            hour: eveningHour, minute: 0
        )
    }

    func cancelDayReviews() {
        remove(ids: ["morning-review", "evening-review"])
    }

    // MARK: - Helpers

    func remove(ids: [String]) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
        UNUserNotificationCenter.current().removeDeliveredNotifications(withIdentifiers: ids)
    }

    private func schedule(id: String, content: UNMutableNotificationContent, at date: Date) {
        let comps   = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("[Notifications] Schedule error: \(error)") }
        }
    }

    private func scheduleReview(id: String, title: String, body: String, hour: Int, minute: Int) {
        let content   = UNMutableNotificationContent()
        content.title = title
        content.body  = body
        content.sound = .default
        content.userInfo = ["type": id]

        var comps   = DateComponents()
        comps.hour  = hour
        comps.minute = minute

        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { print("[Notifications] Review error: \(error)") }
        }
    }
}

// MARK: - Delegate

extension NotificationManager: UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler handler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        handler([.banner, .sound])
    }

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler handler: @escaping () -> Void
    ) {
        handler()
    }
}
