import XCTest
@testable import Fermento

final class AdvisorTests: XCTestCase {
    func testContextSerializationIncludesLiveBatchFields() throws {
        let batch = sampleBatch()
        let now = Date(timeIntervalSince1970: 1_800_000_600)
        let context = AdvisorContextBuilder.context(for: batch, now: now)

        XCTAssertEqual(context.doughName, "Neapolitańska 48 h")
        XCTAssertEqual(context.styleName, "Neapolitańska")
        XCTAssertTrue(context.flourBlend.contains("Caputo Pizzeria"))
        XCTAssertEqual(context.flourW, 270, accuracy: 0.1)
        XCTAssertEqual(context.hydrationPercent, 62, accuracy: 0.1)
        XCTAssertEqual(context.saltPercent, 2.8, accuracy: 0.1)
        XCTAssertEqual(context.leaveningName, "Drożdże świeże")
        XCTAssertFalse(context.currentStepTitle.isEmpty)
        XCTAssertNotNil(context.nextScheduledAt)
        XCTAssertNotNil(context.fridgeAt)
        XCTAssertNotNil(context.ballingAt)
        XCTAssertNotNil(context.temperAt)
        XCTAssertEqual(context.logs.count, 1)
        XCTAssertEqual(context.logs.first?.doughTemperatureC, 23)

        XCTAssertEqual(context.totalDoughGrams, batch.recipe.totalDoughGrams, accuracy: 0.1)
        XCTAssertGreaterThan(context.totalFlourGrams, 0)
        let json = context.serializedPrompt()
        XCTAssertTrue(json.contains("Neapolitańska 48 h"))
        XCTAssertTrue(json.contains("totalDoughGrams"))
        XCTAssertTrue(json.contains("totalFlourGrams"))
        XCTAssertTrue(json.contains("hydrationPercent"))
        XCTAssertTrue(json.contains("flourW"))
        XCTAssertTrue(json.contains("doughTemperatureC"))
        XCTAssertTrue(json.contains("readyWindowStart"))

        let decoded = try JSONDecoder.iso8601.decode(AdvisorBatchContext.self, from: Data(json.utf8))
        XCTAssertEqual(decoded.batchID, context.batchID)
        XCTAssertEqual(decoded.currentStepTitle, context.currentStepTitle)
        XCTAssertEqual(decoded.logs.first?.ambientTemperatureC, 24)
    }

    func testFallbackAnswersKitchenQuestionsInPolish() {
        let context = AdvisorContextBuilder.context(for: sampleBatch(), now: Date(timeIntervalSince1970: 1_800_000_600))

        let fridge = FallbackDoughAdvisor.answer(question: "Kiedy dać do lodówki?", context: context)
        XCTAssertTrue(fridge.contains("lodówk") || fridge.contains("Lodówka") || fridge.contains("lodówki"))
        XCTAssertTrue(fridge.contains("Neapolitańska"))

        let sticky = FallbackDoughAdvisor.answer(question: "Klejące przy składaniu", context: context)
        XCTAssertTrue(sticky.lowercased().contains("klej") || sticky.contains("autoliz") || sticky.contains("Hydracja") || sticky.contains("hydracja") || sticky.contains("W "))

        let balling = FallbackDoughAdvisor.answer(question: "Czy już kulkować?", context: context)
        XCTAssertTrue(balling.contains("kulk") || balling.contains("Kulk"))

        let cold = FallbackDoughAdvisor.answer(question: "Za zimno w kuchni", context: context)
        XCTAssertTrue(cold.contains("zimn") || cold.contains("wolniej") || cold.contains("kuchni"))

        let fast = FallbackDoughAdvisor.answer(question: "Ciasto za szybko rośnie", context: context)
        XCTAssertTrue(fast.contains("szybko") || fast.contains("temperatur") || fast.contains("lodówk"))
    }

    func testMixerAdviceUsesMaximaMSM50Limits() {
        var batch = sampleBatch()
        batch.recipe.ballCount = 80
        let context = AdvisorContextBuilder.context(for: batch)
        let answer = FallbackDoughAdvisor.answer(question: "Czy podzielić wsad?", context: context)
        XCTAssertTrue(answer.contains("32 kg"))
        XCTAssertTrue(answer.contains("20 kg mąki"))
        XCTAssertTrue(answer.contains("15 kg ciasta"))
        XCTAssertTrue(answer.contains("Cała partia mieści się w jednym wsadzie"))
    }

    func testFallbackWithoutBatchAsksToPickOne() {
        let text = FallbackDoughAdvisor.answer(question: "Co teraz zrobić?", context: nil)
        XCTAssertFalse(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        XCTAssertTrue(text.contains("rinfresco") || text.contains("dzieży") || text.contains("partii") || text.contains("partię"))
    }

    @MainActor
    func testAdvisorUsesFallbackWhenFoundationModelsUnavailable() async {
        let advisor = LiveDoughAdvisor()
        advisor.refreshAvailability()
        let context = AdvisorContextBuilder.context(for: sampleBatch())
        let reply = await advisor.answer(question: "Kiedy dać do lodówki?", context: context)
        XCTAssertFalse(reply.text.isEmpty)
        XCTAssertEqual(advisor.engineKind, .fallback)
        XCTAssertEqual(reply.engine, .fallback)
        XCTAssertTrue(reply.text.contains("lodówk") || reply.text.contains("Lodówka") || reply.text.contains("lodówki"))
    }

    private func sampleBatch() -> DoughBatch {
        let recipe = StylePresets.recipe(for: .neapolitan)
        let start = Date(timeIntervalSince1970: 1_800_000_000)
        return DoughBatch(
            name: recipe.name,
            recipe: recipe,
            startedAt: start,
            steps: GuidedSchedule.makeSteps(for: recipe, start: start),
            log: [
                FermentationLogEntry(
                    stage: .mixing,
                    startedAt: start,
                    doughTemperatureC: 23,
                    ambientTemperatureC: 24,
                    notes: "Start partii"
                )
            ]
        )
    }
}

private extension JSONDecoder {
    static var iso8601: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
