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
        let enabled = UserDefaults.standard.object(forKey: "fermento.notificationsEnabled") as? Bool ?? true
        guard enabled else { return }
        let center = UNUserNotificationCenter.current()
        // Only meaningful production milestones should interrupt the user.
        let importantKinds: Set<GuideStepKind> = [.autolyse, .addLeaven, .fridgeIn, .balling, .temper, .bake]
        for step in batch.steps where importantKinds.contains(step.kind) && !step.isComplete && step.scheduledAt > Date().addingTimeInterval(-60) {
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
        let center = UNUserNotificationCenter.current()
        let activeIDs = Set(batches.filter { $0.status == .active }.map { $0.id.uuidString })
        let pending = await center.pendingNotificationRequests()
        let delivered = await center.deliveredNotifications()
        let stalePending = pending.filter { request in
            guard request.identifier.hasPrefix("fermento.") else { return false }
            let parts = request.identifier.split(separator: ".")
            return parts.count >= 3 && !activeIDs.contains(String(parts[1]))
        }.map(\.identifier)
        let staleDelivered = delivered.filter { notification in
            let identifier = notification.request.identifier
            guard identifier.hasPrefix("fermento.") else { return false }
            let parts = identifier.split(separator: ".")
            return parts.count >= 3 && !activeIDs.contains(String(parts[1]))
        }.map { $0.request.identifier }
        center.removePendingNotificationRequests(withIdentifiers: stalePending)
        center.removeDeliveredNotifications(withIdentifiers: staleDelivered)
        for batch in batches {
            await reschedule(for: batch)
        }
    }

    func cancel(for batch: DoughBatch) async {
        let ids = batch.steps.map { notificationID(batch: batch, step: $0) }
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ids)
        center.removeDeliveredNotifications(withIdentifiers: ids)
        await AlarmService.shared.cancel(for: batch)
    }

    private func notificationID(batch: DoughBatch, step: GuideStep) -> String {
        "fermento.\(batch.id.uuidString).\(step.id.uuidString)"
    }
}
