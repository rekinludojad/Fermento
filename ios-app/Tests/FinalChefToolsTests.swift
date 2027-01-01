import XCTest
@testable import Fermento

final class FinalChefToolsTests: XCTestCase {
    func testEmergencyDoughUsesHigherYeastAndNoColdFerment() {
        let short = EmergencyDoughMath.plan(hours: 4, ballCount: 10, includeMaltAndOil: true)
        let long = EmergencyDoughMath.plan(hours: 8, ballCount: 10, includeMaltAndOil: true)
        XCTAssertEqual(short.recipe.workflow, .roomTemperature)
        XCTAssertEqual(short.recipe.prefermentStyle, .direct)
        XCTAssertGreaterThanOrEqual(short.recipe.leaveningPercent, 0.5)
        XCTAssertLessThanOrEqual(short.recipe.leaveningPercent, 1.2)
        XCTAssertGreaterThan(short.recipe.leaveningPercent, long.recipe.leaveningPercent)
        XCTAssertGreaterThanOrEqual(long.recipe.leaveningPercent, 0.5)
        XCTAssertGreaterThanOrEqual(short.targetDoughC, 26)
        XCTAssertLessThanOrEqual(short.targetDoughC, 28)
        XCTAssertGreaterThan(short.recipe.oilPercent, 0)
        XCTAssertGreaterThan(short.recipe.sugarPercent, 0)
        XCTAssertEqual(short.recipe.targetFermentationHours, 4, accuracy: 0.01)
        let steps = GuidedSchedule.makeSteps(for: short.recipe, start: Date(timeIntervalSince1970: 1_800_000_000))
        XCTAssertFalse(steps.contains { $0.kind == .fridgeIn })
    }

    func testEmergencyInstantYeastStaysInChefRange() {
        let plan = EmergencyDoughMath.plan(hours: 6, leavening: .instantYeast, includeMaltAndOil: false)
        XCTAssertGreaterThanOrEqual(plan.recipe.leaveningPercent, 0.20)
        XCTAssertLessThanOrEqual(plan.recipe.leaveningPercent, 0.40)
        XCTAssertEqual(plan.recipe.oilPercent, 0, accuracy: 0.01)
    }

    func testBallWeightGrowsWithDiameterAndCanottoIsHeaviest() {
        let thin = TraySizingMath.plan(diameterCm: 32, crust: .thin, ballCount: 24)
        let classic = TraySizingMath.plan(diameterCm: 32, crust: .classic, ballCount: 24)
        let canotto = TraySizingMath.plan(diameterCm: 32, crust: .canotto, ballCount: 24)
        let larger = TraySizingMath.plan(diameterCm: 34, crust: .classic, ballCount: 24)
        XCTAssertLessThan(thin.ballWeightGrams, classic.ballWeightGrams)
        XCTAssertLessThan(classic.ballWeightGrams, canotto.ballWeightGrams)
        XCTAssertGreaterThan(larger.ballWeightGrams, classic.ballWeightGrams)
        XCTAssertGreaterThan(classic.ballsPerTray, 0)
        XCTAssertEqual(classic.ballsPerTray, classic.columns * classic.rows)
        XCTAssertEqual(classic.traysNeeded, Int(ceil(24.0 / Double(classic.ballsPerTray))))
        XCTAssertGreaterThanOrEqual(classic.ballWeightGrams, 240)
        XCTAssertLessThanOrEqual(classic.ballWeightGrams, 290)
    }

    func testLeftoverConverterRanksTiredDoughTowardFocacciaAndGrissini() {
        let tired = LeftoverConverterMath.convert(balls: 8, ballWeightGrams: 270, ageHours: 96)
        XCTAssertEqual(tired.count, 3)
        XCTAssertEqual(tired.first?.product, .focaccia)
        XCTAssertEqual(tired[1].product, .grissini)
        XCTAssertEqual(tired.last?.product, .panuozzo)
        XCTAssertEqual(tired.first?.doughGrams ?? 0, 8 * 270, accuracy: 0.1)
        XCTAssertGreaterThan(tired.first?.topC ?? 0, 200)
        let fresh = LeftoverConverterMath.convert(balls: 6, ballWeightGrams: 270, ageHours: 48)
        XCTAssertEqual(fresh.first?.product, .panuozzo)
        XCTAssertGreaterThan(fresh.first?.proofMinutes ?? 0, tired.first { $0.product == .panuozzo }?.proofMinutes ?? 0)
    }

    func testMixerSplitKeepsCapacityAndOvenHintsReactToLowHeat() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.ballCount = 80
        recipe.ballWeightGrams = 270
        let loads = MixerSplitMath.split(recipe: recipe, capacityKg: 32)
        XCTAssertEqual(loads.count, 1)
        XCTAssertLessThanOrEqual(loads[0].doughGrams, 32_000 + 1)
        XCTAssertLessThanOrEqual(loads[0].flourGrams, 20_000 + 1)
        let total = loads.reduce(0) { $0 + $1.doughGrams }
        XCTAssertEqual(total, DoughMath.scale(recipe).totalDoughGrams, accuracy: 1)
        let home = OvenProfile(name: "Domowy", topC: 250, bottomC: 240, bakeSeconds: 420)
        let hints = OvenHints.hints(profile: home, recipe: recipe)
        XCTAssertTrue(hints.contains { $0.contains("cukru") || $0.contains("słodu") || $0.contains("kolor") })
    }

    func testTrainingSheetAlwaysShowsWindowpaneTemperatureAndMixerStop() {
        let cards = KitchenTrainingMath.checkpoints(recipe: StylePresets.recipe(for: .neapolitan))
        XCTAssertTrue(cards.contains { $0.id == "windowpane" })
        XCTAssertTrue(cards.contains { $0.value == "23–25°C" })
        XCTAssertTrue(cards.contains { $0.id == "mixer" })
    }
}
