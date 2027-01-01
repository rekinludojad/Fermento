import Foundation
import SwiftUI

#if canImport(AlarmKit)
import AlarmKit
#endif

struct DoughAlarmMetadata: Hashable {
    var batchName: String
    var stepTitle: String
}

#if canImport(AlarmKit)
@available(iOS 26.0, *)
extension DoughAlarmMetadata: AlarmMetadata {}
#endif

@MainActor
final class AlarmService {
    static let shared = AlarmService()

    func requestAuthorization() async {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            _ = try? await AlarmManager.shared.requestAuthorization()
        }
        #endif
    }

    func reschedule(for batch: DoughBatch) async {
        await cancel(for: batch)
        let enabled = UserDefaults.standard.object(forKey: "fermento.alarmsEnabled") as? Bool ?? true
        guard enabled else { return }
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            await scheduleAlarmKit(for: batch)
        }
        #endif
    }

    func cancel(for batch: DoughBatch) async {
        #if canImport(AlarmKit)
        if #available(iOS 26.0, *) {
            // Step IDs are stable across app launches and schedule rescheduling.
            // Use them as AlarmKit IDs so an alarm can always be cancelled after relaunch.
            let ids = Set(batch.steps.map(\.id) + batch.alarmIDs.compactMap(UUID.init(uuidString:)))
            for id in ids {
                try? AlarmManager.shared.cancel(id: id)
            }
        }
        #endif
    }

    #if canImport(AlarmKit)
    @available(iOS 26.0, *)
    private func scheduleAlarmKit(for batch: DoughBatch) async {
        let importantKinds: Set<GuideStepKind> = [.autolyse, .addLeaven, .fridgeIn, .balling, .temper, .bake]
        let upcoming = batch.steps.filter {
            importantKinds.contains($0.kind) && !$0.isComplete && $0.scheduledAt > Date()
        }.prefix(3)
        for step in upcoming {
            let id = step.id
            let stopButton = AlarmButton(
                text: LocalizedStringResource(stringLiteral: "Gotowe"),
                textColor: .white,
                systemImageName: "checkmark"
            )
            let alert = AlarmPresentation.Alert(
                title: LocalizedStringResource(stringLiteral: "\(batch.name): \(step.title)"),
                stopButton: stopButton
            )
            let presentation = AlarmPresentation(alert: alert)
            let attributes = AlarmAttributes<DoughAlarmMetadata>(
                presentation: presentation,
                metadata: DoughAlarmMetadata(batchName: batch.name, stepTitle: step.title),
                tintColor: Color(red: 0.77, green: 0.36, blue: 0.24)
            )
            let configuration = AlarmManager.AlarmConfiguration(
                countdownDuration: nil,
                schedule: .fixed(step.scheduledAt),
                attributes: attributes
            )
            do {
                _ = try await AlarmManager.shared.schedule(id: id, configuration: configuration)
            } catch {
                continue
            }
        }
    }
    #endif
}
