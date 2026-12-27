import XCTest
@testable import PizzApp

final class DoughAdaptationTests: XCTestCase {
    func testStylesAdaptHydrationSaltAndOil() {
        let neo = DoughAdaptation.recommend(input(style: .neapolitan, hours: 48))
        let teglia = DoughAdaptation.recommend(input(style: .teglia, hours: 48))
        XCTAssertLessThan(neo.hydration, teglia.hydration)
        XCTAssertEqual(neo.oil, 0, accuracy: 0.01)
        XCTAssertGreaterThan(teglia.oil, 0)
        XCTAssertEqual(neo.workflow, .ballThenCold)
        XCTAssertEqual(teglia.workflow, .bulkThenCold)
    }

    func testFiveDayDoseIsLowerThanFortyEightHours() {
        let short = DoughAdaptation.recommend(input(style: .neapolitan, hours: 48))
        let long = DoughAdaptation.recommend(input(style: .neapolitan, hours: 120))
        XCTAssertGreaterThan(short.leaveningPercent, long.leaveningPercent)
        XCTAssertLessThan(long.leaveningPercent, 0.08)
        XCTAssertGreaterThan(long.fridgeHours, short.fridgeHours)
        XCTAssertEqual(long.ddtTarget, 23, accuracy: 0.01)
    }

    func testStrongerFlourRaisesSafeHydration() {
        var weak = input(style: .neapolitan, hours: 48)
        weak.flourBlend = [FlourBlendItem(flourID: "caputo-pizzeria", name: "Pizzeria", percent: 100)]
        var strong = weak
        strong.flourBlend = [FlourBlendItem(flourID: "caputo-nuvola", name: "Nuvola", percent: 100)]
        let weakRec = DoughAdaptation.recommend(weak)
        let strongRec = DoughAdaptation.recommend(strong)
        XCTAssertGreaterThan(strongRec.effectiveW, weakRec.effectiveW)
        XCTAssertGreaterThanOrEqual(strongRec.hydration, weakRec.hydration)
        XCTAssertGreaterThan(strongRec.hydrationMax, weakRec.hydrationMin)
    }

    func testManualOverrideSurvivesOtherInputChanges() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        var locks = FieldLocks()
        let first = DoughAdaptation.recommend(input(style: .neapolitan, hours: 48))
        recipe = DoughAdaptation.apply(recommendation: first, to: recipe, locks: locks)
        recipe.hydrationPercent = 68
        locks.lock(.hydration)

        recipe.targetFermentationHours = 120
        recipe.style = .roman
        let next = DoughAdaptation.recommend(input(style: .roman, hours: 120))
        recipe = DoughAdaptation.apply(recommendation: next, to: recipe, locks: locks)

        XCTAssertEqual(recipe.hydrationPercent, 68, accuracy: 0.01)
        XCTAssertEqual(recipe.saltPercent, next.salt, accuracy: 0.01)
        XCTAssertNotEqual(recipe.leaveningPercent, first.leaveningPercent)

        locks.unlock(.hydration)
        recipe = DoughAdaptation.apply(recommendation: next, to: recipe, locks: locks)
        XCTAssertEqual(recipe.hydrationPercent, next.hydration, accuracy: 0.01)
    }

    private func input(style: PizzaStyle, hours: Double) -> AdaptationInput {
        let recipe = StylePresets.recipe(for: style)
        return AdaptationInput(
            style: style,
            flourBlend: recipe.flourBlend,
            hours: hours,
            roomC: 22,
            fridgeC: 4,
            flourC: 20,
            leavening: recipe.leaveningKind,
            method: .direct,
            mixer: .spiral,
            coldWaterC: 8
        )
    }
}
