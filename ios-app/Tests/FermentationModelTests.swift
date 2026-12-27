import XCTest
@testable import PizzApp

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
