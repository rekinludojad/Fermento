import XCTest
@testable import Fermento

final class CommercialBatchTests: XCTestCase {
    func testBallCountClampSupportsPizzeriaScale() {
        XCTAssertEqual(BallCountMath.clamp(0), 1)
        XCTAssertEqual(BallCountMath.clamp(85), 85)
        XCTAssertEqual(BallCountMath.clamp(250), 250)
        XCTAssertEqual(BallCountMath.clamp(500), 500)
        XCTAssertEqual(BallCountMath.clamp(900), 500)
    }

    func testBriefParserKeepsCommercialBallCounts() {
        let brief = KreatorBriefParser.parse("85 kulek 275g, duże ranty, piec 450/350, 72h")
        XCTAssertEqual(brief.ballCount, 85)
        var recipe = KreatorMath.seededRecipe(oven: nil)
        recipe = KreatorBriefParser.apply(brief, to: recipe)
        XCTAssertEqual(recipe.ballCount, 85)
    }

    func testEightyFiveBallBatchScalesWithoutClamping() {
        assertCommercialBatch(ballCount: 85, ballWeight: 275)
    }

    func testTwoHundredFiftyBallBatchScalesWithoutClamping() {
        assertCommercialBatch(ballCount: 250, ballWeight: 275)
    }

    private func assertCommercialBatch(ballCount: Int, ballWeight: Double) {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.ballCount = ballCount
        recipe.ballWeightGrams = ballWeight
        recipe.prefermentStyle = .biga

        XCTAssertEqual(recipe.ballCount, ballCount)
        XCTAssertEqual(recipe.totalDoughGrams, Double(ballCount) * ballWeight, accuracy: 0.01)

        let scaled = DoughMath.scale(recipe)
        XCTAssertEqual(scaled.totalDoughGrams, recipe.totalDoughGrams, accuracy: 0.05)
        XCTAssertGreaterThan(scaled.totalFlourGrams, 1_000)
        XCTAssertGreaterThan(scaled.totalWaterGrams, 1_000)
        XCTAssertGreaterThan(scaled.saltGrams, 10)
        XCTAssertGreaterThan(scaled.yeastGrams, 0)
        XCTAssertTrue(scaled.totalFlourGrams.isFinite)
        XCTAssertTrue(scaled.yeastGrams.isFinite)

        let loads = MixerSplitMath.split(recipe: recipe, capacityKg: 32)
        XCTAssertEqual(loads.count, Int(ceil(recipe.totalDoughGrams / 32_000)))
        XCTAssertTrue(loads.allSatisfy { $0.doughGrams <= 32_000 + 1 && $0.flourGrams <= 20_000 + 1 })
        XCTAssertEqual(loads.reduce(0) { $0 + $1.doughGrams }, scaled.totalDoughGrams, accuracy: 0.2)

        let trays = TraySizingMath.plan(diameterCm: 32, crust: .classic, ballCount: ballCount)
        XCTAssertGreaterThan(trays.traysNeeded, 1)
        XCTAssertEqual(trays.traysNeeded, Int(ceil(Double(ballCount) / Double(trays.ballsPerTray))))

        let boxes = TrayMath.boxes(for: recipe)
        XCTAssertEqual(boxes.reduce(0) { $0 + $1.ballCount }, ballCount)

        let pull = PullListMath.consolidate(recipes: [recipe])
        XCTAssertFalse(pull.isEmpty)
        XCTAssertTrue(pull.allSatisfy { $0.grams.isFinite && $0.grams > 0 })
        XCTAssertTrue(TimeFormat.grams(scaled.totalDoughGrams).contains("kg") || scaled.totalDoughGrams < 10_000)
    }
}
