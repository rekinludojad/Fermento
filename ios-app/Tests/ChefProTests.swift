import XCTest
@testable import PizzApp

final class ChefProTests: XCTestCase {
    func testDDTWaterTemperatureWithoutIce() {
        let result = DDTMath.calculate(
            DDTInput(targetDoughC: 24, roomC: 22, flourC: 20, mixer: .hand, waterGrams: 600, coldWaterC: 8)
        )
        // 24*3 - 22 - 20 - 2 = 28
        XCTAssertEqual(result.requiredWaterC, 28, accuracy: 0.01)
        XCTAssertFalse(result.needsIce)
        XCTAssertEqual(result.iceGrams, 0, accuracy: 0.01)
        XCTAssertEqual(result.coldWaterGrams, 600, accuracy: 0.01)
    }

    func testDDTIceSplitWhenColdWaterIsNeeded() {
        let result = DDTMath.calculate(
            DDTInput(targetDoughC: 22, roomC: 26, flourC: 25, mixer: .spiral, waterGrams: 500, coldWaterC: 12)
        )
        // 22*3 - 26 - 25 - 10 = 5
        XCTAssertEqual(result.requiredWaterC, 5, accuracy: 0.01)
        XCTAssertTrue(result.needsIce)
        XCTAssertEqual(result.iceGrams + result.coldWaterGrams, 500, accuracy: 0.05)
        XCTAssertGreaterThan(result.iceGrams, 0)
        // ice fraction = (12-5)/(12-0) = 7/12
        XCTAssertEqual(result.iceGrams, 500 * (7.0 / 12.0), accuracy: 0.2)
    }

    func testPoolishSplitsFlourAndWaterAcrossTwoStages() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.prefermentStyle = .poolish
        recipe.prefermentFlourPercent = 30
        recipe.prefermentHours = 16
        let scaled = DoughMath.scale(recipe)

        XCTAssertEqual(scaled.stages.count, 2)
        XCTAssertEqual(scaled.stages[0].title, "Etap 1: Preferment")
        XCTAssertEqual(scaled.stages[1].title, "Etap 2: Ciasto właściwe")
        guard let preferment = scaled.preferment else {
            return XCTFail("Poolish powinien dać preferment")
        }
        XCTAssertEqual(preferment.flourGrams, scaled.totalFlourGrams * 0.30, accuracy: 0.05)
        XCTAssertEqual(preferment.waterGrams, preferment.flourGrams, accuracy: 0.05)
        XCTAssertEqual(scaled.flourToAddGrams + preferment.flourGrams, scaled.totalFlourGrams, accuracy: 0.05)
        XCTAssertEqual(scaled.waterToAddGrams + preferment.waterGrams, scaled.totalWaterGrams, accuracy: 0.05)
    }

    func testBigaUsesConfiguredHydration() {
        var recipe = StylePresets.recipe(for: .roman)
        recipe.leaveningKind = .freshYeast
        recipe.leaveningPercent = 0.12
        recipe.prefermentStyle = .biga
        recipe.prefermentFlourPercent = 40
        recipe.bigaHydrationPercent = 45
        let scaled = DoughMath.scale(recipe)
        guard let preferment = scaled.preferment else {
            return XCTFail("Biga powinna dać preferment")
        }
        XCTAssertEqual(preferment.flourGrams, scaled.totalFlourGrams * 0.40, accuracy: 0.05)
        XCTAssertEqual(preferment.waterGrams / preferment.flourGrams, 0.45, accuracy: 0.001)
        XCTAssertEqual(scaled.stages.count, 2)
    }

    func testPrefermentStepsAreInsertedIntoSchedule() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.prefermentStyle = .poolish
        recipe.prefermentHours = 16
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        XCTAssertEqual(steps.first?.kind, .mixPreferment)
        XCTAssertTrue(steps.contains { $0.kind == .prefermentRest })
        XCTAssertTrue(steps.contains { $0.kind == .autolyse })
        let bake = steps.last!.scheduledAt
        XCTAssertEqual(bake.timeIntervalSince(start) / 3600, 64, accuracy: 0.05)
    }
}
