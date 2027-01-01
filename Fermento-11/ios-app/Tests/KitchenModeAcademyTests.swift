import XCTest
@testable import Fermento

final class KitchenModeAcademyTests: XCTestCase {
    func testKitchenChecklistPersistsPerBatchStep() {
        let defaults = UserDefaults(suiteName: "fermento.tests.kitchen.\(UUID().uuidString)")!
        let batchID = UUID()
        let stepID = UUID()
        XCTAssertTrue(KitchenChecklistStore.checkedIDs(batchID: batchID, stepID: stepID, defaults: defaults).isEmpty)

        let afterFlour = KitchenChecklistStore.toggle("flour", batchID: batchID, stepID: stepID, defaults: defaults)
        XCTAssertEqual(afterFlour, ["flour"])
        XCTAssertEqual(KitchenChecklistStore.checkedIDs(batchID: batchID, stepID: stepID, defaults: defaults), ["flour"])

        let afterWater = KitchenChecklistStore.toggle("water", batchID: batchID, stepID: stepID, defaults: defaults)
        XCTAssertEqual(afterWater, ["flour", "water"])

        let afterUncheck = KitchenChecklistStore.toggle("flour", batchID: batchID, stepID: stepID, defaults: defaults)
        XCTAssertEqual(afterUncheck, ["water"])
    }

    func testAcademyProgressTracksNineStages() {
        let defaults = UserDefaults(suiteName: "fermento.tests.academy.\(UUID().uuidString)")!
        XCTAssertTrue(AcademyProgressStore.completed(defaults: defaults).isEmpty)
        _ = AcademyProgressStore.toggle(1, defaults: defaults)
        _ = AcademyProgressStore.toggle(9, defaults: defaults)
        XCTAssertEqual(AcademyProgressStore.completed(defaults: defaults), [1, 9])
        XCTAssertTrue(AcademyProgressStore.isComplete(1, defaults: defaults))
        _ = AcademyProgressStore.toggle(1, defaults: defaults)
        XCTAssertFalse(AcademyProgressStore.isComplete(1, defaults: defaults))
        XCTAssertEqual(DoughAcademy.stages.count, 9)
    }

    func testDDTDefaultsStayRealisticWithoutWinterPreset() {
        XCTAssertEqual(DDTMath.defaultRoomC, 22, accuracy: 0.01)
        XCTAssertEqual(DDTMath.defaultFlourC, 20, accuracy: 0.01)
        XCTAssertEqual(DDTMath.defaultPrefermentC, 24, accuracy: 0.01)
        XCTAssertEqual(KitchenPreset.builtIn.first?.ambientC ?? 0, 22, accuracy: 0.01)
        XCTAssertEqual(KitchenPreset.builtIn.first?.flourC ?? 0, 20, accuracy: 0.01)

        let direct = DDTMath.calculate(
            DDTInput(
                targetDoughC: 24,
                roomC: DDTMath.defaultRoomC,
                flourC: DDTMath.defaultFlourC,
                mixer: .spiral,
                waterGrams: 600
            )
        )
        // 24*3 - 22 - 20 - 8 = 22
        XCTAssertEqual(direct.requiredWaterC, 22, accuracy: 0.01)
        XCTAssertNil(DDTMath.waterHint(direct.requiredWaterC))
        XCTAssertNotNil(DDTMath.waterHint(32))
        XCTAssertNotNil(DDTMath.waterHint(8))
    }

    func testFallbackAnswersNewChefChipsWithoutEmptyText() {
        let prompts = [
            "Jak zrobić rinfresco Lievito Madre?",
            "85 kulek — jak podzielić na wsady?",
            "Ciasto klei się w dzieży — co robić?",
            "Większe ranty w piecu 450/350°C",
            "Kulki przefermentowały — jak uratować?"
        ]
        for prompt in prompts {
            let text = FallbackDoughAdvisor.answer(question: prompt, context: nil)
            XCTAssertFalse(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, prompt)
            XCTAssertFalse(text.contains("Nie mam jeszcze aktywnej partii"), prompt)
        }
    }
}
