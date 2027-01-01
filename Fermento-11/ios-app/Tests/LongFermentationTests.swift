import XCTest
@testable import Fermento

final class LongFermentationTests: XCTestCase {
    func testDurationPresetsCoverSameDayThroughFiveDaysAndClampAtSeven() {
        XCTAssertEqual(FermentationDuration.presets, [24, 48, 72, 96, 120])
        XCTAssertEqual(FermentationDuration.clamp(3), 4)
        XCTAssertEqual(FermentationDuration.clamp(200), 168)
        XCTAssertEqual(FermentationDuration.presetLabel(120), "120 h · 5 dni")
    }

    func testFiveDaySchedulePlacesBakeAtOneHundredTwentyHours() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.targetFermentationHours = 120
        recipe.flourW = 340
        recipe.leaveningPercent = FermentationModel.suggestedLeaveningPercent(kind: .freshYeast, hours: 120, fridgeC: 4)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        let bake = steps.last { $0.kind == .bake }
        XCTAssertEqual(bake!.scheduledAt.timeIntervalSince(start) / 3600, 120, accuracy: 0.05)
        XCTAssertTrue(steps.contains { $0.kind == .fridgeIn })
        XCTAssertLessThan(recipe.leaveningPercent, 0.08)
        XCTAssertGreaterThan(recipe.leaveningPercent, 0.02)
    }

    func testHighWFlourHoldsFiveDayColdFermentWhileWeakFlourWarns() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let strong = batch(flourW: 340, hours: 120, start: start)
        let weak = batch(flourW: 220, hours: 120, start: start)
        let strongForecast = FermentationModel.forecast(batch: strong, now: start.addingTimeInterval(24 * 3600))
        let weakForecast = FermentationModel.forecast(batch: weak, now: start.addingTimeInterval(24 * 3600))
        let strongAnalysis = FermentationModel.analyze(batch: strong, forecast: strongForecast)
        let weakAnalysis = FermentationModel.analyze(batch: weak, forecast: weakForecast)

        XCTAssertGreaterThan(FermentationModel.flourEnduranceHours(w: 340, fridgeC: 4), 120)
        XCTAssertLessThan(FermentationModel.flourEnduranceHours(w: 220, fridgeC: 4), 120)
        XCTAssertNil(strongAnalysis.flourWarning)
        XCTAssertNotNil(weakAnalysis.flourWarning)
        XCTAssertTrue(weakAnalysis.flourWarning?.contains("W 220") == true)
        XCTAssertGreaterThan(strongForecast.points.count, 10)
        XCTAssertGreaterThan(strong.readyDate.timeIntervalSince(start) / 3600, 119)
    }

    func testColderFridgeExtendsFlourEndurance() {
        let cold = FermentationModel.flourEnduranceHours(w: 320, fridgeC: 2)
        let warm = FermentationModel.flourEnduranceHours(w: 320, fridgeC: 6)
        XCTAssertGreaterThan(cold, warm)
        XCTAssertGreaterThan(FermentationModel.flourEnduranceHours(w: 380, fridgeC: 3), 140)
    }

    func testKitchenTimelineKeepsFiveDayTasksOnTheirOwnDay() {
        let calendar = Calendar(identifier: .gregorian)
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let start = calendar.startOfDay(for: now)
        let dayFive = calendar.date(byAdding: .day, value: 4, to: start)!.addingTimeInterval(18 * 3600)
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: start)!.addingTimeInterval(10 * 3600)
        let tasks = [
            KitchenTask(id: "a", batchID: UUID(), batchName: "48 h", title: "Wypiek", kind: .bake, date: tomorrow),
            KitchenTask(id: "b", batchID: UUID(), batchName: "120 h", title: "Wypiek", kind: .bake, date: dayFive)
        ]
        let groups = KitchenTimeline.groups(tasks: tasks, now: now, calendar: calendar)
        XCTAssertEqual(groups.count, 2)
        XCTAssertEqual(groups[0].title, "Jutro")
        XCTAssertEqual(groups[1].tasks.first?.batchName, "120 h")
        XCTAssertNotEqual(groups[1].title, "Później")
    }

    func testChartDayLabelsAdvanceAcrossFiveDays() {
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let dayFive = start.addingTimeInterval(4 * 24 * 3600 + 3 * 3600)
        XCTAssertEqual(FermentationDuration.dayLabel(for: start, start: start), "Dzień 1")
        XCTAssertEqual(FermentationDuration.dayLabel(for: dayFive, start: start), "Dzień 5")
    }

    private func batch(flourW: Double, hours: Double, start: Date) -> DoughBatch {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.flourW = flourW
        recipe.targetFermentationHours = hours
        recipe.leaveningPercent = FermentationModel.suggestedLeaveningPercent(kind: recipe.leaveningKind, hours: hours, fridgeC: 4)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        return DoughBatch(
            name: "Długie \(Int(hours)) h",
            recipe: recipe,
            startedAt: start,
            steps: steps,
            log: [
                FermentationLogEntry(stage: .mixing, startedAt: start, endedAt: start.addingTimeInterval(2 * 3600), doughTemperatureC: 23, ambientTemperatureC: 22),
                FermentationLogEntry(stage: .cooling, startedAt: start.addingTimeInterval(3 * 3600), doughTemperatureC: 4, ambientTemperatureC: 4)
            ]
        )
    }
}
