import XCTest
@testable import Fermento

final class FlourAtlasTests: XCTestCase {
    func testBundledDatabaseHas118FloursAndCorrectCaputoSpecs() {
        XCTAssertEqual(FlourAtlas.bundled.count, 118)
        let nuvola = FlourAtlas.flour(id: "caputo-nuvola")
        XCTAssertEqual(nuvola?.strengthW, 280)
        XCTAssertEqual(nuvola?.wRange, "270–290")
        XCTAssertEqual(nuvola?.proteinPercent, 12.5)
        let superNuvola = FlourAtlas.flour(id: "caputo-nuvola-super")
        XCTAssertEqual(superNuvola?.wRange, "320–340")
        XCTAssertEqual(FlourAtlas.flour(id: "caputo-saccorosso")?.wRange, "300–320")
        XCTAssertEqual(FlourAtlas.flour(id: "caputo-pizzeria")?.wRange, "260–280")
        XCTAssertTrue(FlourAtlas.bundled.contains { $0.proteinPercent == nil })
        XCTAssertTrue(FlourAtlas.bundled.contains { $0.wIsEstimated })
    }

    func testWBlenderHitsTargetForTwoFlours() {
        let a = FlourAtlas.flour(id: "caputo-pizzeria")!
        let b = FlourAtlas.flour(id: "caputo-saccorosso")!
        let mix = WBlender.blend(flours: [a, b], targetW: 290, totalGrams: 1000)
        XCTAssertNotNil(mix)
        XCTAssertEqual(mix!.achievedW, 290, accuracy: 0.6)
        XCTAssertEqual(mix!.grams.reduce(0, +), 1000, accuracy: 0.5)
    }

    func testPullListSumsFlourAcrossRecipes() {
        let a = StylePresets.recipe(for: .neapolitan)
        let b = StylePresets.recipe(for: .roman)
        let items = PullListMath.consolidate(recipes: [a, b])
        XCTAssertFalse(items.isEmpty)
        XCTAssertTrue(items.contains { $0.name == "Sól" })
    }

    func testRescueShiftsOpenSteps() {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        let shifted = BatchRescue.apply(steps: steps, shiftHours: -1)
        XCTAssertEqual(shifted[0].scheduledAt.timeIntervalSince(steps[0].scheduledAt), -3600, accuracy: 0.5)
    }
}
