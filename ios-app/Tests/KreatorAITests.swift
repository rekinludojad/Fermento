import XCTest
@testable import Fermento

final class KreatorAITests: XCTestCase {
    func testPolishBriefParserReadsKitchenSentence() {
        let brief = KreatorBriefParser.parse("12 kulek 275g, duże ranty, piec 450/350, 72h, Nuvola + Manitoba")
        XCTAssertEqual(brief.ballCount, 12)
        XCTAssertEqual(brief.ballWeightGrams ?? 0, 275, accuracy: 0.1)
        XCTAssertEqual(brief.crustGoal, .canotto)
        XCTAssertEqual(brief.ovenTopC ?? 0, 450, accuracy: 0.1)
        XCTAssertEqual(brief.ovenBottomC ?? 0, 350, accuracy: 0.1)
        XCTAssertEqual(brief.hours ?? 0, 72, accuracy: 0.1)
        XCTAssertEqual(brief.ovenKind, .electric)
        XCTAssertTrue(brief.flours.contains { $0.id == "caputo-nuvola" })
        XCTAssertTrue(brief.flours.contains { $0.id == "caputo-manitoba" })

        var recipe = KreatorMath.seededRecipe(oven: nil)
        recipe = KreatorBriefParser.apply(brief, to: recipe)
        XCTAssertEqual(recipe.ballCount, 12)
        XCTAssertEqual(recipe.ballWeightGrams, 275, accuracy: 0.1)
        XCTAssertEqual(recipe.crustGoal, .canotto)
        XCTAssertEqual(recipe.targetFermentationHours, 72, accuracy: 0.1)
        XCTAssertEqual(recipe.flourBlend.count, 2)
        XCTAssertEqual(recipe.flourBlend.reduce(0) { $0 + $1.percent }, 100, accuracy: 0.1)
    }


    func testPolishBriefParserAcceptsNaturalDurationUnits() {
        let hours = KreatorBriefParser.parse("12 kulek po 275 g, 72 godziny, duże ranty")
        XCTAssertEqual(hours.hours ?? 0, 72, accuracy: 0.01)

        let days = KreatorBriefParser.parse("12 kulek, 2,5 doby, piec 450/350")
        XCTAssertEqual(days.hours ?? 0, 60, accuracy: 0.01)
    }

    func testAISuggestionRespectsManualOverrides() {
        var recipe = KreatorMath.seededRecipe(oven: nil)
        recipe.hydrationPercent = 58
        recipe.prefermentStyle = .direct
        recipe.ballWeightGrams = 250
        var locks = FieldLocks()
        locks.lock(.hydration)
        locks.lock(.ballWeight)

        let input = AdaptationInput(
            style: recipe.style,
            flourBlend: recipe.flourBlend,
            hours: 48,
            roomC: 22,
            fridgeC: 4,
            flourC: 20,
            leavening: recipe.leaveningKind,
            method: recipe.prefermentStyle,
            mixer: .spiral,
            coldWaterC: 8,
            ovenKind: .electric,
            ovenTopC: 450,
            ovenBottomC: 350,
            crustGoal: .canotto
        )
        let recommendation = DoughAdaptation.recommend(input)
        let review = KreatorChefFallback.review(
            KreatorReviewState(
                recipe: recipe,
                roomC: 22,
                fridgeC: 4,
                flourC: 20,
                effectiveW: recommendation.effectiveW,
                locks: locks
            ),
            recommendation: recommendation
        )
        XCTAssertTrue(review.insight.contains("autoliz") || review.insight.contains("Biga") || review.insight.contains("rant"))
        XCTAssertTrue(review.insight.contains("Ręcznie"))

        let applied = KreatorChefFallback.apply(review, to: recipe, locks: locks)
        XCTAssertEqual(applied.hydrationPercent, 58, accuracy: 0.01)
        XCTAssertEqual(applied.ballWeightGrams, 250, accuracy: 0.1)
        XCTAssertEqual(applied.prefermentStyle, .biga)
        XCTAssertEqual(applied.oilPercent, recommendation.oil, accuracy: 0.01)
        XCTAssertEqual(applied.sugarPercent, 0, accuracy: 0.01)
    }

    func testBriefParserRecognizesMolinoGrassiPowderAndDefaultDose() {
        let brief = KreatorBriefParser.parse("12 kulek po 275 g, 48h, Molino Grassi Lievito Madre")
        XCTAssertEqual(brief.leavening, .molinoGrassi)

        let original = DoughRecipe(
            name: "Parser",
            style: .neapolitan,
            leaveningKind: .freshYeast,
            leaveningPercent: 0.12,
            prefermentStyle: .biga
        )
        let applied = KreatorBriefParser.apply(brief, to: original)
        XCTAssertEqual(applied.leaveningKind, .molinoGrassi)
        XCTAssertEqual(applied.leaveningPercent, 4, accuracy: 0.001)
        XCTAssertEqual(applied.prefermentStyle, .direct)
    }

    func testKreatorDoesNotSuggestBigaForMolinoGrassiPowder() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.crustGoal = .canotto
        recipe.leaveningKind = .molinoGrassi
        recipe.leaveningPercent = 4
        recipe.prefermentStyle = .direct
        recipe.targetFermentationHours = 72

        let recommendation = DoughAdaptation.recommend(
            AdaptationInput(
                style: recipe.style,
                flourBlend: recipe.flourBlend,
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
                crustGoal: .canotto
            )
        )
        let review = KreatorChefFallback.review(
            KreatorReviewState(recipe: recipe, roomC: 22, fridgeC: 4, flourC: 20, effectiveW: recommendation.effectiveW, locks: FieldLocks()),
            recommendation: recommendation
        )
        XCTAssertEqual(review.suggestedMethod, .direct)
        XCTAssertFalse(review.insight.contains("Biga albo poolish"))
        let applied = KreatorChefFallback.apply(review, to: recipe, locks: FieldLocks())
        XCTAssertEqual(applied.prefermentStyle, .direct)
    }

    @MainActor
    func testKreatorAIUsesFallbackOnSimulator() async {
        let ai = KreatorChefAI()
        ai.refreshAvailability()
        let recipe = KreatorMath.seededRecipe(oven: nil)
        let recommendation = DoughAdaptation.recommend(
            AdaptationInput(
                style: recipe.style,
                flourBlend: recipe.flourBlend,
                hours: recipe.targetFermentationHours,
                roomC: 22,
                fridgeC: 4,
                flourC: 20,
                leavening: recipe.leaveningKind,
                method: recipe.prefermentStyle,
                mixer: .spiral,
                coldWaterC: 8,
                ovenKind: recipe.ovenKind,
                ovenTopC: recipe.ovenTopC,
                ovenBottomC: recipe.ovenBottomC,
                crustGoal: recipe.crustGoal
            )
        )
        let review = await ai.review(
            state: KreatorReviewState(
                recipe: recipe,
                roomC: 22,
                fridgeC: 4,
                flourC: 20,
                effectiveW: recommendation.effectiveW,
                locks: FieldLocks()
            ),
            recommendation: recommendation
        )
        XCTAssertEqual(review.engine, .fallback)
        XCTAssertFalse(review.insight.isEmpty)
    }
}
