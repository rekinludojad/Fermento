import XCTest
@testable import Fermento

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

    func testElectricHighHeatCanottoZerosSugarAndBoostsHydrationWithinFlourCap() {
        var hot = input(style: .neapolitan, hours: 48)
        hot.crustGoal = .canotto
        hot.ovenKind = .electric
        hot.ovenTopC = 450
        hot.ovenBottomC = 350
        hot.flourBlend = [FlourBlendItem(flourID: "caputo-saccorosso", name: "Saccorosso", percent: 100)]

        var home = hot
        home.ovenKind = .home
        home.ovenTopC = 250
        home.ovenBottomC = 240

        var stg = hot
        stg.crustGoal = .stg

        let hotRec = DoughAdaptation.recommend(hot)
        let homeRec = DoughAdaptation.recommend(home)
        let stgRec = DoughAdaptation.recommend(stg)
        let flour = FlourAtlas.flour(id: "caputo-saccorosso")
        let wCap = DoughAdaptation.wHydrationCap(effectiveW: hotRec.effectiveW, flourMax: flour?.hydrationMax ?? 70)

        XCTAssertEqual(hotRec.sugar, 0, accuracy: 0.01)
        XCTAssertEqual(hotRec.oil, 0, accuracy: 0.01)
        XCTAssertGreaterThan(hotRec.hydration, stgRec.hydration)
        XCTAssertLessThanOrEqual(hotRec.hydration, wCap + 0.01)
        XCTAssertLessThanOrEqual(hotRec.hydration, flour?.hydrationMax ?? 70)
        XCTAssertEqual(hotRec.method, .biga)
        XCTAssertEqual(hotRec.ballWeightGrams, 275, accuracy: 0.1)

        XCTAssertGreaterThan(homeRec.sugar, 0)
        XCTAssertGreaterThan(homeRec.oil, 0)
        XCTAssertLessThan(homeRec.hydration, hotRec.hydration)
        XCTAssertTrue(hotRec.summary.contains("450"))
        XCTAssertTrue(hotRec.summary.contains("350"))
    }

    func testWeakFlourCapsCanottoHydration() {
        var canotto = input(style: .neapolitan, hours: 48)
        canotto.crustGoal = .canotto
        canotto.flourBlend = [FlourBlendItem(flourID: "caputo-pizzeria", name: "Pizzeria", percent: 100)]
        let rec = DoughAdaptation.recommend(canotto)
        let flour = FlourAtlas.flour(id: "caputo-pizzeria")
        XCTAssertLessThanOrEqual(rec.hydration, flour?.hydrationMax ?? 65)
        XCTAssertLessThanOrEqual(rec.hydration, DoughAdaptation.wHydrationCap(effectiveW: rec.effectiveW, flourMax: flour?.hydrationMax ?? 65) + 0.01)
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
            coldWaterC: 8,
            ovenKind: .electric,
            ovenTopC: 450,
            ovenBottomC: 350,
            crustGoal: CrustGoal.from(style: style)
        )
    }
}
