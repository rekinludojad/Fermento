import XCTest
@testable import Fermento

final class BakerQualityTests: XCTestCase {
    func testMassBalanceHoldsForEveryLeaveningModeAtSmallAndCommercialScale() {
        let modes: [(String, (inout DoughRecipe) -> Void)] = [
            ("direct", { recipe in
                recipe.leaveningKind = .freshYeast
                recipe.prefermentStyle = .direct
                recipe.leaveningPercent = 0.12
            }),
            ("poolish", { recipe in
                recipe.leaveningKind = .freshYeast
                recipe.prefermentStyle = .poolish
                recipe.prefermentFlourPercent = 30
                recipe.leaveningPercent = 0.08
            }),
            ("biga", { recipe in
                recipe.leaveningKind = .freshYeast
                recipe.prefermentStyle = .biga
                recipe.prefermentFlourPercent = 40
                recipe.bigaHydrationPercent = 45
                recipe.leaveningPercent = 0.10
            }),
            ("pastaMadre", { recipe in
                recipe.leaveningKind = .lievitoMadre
                recipe.prefermentStyle = .direct
                recipe.lievitoMadreStyle = .pastaMadre
                recipe.lievitoMadreHydrationPercent = 50
                recipe.leaveningPercent = 12
            }),
            ("licoli", { recipe in
                recipe.leaveningKind = .lievitoMadre
                recipe.prefermentStyle = .direct
                recipe.lievitoMadreStyle = .licoli
                recipe.leaveningPercent = 15
            }),
            ("hybrid", { recipe in
                recipe.leaveningKind = .lievitoMadre
                recipe.prefermentStyle = .direct
                recipe.lievitoMadreStyle = .pastaMadre
                recipe.usesHybridYeast = true
                recipe.hybridYeastPercent = 0.03
                recipe.leaveningPercent = 12
            })
        ]

        for balls in [4, 85] {
            for (name, configure) in modes {
                var recipe = StylePresets.recipe(for: .neapolitan)
                recipe.ballCount = balls
                recipe.ballWeightGrams = 270
                recipe.hydrationPercent = 64
                recipe.saltPercent = 2.8
                recipe.oilPercent = 1.5
                recipe.sugarPercent = 0.4
                configure(&recipe)
                let balance = DoughMath.massBalance(recipe)
                XCTAssertEqual(balance.targetDoughGrams, Double(balls) * 270, accuracy: 0.01, name)
                XCTAssertEqual(balance.weighedTotalGrams, balance.targetDoughGrams, accuracy: 0.1, "\(name) \(balls) kul")
                XCTAssertEqual(balance.effectiveHydrationPercent, recipe.hydrationPercent, accuracy: 0.05, name)
                let flour = balance.bowlFlourGrams + (DoughMath.scale(recipe).preferment?.flourGrams ?? 0)
                let water = balance.bowlWaterGrams + (DoughMath.scale(recipe).preferment?.waterGrams ?? 0)
                XCTAssertEqual((water / flour) * 100, recipe.hydrationPercent, accuracy: 0.05, name)
            }
        }
    }

    func testCommercialPastaMadreAndPoolishHitExactBatchWeight() {
        var madre = StylePresets.recipe(for: .neapolitan)
        madre.ballCount = 85
        madre.ballWeightGrams = 270
        madre.leaveningKind = .lievitoMadre
        madre.lievitoMadreStyle = .pastaMadre
        madre.leaveningPercent = 12
        XCTAssertEqual(DoughMath.massBalance(madre).weighedTotalGrams, 22_950, accuracy: 0.1)

        var poolish = madre
        poolish.leaveningKind = .freshYeast
        poolish.prefermentStyle = .poolish
        poolish.prefermentFlourPercent = 30
        poolish.leaveningPercent = 0.08
        XCTAssertEqual(DoughMath.massBalance(poolish).weighedTotalGrams, 22_950, accuracy: 0.1)
    }

    func testDDTUsesThreeFactorsWithoutPrefermentAndFourWithPreferment() {
        let direct = DDTMath.calculate(
            DDTInput(targetDoughC: 24, roomC: 22, flourC: 20, mixer: .hand, waterGrams: 600, coldWaterC: 8)
        )
        XCTAssertEqual(direct.requiredWaterC, 24 * 3 - 22 - 20 - 2, accuracy: 0.01)
        XCTAssertEqual(direct.frictionC, 2, accuracy: 0.01)

        let spiral = DDTMath.calculate(
            DDTInput(targetDoughC: 24, roomC: 22, flourC: 20, mixer: .spiral, prefermentC: 18, waterGrams: 600, coldWaterC: 8)
        )
        XCTAssertEqual(spiral.frictionC, 8, accuracy: 0.01)
        let spiralTargetContribution = 24.0 * 4.0
        let spiralIngredientContribution = 22.0 + 20.0 + 18.0 + 8.0
        let expectedSpiralWaterC = spiralTargetContribution - spiralIngredientContribution
        XCTAssertEqual(spiral.requiredWaterC, expectedSpiralWaterC, accuracy: 0.01)
    }

