import XCTest
@testable import Fermento

final class StepGuideTests: XCTestCase {
    func testPoolishStepExplainsHowAndShowsExactGrams() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.prefermentStyle = .poolish
        recipe.prefermentFlourPercent = 30
        recipe.prefermentHours = 16
        recipe.ballCount = 12
        recipe.ballWeightGrams = 275

        let steps = GuidedSchedule.makeSteps(for: recipe, start: Date())
        let mix = steps.first { $0.kind == .mixPreferment }!
        let guide = StepGuideBuilder.guide(for: mix, recipe: recipe, roomC: 22, flourC: 20)

        XCTAssertFalse(guide.ingredients.isEmpty)
        XCTAssertTrue(guide.ingredients.contains { $0.name == "Woda" && $0.grams > 1 })
        XCTAssertTrue(guide.microSteps.contains { $0.localizedCaseInsensitiveContains("papkę") || $0.localizedCaseInsensitiveContains("naleśnik") })
        XCTAssertTrue(guide.microSteps.contains { $0.contains("drożdże") })
        XCTAssertNotNil(guide.waterC)
        XCTAssertTrue(guide.advisorPrompt.contains("Poolish") || guide.advisorPrompt.contains("poolish") || guide.advisorPrompt.contains(mix.title))

        let rest = steps.first { $0.kind == .prefermentRest }!
        let restGuide = StepGuideBuilder.guide(for: rest, recipe: recipe)
        XCTAssertTrue(restGuide.readySigns.contains { $0.contains("3×") || $0.contains("bąbel") })
        XCTAssertNotNil(restGuide.warning)
    }

    func testBigaStepKeepsDoughLumpy() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.prefermentStyle = .biga
        recipe.prefermentFlourPercent = 40
        recipe.prefermentHours = 18

        let mix = GuidedSchedule.makeSteps(for: recipe, start: Date()).first { $0.kind == .mixPreferment }!
        let guide = StepGuideBuilder.guide(for: mix, recipe: recipe)
        XCTAssertTrue(guide.microSteps.contains { $0.contains("grudek") })
        XCTAssertTrue(guide.microSteps.contains { $0.contains("NIE wyrabiaj") })
        XCTAssertTrue(guide.ingredients.contains { $0.grams > 0 })
    }

    func testAutolyseAndLevainStepsAreConcrete() {
        var recipe = StylePresets.recipe(for: .teglia)
        recipe.leaveningKind = .levain100
        recipe.prefermentStyle = .direct

        let steps = GuidedSchedule.makeSteps(for: recipe, start: Date())
        let autolyse = StepGuideBuilder.guide(for: steps.first { $0.kind == .autolyse }!, recipe: recipe)
        XCTAssertTrue(autolyse.microSteps.contains { $0.contains("30–60") })
        XCTAssertTrue(autolyse.ingredients.contains { $0.name == "Woda" })

        let leaven = StepGuideBuilder.guide(for: steps.first { $0.kind == .addLeaven }!, recipe: recipe)
        XCTAssertTrue(leaven.ingredients.contains { $0.grams > 1 })
        XCTAssertFalse(leaven.microSteps.isEmpty)
    }

    @MainActor
    func testAskAdvisorOpensDedicatedTab() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fermento-step-\(UUID().uuidString).json")
        let store = AppStore(persistence: Persistence(fileURL: url), notifications: SilentNotifications(), seedIfEmpty: false)
        store.openAdvisor(batchID: nil, prompt: "Jak zrobić poolish?")
        XCTAssertEqual(store.selectedTab, .advisor)
        XCTAssertEqual(store.advisorPrompt, "Jak zrobić poolish?")
    }
}
