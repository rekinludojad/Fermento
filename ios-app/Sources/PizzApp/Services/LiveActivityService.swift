import Foundation
import ActivityKit

@MainActor
final class LiveActivityService {
    static let shared = LiveActivityService()

    func startOrUpdate(batch: DoughBatch) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let state = contentState(for: batch)
        if let existing = Activity<BatchActivityAttributes>.activities.first(where: { $0.attributes.batchID == batch.id.uuidString }) {
            Task {
                await existing.update(ActivityContent(state: state, staleDate: batch.currentStep?.scheduledAt))
            }
            return
        }
        let attributes = BatchActivityAttributes(batchID: batch.id.uuidString)
        let content = ActivityContent(state: state, staleDate: batch.currentStep?.scheduledAt)
        _ = try? Activity.request(attributes: attributes, content: content, pushType: nil)
    }

    func end(batchID: UUID) {
        for activity in Activity<BatchActivityAttributes>.activities where activity.attributes.batchID == batchID.uuidString {
            Task {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    private func contentState(for batch: DoughBatch) -> BatchActivityAttributes.ContentState {
        let next = batch.currentStep
        let date = next?.scheduledAt ?? batch.readyDate
        return BatchActivityAttributes.ContentState(
            batchName: batch.name,
            phaseName: batch.currentPhaseName,
            nextAction: next?.title ?? "Gotowe do wypieku",
            nextActionDate: date,
            progress: min(FermentationModel.forecast(batch: batch).currentProgress, 1),
            remainingLabel: TimeFormat.countdown(to: date)
        )
    }
}
