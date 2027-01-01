import XCTest
@testable import Fermento

final class LievitoMadreTests: XCTestCase {
    func testPastaMadreKeepsTrueHydrationAndBowlWeights() {
        let recipe = DoughRecipe(
            name: "LM",
            style: .neapolitan,
            ballCount: 12,
            ballWeightGrams: 275,
            hydrationPercent: 64,
            saltPercent: 2.7,
            leaveningKind: .lievitoMadre,
            leaveningPercent: 12,
            lievitoMadreStyle: .pastaMadre,
            lievitoMadreHydrationPercent: 50
        )
        let scaled = DoughMath.scale(recipe)
        guard let starter = scaled.preferment else {
            return XCTFail("Lievito Madre powinna dać zaczyn")
        }
        XCTAssertEqual(starter.waterGrams / starter.flourGrams, 0.5, accuracy: 0.001)
        XCTAssertEqual(scaled.flourToAddGrams + starter.flourGrams, scaled.totalFlourGrams, accuracy: 0.05)
        XCTAssertEqual(scaled.waterToAddGrams + starter.waterGrams, scaled.totalWaterGrams, accuracy: 0.05)
        XCTAssertEqual(scaled.totalWaterGrams / scaled.totalFlourGrams, 0.64, accuracy: 0.001)
        XCTAssertEqual(scaled.totalDoughGrams, 12 * 275, accuracy: 0.05)
    }

    func testLiCoLiUsesHundredPercentHydration() {
        let recipe = DoughRecipe(
            name: "LiCoLi",
            style: .neapolitan,
            ballCount: 6,
            ballWeightGrams: 270,
            hydrationPercent: 65,
            saltPercent: 2.8,
            leaveningKind: .lievitoMadre,
            leaveningPercent: 15,
            lievitoMadreStyle: .licoli
        )
        let scaled = DoughMath.scale(recipe)
        guard let starter = scaled.preferment else {
            return XCTFail("LiCoLi powinna dać zaczyn")
        }
        XCTAssertEqual(starter.waterGrams / starter.flourGrams, 1, accuracy: 0.001)
        XCTAssertEqual(scaled.waterToAddGrams + starter.waterGrams, scaled.totalWaterGrams, accuracy: 0.05)
    }

    func testHybridAddsTraceYeastWithoutBreakingStarterMath() {
        var recipe = DoughRecipe(
            name: "Hybryda",
            style: .neapolitan,
            ballCount: 8,
            ballWeightGrams: 270,
            hydrationPercent: 63,
            saltPercent: 2.8,
            leaveningKind: .lievitoMadre,
            leaveningPercent: 12,
            usesHybridYeast: true,
            hybridYeastPercent: 0.03
        )
        recipe.usesHybridYeast = true
        let scaled = DoughMath.scale(recipe)
        XCTAssertNotNil(scaled.preferment)
        XCTAssertGreaterThan(scaled.yeastGrams, 0)
        XCTAssertEqual(scaled.flourToAddGrams + (scaled.preferment?.flourGrams ?? 0), scaled.totalFlourGrams, accuracy: 0.05)
    }

    func testRinfrescoProducesBatchWeightPlusReserve() {
        let plan = RinfrescoMath.plan(neededStarterGrams: 180, reserveGrams: 100, style: .pastaMadre, hydrationPercent: 45)
        XCTAssertEqual(plan.totalRefreshGrams, 280, accuracy: 0.01)
        XCTAssertEqual(plan.motherGrams + plan.flourGrams + plan.waterGrams, 280, accuracy: 0.05)
        XCTAssertEqual(plan.waterGrams / plan.flourGrams, 0.45, accuracy: 0.001)

        let licoli = RinfrescoMath.plan(neededStarterGrams: 180, reserveGrams: 100, style: .licoli)
        XCTAssertEqual(licoli.motherGrams, licoli.flourGrams, accuracy: 0.01)
        XCTAssertEqual(licoli.waterGrams, licoli.flourGrams, accuracy: 0.01)
    }

