import XCTest
@testable import Fermento

final class DoughMathTests: XCTestCase {
    func testScalingHitsTargetDoughWeight() {
        let recipe = DoughRecipe(
            name: "Test",
            style: .neapolitan,
            ballCount: 6,
            ballWeightGrams: 270,
            hydrationPercent: 62,
            saltPercent: 2.8,
            oilPercent: 0,
            sugarPercent: 0,
            leaveningKind: .freshYeast,
            leaveningPercent: 0.12
        )
        let scaled = DoughMath.scale(recipe)
        let sum = scaled.flourToAddGrams + scaled.waterToAddGrams + scaled.saltGrams + scaled.oilGrams + scaled.sugarGrams + scaled.yeastGrams
        XCTAssertEqual(sum, recipe.totalDoughGrams, accuracy: 0.05)
        XCTAssertEqual(scaled.totalFlourGrams * 0.62, scaled.totalWaterGrams, accuracy: 0.05)
        XCTAssertEqual(scaled.totalFlourGrams * 0.028, scaled.saltGrams, accuracy: 0.05)
    }

    func testLevain100AccountsForFlourAndWater() {
        let recipe = DoughRecipe(
            name: "Zakwas",
            style: .teglia,
            ballCount: 2,
            ballWeightGrams: 800,
            hydrationPercent: 80,
            saltPercent: 2.6,
            oilPercent: 3,
            sugarPercent: 0,
            leaveningKind: .levain100,
            leaveningPercent: 18
        )
        let scaled = DoughMath.scale(recipe)
        guard let preferment = scaled.preferment else {
            return XCTFail("Zakwas powinien dać preferment")
        }
        XCTAssertEqual(preferment.flourGrams, preferment.waterGrams, accuracy: 0.01)
        XCTAssertEqual(preferment.totalGrams, scaled.totalFlourGrams * 0.18, accuracy: 0.05)
        XCTAssertEqual(scaled.flourToAddGrams + preferment.flourGrams, scaled.totalFlourGrams, accuracy: 0.05)
        XCTAssertEqual(scaled.waterToAddGrams + preferment.waterGrams, scaled.totalWaterGrams, accuracy: 0.05)
        let sum = scaled.flourToAddGrams + scaled.waterToAddGrams + scaled.saltGrams + scaled.oilGrams + preferment.totalGrams
        XCTAssertEqual(sum, recipe.totalDoughGrams, accuracy: 0.08)
    }

    func testLievitoMadreUsesFiftyPercentHydration() {
        let recipe = DoughRecipe(
            name: "LM",
            style: .neapolitan,
            ballCount: 4,
            ballWeightGrams: 260,
            hydrationPercent: 64,
            saltPercent: 2.7,
            leaveningKind: .lievitoMadre,
            leaveningPercent: 12
        )
        let scaled = DoughMath.scale(recipe)
        guard let preferment = scaled.preferment else {
            return XCTFail("LM powinna dać preferment")
        }
        XCTAssertEqual(preferment.waterGrams / preferment.flourGrams, 0.5, accuracy: 0.001)
        XCTAssertEqual(scaled.flourToAddGrams + preferment.flourGrams, scaled.totalFlourGrams, accuracy: 0.05)
        XCTAssertEqual(scaled.waterToAddGrams + preferment.waterGrams, scaled.totalWaterGrams, accuracy: 0.05)
    }


    func testBuiltPrefermentIncludesItsYeastInTargetDoughMass() {
        var recipe = DoughRecipe(
            name: "Biga",
            style: .neapolitan,
            ballCount: 12,
            ballWeightGrams: 275,
            hydrationPercent: 63,
            saltPercent: 3,
            oilPercent: 1.5,
            sugarPercent: 0,
            leaveningKind: .freshYeast,
            leaveningPercent: 0.12,
            prefermentStyle: .biga
        )
        recipe.prefermentFlourPercent = 40
        let scaled = DoughMath.scale(recipe)
        let mass = scaled.flourToAddGrams
            + scaled.waterToAddGrams
            + (scaled.preferment?.totalGrams ?? 0)
            + scaled.saltGrams
            + scaled.oilGrams
            + scaled.sugarGrams
        XCTAssertEqual(mass, recipe.totalDoughGrams, accuracy: 0.05)
    }

    func testTargetDoughMassCalculatesPerBallWeight() {
        let recipe = DoughRecipe(
            name: "Partia",
            style: .neapolitan,
            ballCount: 85,
            ballWeightGrams: 307,
            hydrationPercent: 63,
            saltPercent: 3,
            oilPercent: 1.5,
            leaveningKind: .freshYeast,
            leaveningPercent: 0.12
        )
        let targetDough = 26_095.0
        let weight = DoughMath.ballWeightGrams(forDoughMass: targetDough, recipe: recipe)
        var adjusted = recipe
        adjusted.ballWeightGrams = weight
        XCTAssertEqual(DoughMath.scale(adjusted).totalDoughGrams, targetDough, accuracy: 0.01)
    }

    func testTargetFlourMassPreservesRecipePercentages() {
        let recipe = DoughRecipe(
            name: "Partia od maki",
            style: .neapolitan,
            ballCount: 85,
            ballWeightGrams: 307,
            hydrationPercent: 63,
            saltPercent: 3,
            oilPercent: 1.5,
            leaveningKind: .freshYeast,
            leaveningPercent: 0.12
        )
        let targetFlour = 15_000.0
        let weight = DoughMath.ballWeightGrams(forFlourMass: targetFlour, recipe: recipe)
        var adjusted = recipe
        adjusted.ballWeightGrams = weight
        let scaled = DoughMath.scale(adjusted)
        XCTAssertEqual(scaled.totalFlourGrams, targetFlour, accuracy: 0.05)
        XCTAssertEqual(scaled.totalDoughGrams, targetFlour * recipe.totalDoughGrams / DoughMath.scale(recipe).totalFlourGrams, accuracy: 0.05)
    }

    func testFreshToInstantYeastConversion() {
        XCTAssertEqual(DoughMath.convertYeast(grams: 3, from: .freshYeast, to: .instantYeast), 1, accuracy: 0.0001)
        XCTAssertEqual(DoughMath.convertYeast(grams: 1, from: .instantYeast, to: .freshYeast), 3, accuracy: 0.0001)
    }
}