    func testDDTWarnsWhenWaterMustBeBelowFourDegrees() {
        let result = DDTMath.calculate(
            DDTInput(targetDoughC: 22, roomC: 32, flourC: 30, mixer: .spiral, waterGrams: 800, coldWaterC: 10)
        )
        XCTAssertLessThan(result.requiredWaterC, 4)
        XCTAssertTrue(result.note.contains("4°C") || result.note.contains("lodem"))
    }

    func testRinfrescoSyncsFromKreatorRecipeInsteadOfHardcodedDefault() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.ballCount = 12
        recipe.ballWeightGrams = 275
        recipe.leaveningKind = .lievitoMadre
        recipe.lievitoMadreStyle = .licoli
        recipe.leaveningPercent = 15
        recipe.rinfrescoReserveGrams = 150
        let synced = RinfrescoMath.syncedInputs(from: recipe)
        let scaled = DoughMath.scale(recipe)
        XCTAssertNotNil(synced)
        XCTAssertEqual(synced?.needed ?? 0, scaled.preferment?.totalGrams ?? -1, accuracy: 0.05)
        XCTAssertNotEqual(synced?.needed ?? 0, 120, accuracy: 0.01)
        XCTAssertEqual(synced?.reserve ?? 0, 150, accuracy: 0.01)
        XCTAssertEqual(synced?.style, .licoli)
        XCTAssertEqual(synced?.hydration ?? 0, 100, accuracy: 0.01)
    }

    func testQ10AndThermalMassReduceDoseForLargeColdBatches() {
        XCTAssertEqual(FermentationModel.q10(for: .freshYeast), 2.0, accuracy: 0.001)
        XCTAssertEqual(FermentationModel.q10(for: .lievitoMadre), 2.1, accuracy: 0.001)
        XCTAssertEqual(FermentationModel.thermalMassDoseFactor(doughGrams: 1080), 1, accuracy: 0.001)
        XCTAssertLessThan(FermentationModel.thermalMassDoseFactor(doughGrams: 22_950), 1)

        var small = AdaptationInput(
            style: .neapolitan,
            flourBlend: [FlourBlendItem(flourID: "caputo-pizzeria", name: "Pizzeria", percent: 100)],
            hours: 48,
            roomC: 22,
            fridgeC: 4,
            flourC: 20,
            leavening: .freshYeast,
            method: .direct,
            mixer: .spiral,
            coldWaterC: 8
        )
        small.doughGrams = 1080
        var large = small
        large.doughGrams = 22_950
        XCTAssertGreaterThan(
            DoughAdaptation.recommend(small).leaveningPercent,
            DoughAdaptation.recommend(large).leaveningPercent
        )
    }

    func testWeightedBlendUsesSaccorossoAndBluePizzeria() {
        let blend = [
            FlourBlendItem(flourID: "caputo-saccorosso", name: "Saccorosso", percent: 50),
            FlourBlendItem(flourID: "caputo-pizzeria", name: "Pizzeria", percent: 50)
        ]
        let w = DoughAdaptation.effectiveW(blend: blend)
        let protein = DoughAdaptation.effectiveProtein(blend: blend)
        XCTAssertEqual(w, 290, accuracy: 0.1)
        XCTAssertEqual(protein ?? 0, 12.75, accuracy: 0.05)

        let rec = DoughAdaptation.recommend(
            AdaptationInput(
                style: .neapolitan,
                flourBlend: blend,
                hours: 48,
                roomC: 22,
                fridgeC: 4,
                flourC: 20,
                leavening: .freshYeast,
                method: .direct,
                mixer: .spiral,
                coldWaterC: 8,
                ovenKind: .electric,
                ovenTopC: 450,
                ovenBottomC: 350,
                crustGoal: .canotto
            )
        )
        XCTAssertEqual(rec.effectiveW, 290, accuracy: 0.1)
        XCTAssertGreaterThan(rec.hydration, 60)
    }
}
