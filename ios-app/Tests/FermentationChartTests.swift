import XCTest
@testable import Fermento

final class FermentationChartTests: XCTestCase {
    func testColderFridgeDelaysPeakAndWindow() {
        let batch = sampleBatch()
        let now = batch.startedAt.addingTimeInterval(6 * 3600)
        let baseline = FermentationModel.forecast(batch: batch, now: now)
        let colder = FermentationModel.compare(
            batch: batch,
            scenario: FermentationWhatIf(fridgeC: 2, kitchenC: 22, bakeShiftHours: 0),
            now: now
        )
        XCTAssertGreaterThan(colder.scenario.peakDate, baseline.peakDate)
        XCTAssertGreaterThan(colder.peakDeltaHours, 0.2)
        XCTAssertGreaterThan(colder.windowStartDeltaHours, 0)
    }

    func testWarmerKitchenAdvancesPeak() {
        let batch = sampleBatch()
        let now = batch.startedAt.addingTimeInterval(3 * 3600)
        let comparison = FermentationModel.compare(
            batch: batch,
            scenario: FermentationWhatIf(fridgeC: 4, kitchenC: 28, bakeShiftHours: 0),
            now: now
        )
        XCTAssertLessThan(comparison.peakDeltaHours, -0.1)
        XCTAssertLessThan(comparison.scenario.peakDate, comparison.baseline.peakDate)
    }

    func testBakeShiftMovesPeakWindow() {
        let batch = sampleBatch()
        let now = batch.startedAt.addingTimeInterval(8 * 3600)
        let later = FermentationModel.compare(
            batch: batch,
            scenario: FermentationWhatIf(fridgeC: 4, kitchenC: 22, bakeShiftHours: 6),
            now: now
        )
        XCTAssertGreaterThan(later.peakDeltaHours, 0.4)
        XCTAssertEqual(
            later.peakDeltaHours,
            later.scenario.peakDate.timeIntervalSince(later.baseline.peakDate) / 3600,
            accuracy: 0.001
        )
        let earlier = FermentationModel.compare(
            batch: batch,
            scenario: FermentationWhatIf(fridgeC: 4, kitchenC: 22, bakeShiftHours: -6),
            now: now
        )
        XCTAssertLessThan(earlier.peakDeltaHours, later.peakDeltaHours)
    }

    func testInspectionStatusAndCurveAnalysisUseModelNumbers() {
        let batch = sampleBatch()
        let now = batch.startedAt.addingTimeInterval(10 * 3600)
        let forecast = FermentationModel.forecast(batch: batch, now: now)
        let early = FermentationModel.inspect(batch: batch, forecast: forecast, at: batch.startedAt.addingTimeInterval(1 * 3600))
        XCTAssertEqual(early.status, .under)
        XCTAssertGreaterThan(early.doughC, 0)
        XCTAssertFalse(early.phase.isEmpty)

        let analysis = FermentationModel.analyze(batch: batch, forecast: forecast)
        XCTAssertEqual(analysis.peakDate, forecast.peakDate)
        XCTAssertEqual(analysis.bakeDate, batch.readyDate)
        XCTAssertEqual(
            analysis.peakVsBakeHours,
            forecast.peakDate.timeIntervalSince(batch.readyDate) / 3600,
            accuracy: 0.001
        )
        XCTAssertFalse(analysis.recommendation.isEmpty)
        XCTAssertTrue(analysis.summary.contains("Szczyt"))
        XCTAssertNil(analysis.flourWarning)
        XCTAssertGreaterThan(FermentationModel.flourEnduranceHours(w: 270), 48)
        XCTAssertLessThan(FermentationModel.flourEnduranceHours(w: 200), 72)
    }

    func testFallbackAdvisorExplainsChartMomentWithoutInventingASecondModel() {
        let batch = sampleBatch()
        let context = AdvisorContextBuilder.context(for: batch, now: batch.startedAt.addingTimeInterval(4 * 3600))
        let reply = FallbackDoughAdvisor.answer(
            question: "Oceń ten moment krzywej: dojrzałość 42%, status niedofermentowane.",
            context: context
        )
        XCTAssertTrue(reply.contains(batch.name) || reply.contains("okn") || reply.contains("postęp") || reply.contains("Krzywa"))
        XCTAssertFalse(reply.contains("ChatGPT"))
    }

    private func sampleBatch() -> DoughBatch {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        return DoughBatch(
            name: "Wykres 48 h",
            recipe: recipe,
            startedAt: start,
            steps: steps,
            log: [
                FermentationLogEntry(stage: .mixing, startedAt: start, endedAt: start.addingTimeInterval(2 * 3600), doughTemperatureC: 23, ambientTemperatureC: 22),
                FermentationLogEntry(stage: .cooling, startedAt: start.addingTimeInterval(3 * 3600), doughTemperatureC: 5, ambientTemperatureC: 4)
            ]
        )
    }
}
