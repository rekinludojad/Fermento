import XCTest
@testable import Fermento

final class GuidedScheduleTests: XCTestCase {
    func testFortyEightHourScheduleHasFridgeBallingAndTemper() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)

        XCTAssertEqual(steps.first?.kind, .autolyse)
        XCTAssertEqual(steps.last?.kind, .bake)
        XCTAssertNotNil(GuidedSchedule.fridgeStep(in: steps))
        XCTAssertNotNil(GuidedSchedule.ballingStep(in: steps))
        XCTAssertNotNil(GuidedSchedule.temperStep(in: steps))

        let bake = steps.last!.scheduledAt
        XCTAssertEqual(bake.timeIntervalSince(start) / 3600, 48, accuracy: 0.01)

        let fridge = GuidedSchedule.fridgeStep(in: steps)!.scheduledAt
        let temper = GuidedSchedule.temperStep(in: steps)!.scheduledAt
        XCTAssertGreaterThan(temper, fridge)
        XCTAssertEqual(bake.timeIntervalSince(temper) / 3600, 2, accuracy: 0.05)
    }

    func testBakeAnchoredScheduleEndsAtRequestedDate() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let bakeDate = Date(timeIntervalSince1970: 1_900_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, endingAt: bakeDate)

        XCTAssertEqual(steps.last?.scheduledAt, bakeDate)
        XCTAssertLessThan(steps.first!.scheduledAt, bakeDate)
        XCTAssertEqual(
            steps.last!.scheduledAt.timeIntervalSince(steps.first!.scheduledAt) / 3600,
            recipe.targetFermentationHours,
            accuracy: 0.02
        )
    }

    func testLateCompletionShiftsRemainingSteps() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        let first = steps[0]
        let secondPlanned = steps[1].scheduledAt
        let late = first.scheduledAt.addingTimeInterval(12 * 60)
        steps = GuidedSchedule.complete(steps: steps, stepID: first.id, at: late)

        XCTAssertEqual(steps[0].completedAt, late)
        XCTAssertEqual(steps[1].scheduledAt.timeIntervalSince(secondPlanned), 12 * 60, accuracy: 0.5)
        XCTAssertEqual(GuidedSchedule.nextStep(in: steps)?.id, steps[1].id)
    }

    func testEarlyCompletionPullsRemainingStepsForward() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        var steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        let salt = steps.first { $0.kind == .addSalt }!
        let saltIndex = steps.firstIndex { $0.id == salt.id }!
        let nextPlanned = steps[saltIndex + 1].scheduledAt
        let early = salt.scheduledAt.addingTimeInterval(-8 * 60)
        steps = GuidedSchedule.complete(steps: steps, stepID: salt.id, at: early)
        XCTAssertEqual(steps[saltIndex + 1].scheduledAt.timeIntervalSince(nextPlanned), -8 * 60, accuracy: 0.5)
    }

    func testCountdownSaysNowWhenStepIsDue() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertEqual(TimeFormat.countdown(to: now.addingTimeInterval(20), now: now), "Teraz")
        XCTAssertEqual(TimeFormat.countdown(to: now.addingTimeInterval(-20), now: now), "Teraz")
        XCTAssertEqual(TimeFormat.countdown(to: now.addingTimeInterval(30 * 60), now: now), "Za 30 min")
        XCTAssertEqual(TimeFormat.countdown(to: now.addingTimeInterval(-180), now: now), "Spóźnione o 3 min")
        XCTAssertFalse(TimeFormat.countdown(to: now, now: now).contains("0 min"))
    }

    func testOilStepAppearsOnlyWhenOilIsUsed() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        let withoutOil = GuidedSchedule.makeSteps(for: recipe, start: Date())
        XCTAssertFalse(withoutOil.contains { $0.kind == .addOil })
        recipe.oilPercent = 2
        let withOil = GuidedSchedule.makeSteps(for: recipe, start: Date())
        XCTAssertTrue(withOil.contains { $0.kind == .addOil })
    }
}
