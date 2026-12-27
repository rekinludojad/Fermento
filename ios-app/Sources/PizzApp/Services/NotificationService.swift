import Foundation
import UserNotifications

protocol NotificationScheduling {
    func reschedule(for batch: DoughBatch) async
    func rescheduleAll(batches: [DoughBatch]) async
    func cancel(for batch: DoughBatch) async
    func requestAuthorization() async
}

final class NotificationService: NotificationScheduling {
    static let shared = NotificationService()

    func requestAuthorization() async {
        let center = UNUserNotificationCenter.current()
        _ = try? await center.requestAuthorization(options: [.alert, .sound, .badge])
        await AlarmService.shared.requestAuthorization()
    }

    func reschedule(for batch: DoughBatch) async {
        await cancel(for: batch)
        guard batch.status == .active else { return }
        let enabled = UserDefaults.standard.object(forKey: "pizzapp.notificationsEnabled") as? Bool ?? true
        guard enabled else { return }
        let center = UNUserNotificationCenter.current()
        for step in batch.steps where !step.isComplete && step.scheduledAt > Date().addingTimeInterval(-60) {
            let content = UNMutableNotificationContent()
            content.title = batch.name
            content.body = step.title + " — " + step.instruction
            content.sound = .default
            content.userInfo = ["batchID": batch.id.uuidString, "stepID": step.id.uuidString]
            let interval = max(step.scheduledAt.timeIntervalSinceNow, 1)
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: interval, repeats: false)
            let request = UNNotificationRequest(
                identifier: notificationID(batch: batch, step: step),
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
        await AlarmService.shared.reschedule(for: batch)
    }

    func rescheduleAll(batches: [DoughBatch]) async {
        for batch in batches {
            await reschedule(for: batch)
        }
    }

    func cancel(for batch: DoughBatch) async {
        let ids = batch.steps.map { notificationID(batch: batch, step: $0) }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
        await AlarmService.shared.cancel(for: batch)
    }

    private func notificationID(batch: DoughBatch, step: GuideStep) -> String {
        "pizzapp.\(batch.id.uuidString).\(step.id.uuidString)"
    }
}
