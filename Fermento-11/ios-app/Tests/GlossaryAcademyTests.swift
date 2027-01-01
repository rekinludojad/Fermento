import XCTest
@testable import Fermento

final class GlossaryAcademyTests: XCTestCase {
    func testGlossaryContainsRequiredKitchenTerms() {
        for id in GlossaryCatalog.requiredIDs {
            let entry = GlossaryCatalog.entry(id)
            XCTAssertNotNil(entry, "Brak hasła \(id)")
            XCTAssertFalse(entry?.plain.isEmpty ?? true)
            XCTAssertFalse(entry?.effect.isEmpty ?? true)
            XCTAssertFalse(entry?.steps.isEmpty ?? true)
            XCTAssertTrue(entry?.advisorPrompt.contains(entry?.title ?? "") ?? false)
        }
    }

    func testAcademyHasNineStages() {
        XCTAssertEqual(DoughAcademy.stages.count, 9)
        XCTAssertEqual(DoughAcademy.stages.first?.title, "Mąka i zaczyn")
        XCTAssertEqual(DoughAcademy.stages.last?.id, 9)
    }

    func testTailoredInstructionsUseActiveFormula() {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.ballCount = 12
        recipe.ballWeightGrams = 275
        recipe.prefermentStyle = .poolish
        recipe.leaveningKind = .freshYeast
        let stages = DoughAcademy.tailored(for: recipe, mixer: .spiral)
        XCTAssertTrue(stages[0].body.contains("12 kul"))
        XCTAssertTrue(stages[0].steps.joined().contains("Poolish"))
        XCTAssertTrue(stages[1].body.contains("dzieży"))
    }
}