    func testLievitoScheduleStartsWithRinfresco() {
        let recipe = DoughRecipe(
            name: "LM schedule",
            style: .neapolitan,
            leaveningKind: .lievitoMadre,
            targetFermentationHours: 48
        )
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        XCTAssertEqual(steps.first?.kind, .mixPreferment)
        XCTAssertEqual(steps.first?.title, "Odśwież Lievito Madre (rinfresco)")
        let refreshMaturity = steps.first { $0.kind == .prefermentRest }!
        XCTAssertEqual(refreshMaturity.scheduledAt.timeIntervalSince(start) / 3600, 4, accuracy: 0.05)
        let autolyse = steps.first { $0.kind == .autolyse }!
        XCTAssertEqual(autolyse.scheduledAt.timeIntervalSince(start) / 3600, 4, accuracy: 0.05)

        let guide = StepGuideBuilder.guide(for: steps[0], recipe: recipe)
        XCTAssertTrue(guide.microSteps.contains { $0.contains("kąpiel") || $0.contains("1 : 1") })
        XCTAssertTrue(guide.ingredients.contains { $0.id == "lm-reserve" })
    }

    func testMolinoGrassiIsDryPowderAtFourPercentAndDoesNotUseRinfresco() {
        let recipe = DoughRecipe(
            name: "Molino Grassi",
            style: .neapolitan,
            ballCount: 12,
            ballWeightGrams: 275,
            hydrationPercent: 63,
            saltPercent: 3,
            oilPercent: 1.5,
            leaveningKind: .molinoGrassi
        )
        let scaled = DoughMath.scale(recipe)

        XCTAssertTrue(recipe.usesMolinoGrassi)
        XCTAssertFalse(recipe.usesLievitoMadre)
        XCTAssertNil(recipe.effectiveLeavenHydration)
        XCTAssertNil(scaled.preferment)
        XCTAssertNil(RinfrescoMath.plan(for: recipe))
        XCTAssertEqual(recipe.leaveningPercent, 4, accuracy: 0.001)
        XCTAssertEqual(scaled.yeastGrams, scaled.totalFlourGrams * 0.04, accuracy: 0.05)
        XCTAssertEqual(scaled.waterToAddGrams, scaled.totalWaterGrams, accuracy: 0.05)

        let weighed = scaled.flourToAddGrams
            + scaled.waterToAddGrams
            + scaled.saltGrams
            + scaled.oilGrams
            + scaled.sugarGrams
            + scaled.yeastGrams
        XCTAssertEqual(weighed, recipe.totalDoughGrams, accuracy: 0.05)

        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        XCTAssertFalse(steps.contains { $0.kind == .mixPreferment || $0.kind == .prefermentRest })
        XCTAssertEqual(steps.first { $0.kind == .addLeaven }?.title, "Dodaj Molino Grassi Lievito Madre")

        XCTAssertEqual(
            DoughAdaptation.yeastDose(kind: .molinoGrassi, hours: 120, roomC: 22, fridgeC: 4, hydration: 63, salt: 3, style: .neapolitan, workflow: .ballThenCold),
            0.7,
            accuracy: 0.001
        )
        XCTAssertEqual(FermentationModel.suggestedLeaveningPercent(kind: .molinoGrassi, hours: 120), 0.7, accuracy: 0.001)

        var longFerment = recipe
        longFerment.crustGoal = .canotto
        longFerment.prefermentStyle = .direct
        let input = AdaptationInput(
            style: longFerment.style,
            flourBlend: longFerment.flourBlend,
            hours: 72,
            roomC: 22,
            fridgeC: 4,
            flourC: 20,
            leavening: .molinoGrassi,
            method: .direct,
            mixer: .spiral,
            coldWaterC: 8,
            ovenKind: .electric,
            ovenTopC: 450,
            ovenBottomC: 350,
            crustGoal: .canotto,
            doughGrams: longFerment.totalDoughGrams
        )
        let recommendation = DoughAdaptation.recommend(input)
        XCTAssertEqual(recommendation.method, .direct)
        let applied = DoughAdaptation.apply(recommendation: recommendation, to: longFerment, locks: FieldLocks())
        XCTAssertEqual(applied.prefermentStyle, .direct)
    }
}
