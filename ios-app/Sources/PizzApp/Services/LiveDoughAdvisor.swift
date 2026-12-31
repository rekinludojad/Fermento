import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

enum AdvisorAvailability: Equatable {
    case foundationModels
    case fallback(reason: String)

    var polishLabel: String {
        switch self {
        case .foundationModels:
            return "Apple Intelligence na urządzeniu"
        case .fallback(let reason):
            return "Doradca regułowy · \(reason)"
        }
    }
}

@MainActor
final class LiveDoughAdvisor: ObservableObject {
    @Published private(set) var availability: AdvisorAvailability = .fallback(reason: "sprawdzam model")

    #if canImport(FoundationModels)
    private var sessionBox: Any?
    private var sessionBatchID: UUID?
    #endif

    static let systemInstructions = """
    Jesteś doświadczonym pizzaiolo i doradcą fermentacji w aplikacji PizzApp.
    Zawsze odpowiadaj po polsku, naturalnie i praktycznie, nawet gdy pytanie albo język iPhone'a jest angielski.
    Korzystaj wyłącznie z przekazanego kontekstu partii. Nie wymyślaj pomiarów, godzin ani składników, których nie ma.
    Dawaj konkretne działania kuchenne: temperatura, lodówka, kulkowanie, składanie, ogrzewanie.
    Użytkownik pracuje na spiralnym mikserze Maxima MSM 50: misa 50 l, minimum 15 kg ciasta, maksimum 32 kg ciasta i 20 kg mąki; spirala 120/240 obr./min, misa 15/30 obr./min.
    Nie traktuj 15 kg jako maksimum. Jeśli cała receptura mieści się w 32 kg gotowego ciasta i 20 kg mąki, zalecaj jeden pełny wsad. Dziel dopiero po przekroczeniu któregoś limitu.
    Zaznacz, że model fermentacji jest szacunkiem, a ocena ciasta w rękach jest ważniejsza.
    Odpowiadaj krótko, maksymalnie około 120 słów. Bez markdownowych nagłówków.
    """

    init() {
        refreshAvailability()
    }

    func refreshAvailability() {
        #if targetEnvironment(simulator)
        availability = .fallback(reason: "symulator nie uruchamia Apple Intelligence")
        return
        #endif
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            availability = foundationAvailability()
            return
        }
        #endif
        availability = .fallback(reason: "iOS bez FoundationModels")
    }

    var engineKind: AdvisorEngineKind {
        if case .foundationModels = availability { return .foundationModels }
        return .fallback
    }

    func analyzeCurve(analysis: FermentationCurveAnalysis, context: AdvisorBatchContext?) async -> AdvisorReply {
        let question = """
        Przeanalizuj krzywą fermentacji na podstawie dokładnych liczb modelu. Nie wymyślaj innych godzin ani procentów.
        \(analysis.summary)
        Postęp w planowanym wypieku: \(Int((analysis.progressAtBake * 100).rounded()))%.
        Wytrzymałość mąki: około \(Int(analysis.flourEnduranceHours.rounded())) h.
        Rekomendacja modelu: \(analysis.recommendation)
        Daj 2–3 konkretne zdania po polsku: czy ciasto jest na torze, niedofermentowane czy zagrożone przefermentowaniem, i co zmienić w czasie albo temperaturze.
        """
        return await answer(question: question, context: context)
    }

    func answer(question: String, context: AdvisorBatchContext?) async -> AdvisorReply {
        var last = ""
        do {
            for try await chunk in streamAnswer(question: question, context: context) {
                last = chunk
            }
        } catch {
            last = FallbackDoughAdvisor.answer(question: question, context: context)
            return AdvisorReply(text: last, engine: .fallback)
        }
        if last.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            last = FallbackDoughAdvisor.answer(question: question, context: context)
            return AdvisorReply(text: last, engine: .fallback)
        }
        return AdvisorReply(text: last, engine: engineKind)
    }

    func streamAnswer(question: String, context: AdvisorBatchContext?) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task { @MainActor in
                do {
                    #if canImport(FoundationModels)
                    if #available(iOS 26.0, *), case .foundationModels = self.availability {
                        try await self.streamFoundation(question: question, context: context, continuation: continuation)
                        continuation.finish()
                        return
                    }
                    #endif
                    continuation.yield(FallbackDoughAdvisor.answer(question: question, context: context))
                    continuation.finish()
                } catch {
                    continuation.yield(FallbackDoughAdvisor.answer(question: question, context: context))
                    continuation.finish()
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

    #if canImport(FoundationModels)
    @available(iOS 26.0, *)
    private func foundationAvailability() -> AdvisorAvailability {
        switch SystemLanguageModel.default.availability {
        case .available:
            return .foundationModels
        case .unavailable(.deviceNotEligible):
            return .fallback(reason: "to urządzenie nie obsługuje Apple Intelligence")
        case .unavailable(.appleIntelligenceNotEnabled):
            return .fallback(reason: "Apple Intelligence jest wyłączone")
        case .unavailable(.modelNotReady):
            return .fallback(reason: "model jeszcze się przygotowuje")
        @unknown default:
            return .fallback(reason: "model niedostępny")
        }
    }

    @available(iOS 26.0, *)
    private func streamFoundation(
        question: String,
        context: AdvisorBatchContext?,
        continuation: AsyncThrowingStream<String, Error>.Continuation
    ) async throws {
        let session = languageSession(for: context)
        let prompt = makePrompt(question: question, context: context)
        let stream = session.streamResponse(to: prompt)
        for try await snapshot in stream {
            continuation.yield(String(describing: snapshot.content))
        }
    }

    @available(iOS 26.0, *)
    private func languageSession(for context: AdvisorBatchContext?) -> LanguageModelSession {
        if let existing = sessionBox as? LanguageModelSession, sessionBatchID == context?.batchID {
            return existing
        }
        var instructions = Self.systemInstructions
        if let context {
            instructions += "\n\nAktualny kontekst partii:\n" + context.kitchenSummary()
        }
        let session = LanguageModelSession(instructions: instructions)
        sessionBox = session
        sessionBatchID = context?.batchID
        return session
    }
    #endif

    private func makePrompt(question: String, context: AdvisorBatchContext?) -> String {
        var parts = ["Pytanie pizzaiolo: \(question)"]
        if let context {
            parts.append("Kontekst na żywo:\n\(context.kitchenSummary())")
            parts.append("Kontekst JSON:\n\(context.serializedPrompt())")
        } else {
            parts.append("Brak wybranej partii. Odpowiedz ogólnie i poproś o wybór aktywnego ciasta.")
        }
        parts.append("Odpowiedz po polsku.")
        return parts.joined(separator: "\n\n")
    }
}
