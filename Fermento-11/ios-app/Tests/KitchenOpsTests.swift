import XCTest
@testable import Fermento

final class KitchenOpsTests: XCTestCase {
    func testTraySplitAndRemainingBalls() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.ballCount = 12
        let boxes = TrayMath.boxes(for: recipe, ballsPerBox: 6)
        XCTAssertEqual(boxes.count, 2)
        XCTAssertEqual(boxes[0].ballCount, 6)
        XCTAssertTrue(boxes[0].title.contains("Kuweta #1"))
        var batch = DoughBatch(name: "Test", recipe: recipe, startedAt: Date(), steps: [], boxes: boxes)
        batch.boxes[0].usedBalls = 2
        XCTAssertEqual(batch.remainingBalls, 10)
    }

    func testTemperingPullsEarlierInHotKitchen() {
        let service = Date(timeIntervalSince1970: 1_800_010_000)
        let cool = TemperingMath.plan(serviceStart: service, kitchenC: 19, fridgeC: 4, ballWeightGrams: 270)
        let hot = TemperingMath.plan(serviceStart: service, kitchenC: 30, fridgeC: 4, ballWeightGrams: 270)
        XCTAssertLessThan(hot.temperHours, cool.temperHours)
        XCTAssertGreaterThan(hot.pullAt, cool.pullAt)
        XCTAssertEqual(cool.targetDoughC, 19, accuracy: 0.01)
    }

    func testShiftTagsSuggestConcreteAdjustments() {
        let hard = ShiftAdjustment.suggestion(for: .hardRim)
        XCTAssertEqual(hard.hydrationDelta, 2, accuracy: 0.01)
        let over = ShiftAdjustment.suggestion(for: .slightlyOver)
        XCTAssertEqual(over.yeastFactor, 0.85, accuracy: 0.001)
        XCTAssertEqual(over.hoursDelta, -4, accuracy: 0.01)
        var recipe = StylePresets.recipe(for: .neapolitan)
        let adjusted = ShiftAdjustment.suggestion(for: .underproofed).apply(to: recipe)
        XCTAssertGreaterThan(adjusted.leaveningPercent, recipe.leaveningPercent)
        XCTAssertGreaterThan(adjusted.targetFermentationHours, recipe.targetFermentationHours)
        recipe = ShiftAdjustment.suggestion(for: .perfect).apply(to: recipe)
        XCTAssertEqual(recipe.hydrationPercent, StylePresets.recipe(for: .neapolitan).hydrationPercent, accuracy: 0.01)
    }
}
