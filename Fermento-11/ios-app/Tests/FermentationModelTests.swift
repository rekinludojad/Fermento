import XCTest
@testable import Fermento

final class FermentationModelTests: XCTestCase {
    func testColderDoughFermentsSlower() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let warm = FermentationModel.hourlyRate(recipe: recipe, temperatureC: 22)
        let cold = FermentationModel.hourlyRate(recipe: recipe, temperatureC: 4)
        XCTAssertGreaterThan(warm, cold * 3)
    }

    func testHigherYeastDoseIncreasesRate() {
        var low = StylePresets.recipe(for: .neapolitan)
        var high = low
        low.leaveningPercent = 0.08
        high.leaveningPercent = 0.24
        XCTAssertGreaterThan(
            FermentationModel.hourlyRate(recipe: high, temperatureC: 20),
            FermentationModel.hourlyRate(recipe: low, temperatureC: 20)
        )
    }

    func testForecastContainsRecordedAndForecastPoints() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        let batch = DoughBatch(
            name: "Test",
            recipe: recipe,
            startedAt: start,
            steps: steps,
            log: [
                FermentationLogEntry(stage: .mixing, startedAt: start, endedAt: start.addingTimeInterval(2 * 3600), doughTemperatureC: 23, ambientTemperatureC: 24),
                FermentationLogEntry(stage: .cooling, startedAt: start.addingTimeInterval(2.5 * 3600), endedAt: start.addingTimeInterval(20 * 3600), doughTemperatureC: 5, ambientTemperatureC: 4)
            ]
        )
        let forecast = FermentationModel.forecast(batch: batch, now: start.addingTimeInterval(20 * 3600))
        XCTAssertTrue(forecast.points.contains { $0.kind == .recorded })
        XCTAssertTrue(forecast.points.contains { $0.kind == .forecast })
        XCTAssertGreaterThan(forecast.readyWindowEnd, forecast.readyWindowStart)
        XCTAssertTrue(forecast.note.contains("szacunkiem") || forecast.note.contains("Prognoza"))
        XCTAssertGreaterThan(forecast.currentProgress, 0)
    }

    func testForecastIntegratesElapsedTimeWithoutLogs() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        let batch = DoughBatch(name: "No logs", recipe: recipe, startedAt: start, steps: steps, log: [])

        let now = start.addingTimeInterval(8 * 3600)
        let forecast = FermentationModel.forecast(batch: batch, now: now)
        let currentPoint = FermentationModel.sample(forecast: forecast, at: now)

        XCTAssertGreaterThan(forecast.currentProgress, 0)
        XCTAssertEqual(currentPoint?.progress ?? 0, forecast.currentProgress, accuracy: 0.0001)
        XCTAssertTrue(forecast.points.contains { $0.kind == .forecast && $0.date == now })
    }

    func testUnloggedForecastUsesSeparateKitchenFridgeAndTemperingPhases() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        let batch = DoughBatch(name: "Preview", recipe: recipe, startedAt: start, steps: steps, log: [])
        let bake = batch.readyDate

        let baseline = FermentationModel.forecast(
            batch: batch,
            scenario: FermentationWhatIf.baseline,
            now: bake
        )
        let coldFridge = FermentationModel.forecast(
            batch: batch,
            scenario: FermentationWhatIf(fridgeC: 2, kitchenC: 22, bakeShiftHours: 0),
            now: bake
        )

        let phaseTemperatures = Set(
            baseline.points
                .filter { $0.kind == .forecast && $0.date <= bake }
                .map { Int($0.temperatureC.rounded()) }
        )
        XCTAssertTrue(phaseTemperatures.contains(22), "Kitchen phase should use room temperature")
        XCTAssertTrue(phaseTemperatures.contains(4), "Cold phase should use fridge temperature")
        XCTAssertTrue(phaseTemperatures.contains(20), "Tempering phase should use temper temperature")
        XCTAssertLessThan(coldFridge.currentProgress, baseline.currentProgress)
    }

    func testOverlappingLogsDoNotDoubleCountFermentationTime() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        let now = start.addingTimeInterval(10 * 3600)

        let first = FermentationLogEntry(
            stage: .mixing,
            startedAt: start,
            endedAt: start.addingTimeInterval(5 * 3600),
            doughTemperatureC: 23,
            ambientTemperatureC: 24
        )
        let overlappingSecond = FermentationLogEntry(
            stage: .cooling,
            startedAt: start.addingTimeInterval(3 * 3600),
            endedAt: now,
            doughTemperatureC: 5,
            ambientTemperatureC: 4
        )
        let sequentialSecond = FermentationLogEntry(
            stage: .cooling,
            startedAt: start.addingTimeInterval(5 * 3600),
            endedAt: now,
            doughTemperatureC: 5,
            ambientTemperatureC: 4
        )

        let overlapping = DoughBatch(name: "Overlap", recipe: recipe, startedAt: start, steps: steps, log: [first, overlappingSecond])
        let sequential = DoughBatch(name: "Sequential", recipe: recipe, startedAt: start, steps: steps, log: [first, sequentialSecond])
        let overlappingForecast = FermentationModel.forecast(batch: overlapping, now: now)
        let sequentialForecast = FermentationModel.forecast(batch: sequential, now: now)

        XCTAssertEqual(overlappingForecast.currentProgress, sequentialForecast.currentProgress, accuracy: 0.0001)
    }

    func testSaltAndStrongFlourSlowFermentation() {
        var mild = StylePresets.recipe(for: .neapolitan)
        var tight = mild
        mild.saltPercent = 2.2
        tight.saltPercent = 3.2
        mild.flourW = 240
        tight.flourW = 360
        XCTAssertGreaterThan(
            FermentationModel.hourlyRate(recipe: mild, temperatureC: 18),
            FermentationModel.hourlyRate(recipe: tight, temperatureC: 18)
        )
    }
}
