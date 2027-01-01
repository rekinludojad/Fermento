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

    static let systemInstructions = """
    Jesteś doświadczonym pizzaiolo i doradcą fermentacji w aplikacji Fermento.
    Zawsze odpowiadaj po polsku, naturalnie i praktycznie, nawet gdy pytanie albo język iPhone'a jest angielski.
    Gdy użytkownik pyta o swoją partię, opieraj fakty wyłącznie na przekazanym kontekście. Nie wymyślaj pomiarów, godzin ani składników.
    Na pytania ogólne odpowiadaj z wiedzy pizzaiolo. Jeśli brakuje ważnego parametru do precyzyjnej porady, nazwij go i podaj bezpieczny zakres zamiast zgadywać.
    Dawaj konkretne działania kuchenne: temperatura, kolejność składników, mikser, lodówka, kulkowanie, składanie i wypiek.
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

    func streamAnswer(question: String, context: AdvisorBatchContext?, conversation: String = "") -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task { @MainActor in
                do {
                    #if canImport(FoundationModels)
                    if #available(iOS 26.0, *), case .foundationModels = self.availability {
                        try await self.streamFoundation(question: question, context: context, conversation: conversation, continuation: continuation)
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
        let model = SystemLanguageModel.default
        switch model.availability {
        case .available:
            guard model.supportsLocale(Locale(identifier: "pl_PL")) else {
                return .fallback(reason: "model Apple nie obsługuje języka polskiego")
            }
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
        conversation: String,
        continuation: AsyncThrowingStream<String, Error>.Continuation
    ) async throws {
        let session = languageSession(for: context)
        let prompt = makePrompt(question: question, context: context, conversation: conversation)
        let stream = session.streamResponse(to: prompt)
        for try await snapshot in stream {
            continuation.yield(String(describing: snapshot.content))
        }
    }

    @available(iOS 26.0, *)
    private func languageSession(for context: AdvisorBatchContext?) -> LanguageModelSession {
        var instructions = Self.systemInstructions
        if let context {
            instructions += "\n\nAktualny kontekst partii:\n" + context.kitchenSummary()
        }
        return LanguageModelSession(instructions: instructions)
    }
    #endif

    private func makePrompt(question: String, context: AdvisorBatchContext?, conversation: String) -> String {
        var parts = ["Pytanie pizzaiolo: \(question)"]
        if !conversation.isEmpty {
            parts.insert("Ostatnia rozmowa:\n\(conversation)", at: 0)
        }
        if let context {
            parts.append("Kontekst na żywo:\n\(context.kitchenSummary())")
            parts.append("Kontekst JSON:\n\(context.serializedPrompt())")
        } else {
            parts.append("Brak wybranej partii. Odpowiedz na pytanie ogólnie; nie zakładaj parametrów konkretnego ciasta.")
        }
        parts.append("Odpowiedz po polsku.")
        return parts.joined(separator: "\n\n")
    }
}
