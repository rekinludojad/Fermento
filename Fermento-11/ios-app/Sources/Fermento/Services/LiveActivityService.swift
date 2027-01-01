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
        let forecast = FermentationModel.forecast(batch: batch)
        let lastDone = batch.steps.last(where: { $0.isComplete })?.completedAt
            ?? batch.steps.last(where: { $0.isComplete })?.scheduledAt
            ?? batch.startedAt
        return BatchActivityAttributes.ContentState(
            batchName: batch.name,
            phaseName: livePhase(for: next).polishName,
            nextAction: next?.title ?? "Gotowe do wypieku",
            nextActionDate: date,
            progress: min(forecast.currentProgress, 1),
            remainingLabel: TimeFormat.countdown(to: date),
            phaseKind: livePhase(for: next),
            phaseStartedAt: lastDone,
            ballCount: batch.recipe.ballCount,
            doughTempC: batch.log.last?.doughTemperatureC,
            targetTempC: 19,
            maturityPercent: Int((min(max(forecast.currentProgress, 0), 1) * 100).rounded())
        )
    }

    private func livePhase(for step: GuideStep?) -> LivePhaseKind {
        switch step?.kind {
        case .balling: return .balling
        case .fridgeIn: return .cooling
        case .temper, .bake: return .tempering
        default: return .mixing
        }
    }
}
