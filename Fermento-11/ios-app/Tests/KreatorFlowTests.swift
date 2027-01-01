import XCTest
@testable import Fermento

@MainActor
final class KreatorFlowTests: XCTestCase {
    func testGeneratedNameUsesCrustHoursAndOven() {
        var recipe = KreatorMath.seededRecipe(oven: OvenProfile(name: "Elektryczny", kind: .electric, topC: 450, bottomC: 350, bakeSeconds: 75))
        recipe.targetFermentationHours = 72
        XCTAssertEqual(recipe.crustGoal, .canotto)
        XCTAssertEqual(KreatorMath.generatedName(for: recipe), "Canotto / Contemporanea · 72 h · 450/350°C")
    }

    func testGeneratedRecipeBuildsClockScheduleAndStartsBatch() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fermento-kreator-\(UUID().uuidString).json")
        let store = AppStore(persistence: Persistence(fileURL: url), notifications: SilentNotifications(), seedIfEmpty: false)
        var recipe = KreatorMath.seededRecipe(oven: nil)
        recipe.flourBlend = [
            FlourBlendItem(flourID: "caputo-saccorosso", name: "Saccorosso", percent: 50),
            FlourBlendItem(flourID: "caputo-pizzeria", name: "Pizzeria", percent: 50)
        ]
        let input = AdaptationInput(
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
            ovenKind: .electric,
            ovenTopC: 450,
            ovenBottomC: 350,
            crustGoal: .canotto
        )
        let recommendation = DoughAdaptation.recommend(input)
        recipe = DoughAdaptation.apply(recommendation: recommendation, to: recipe, locks: FieldLocks())
        recipe.name = KreatorMath.generatedName(for: recipe)

        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        XCTAssertFalse(steps.isEmpty)
        XCTAssertEqual(steps.first?.scheduledAt, start)
        XCTAssertEqual(recommendation.sugar, 0, accuracy: 0.01)
        XCTAssertEqual(recommendation.method, .biga)

        store.saveRecipe(recipe)
        XCTAssertEqual(store.recipes.count, 1)
        XCTAssertEqual(store.recipes.first?.name, recipe.name)

        let batch = store.startBatch(from: recipe, start: start, name: recipe.name, applyLastAdjustment: false)
        XCTAssertEqual(store.activeBatches.count, 1)
        XCTAssertEqual(batch.steps.count, steps.count)
        XCTAssertEqual(batch.recipe.prefermentStyle, .biga)
        XCTAssertEqual(batch.steps.last?.kind, .bake)
    }
}
