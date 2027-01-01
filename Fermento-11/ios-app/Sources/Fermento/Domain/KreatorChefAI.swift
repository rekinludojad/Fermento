import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

struct KreatorReviewState: Equatable {
    var recipe: DoughRecipe
    var roomC: Double
    var fridgeC: Double
    var flourC: Double
    var effectiveW: Double
    var locks: FieldLocks
}

struct KreatorAIReview: Equatable {
    var insight: String
    var engine: AdvisorEngineKind
    var suggestedHydration: Double?
    var suggestedOil: Double?
    var suggestedSugar: Double?
    var suggestedMethod: PrefermentStyle?
    var suggestedHours: Double?
    var suggestedBallWeight: Double?
}

enum KreatorChefFallback {
    static func review(_ state: KreatorReviewState, recommendation: AdaptationResult) -> KreatorAIReview {
        var notes: [String] = []
        let hours = state.recipe.targetFermentationHours
        let goal = state.recipe.crustGoal

        if goal == .canotto {
            notes.append("Przy dużych rantach daj autolizę 20–30 minut i kulkuj delikatnie, żeby nie wypuścić gazu z obręczy.")
            if state.recipe.prefermentStyle == .direct && hours >= 24 && !state.recipe.usesMolinoGrassi {
                notes.append("Biga albo poolish lepiej zbuduje rant niż ciasto bezpośrednie.")
            }
        } else if goal == .tonda {
            notes.append("Przy cienkiej tondzie pilnuj chrupkości: nie podnoś hydracji ponad to, co uniesie mąka.")
        } else {
            notes.append("Trzymaj hydrację w zakresie mąki i oceniaj ciasto w rękach, nie tylko na suwaku.")
        }

        if hours >= 120 {
            if state.effectiveW < 300 {
                notes.append("Na 5 dni zimnej maturacji W \(Int(state.effectiveW.rounded())) jest na styk — domieszaj mocniejszą mąkę albo skróć chłód.")
            } else {
                notes.append("W \(Int(state.effectiveW.rounded())) powinno unieść \(Int(hours.rounded())) h chłodu, jeśli ciasto wejdzie do lodówki chłodne.")
            }
        }

        if state.recipe.ovenTopC >= 420 {
            notes.append("Piec \(Int(state.recipe.ovenTopC))/\(Int(state.recipe.ovenBottomC))°C nie potrzebuje cukru — kolor zrobi radiacja.")
        } else if state.recipe.ovenTopC <= 320 {
            notes.append("Przy chłodniejszym piecu odrobina słodu i oliwy pomoże w kolorze i chrupkości.")
        }

        if !state.locks.manual.isEmpty {
            notes.append("Pola Ręcznie zostawiam bez zmian.")
        }

        var method = recommendation.method
        if goal == .canotto && hours >= 24 && !state.recipe.leaveningKind.isPreferment && !state.recipe.usesMolinoGrassi {
            method = .biga
        }

        return KreatorAIReview(
            insight: notes.joined(separator: " "),
            engine: .fallback,
            suggestedHydration: recommendation.hydration,
            suggestedOil: recommendation.oil,
            suggestedSugar: recommendation.sugar,
            suggestedMethod: method,
            suggestedHours: nil,
            suggestedBallWeight: recommendation.ballWeightGrams
        )
    }

    static func apply(_ review: KreatorAIReview, to recipe: DoughRecipe, locks: FieldLocks) -> DoughRecipe {
        var next = recipe
        if let hydration = review.suggestedHydration, !locks.isManual(.hydration) {
            next.hydrationPercent = hydration
        }
        if let oil = review.suggestedOil, !locks.isManual(.oil) {
            next.oilPercent = oil
        }
        if let sugar = review.suggestedSugar, !locks.isManual(.sugar) {
            next.sugarPercent = sugar
        }
        if let method = review.suggestedMethod, !locks.isManual(.method), !recipe.leaveningKind.isPreferment, !recipe.usesMolinoGrassi {
            next.prefermentStyle = method
            next.prefermentFlourPercent = method.defaultFlourPercent
            next.prefermentHours = method.defaultMaturationHours
        }
        if let hours = review.suggestedHours {
            next.targetFermentationHours = FermentationDuration.clamp(hours)
        }
        if let weight = review.suggestedBallWeight, !locks.isManual(.ballWeight) {
            next.ballWeightGrams = weight
        }
        return next
    }
}

@MainActor
final class KreatorChefAI: ObservableObject {
    @Published private(set) var availability: AdvisorAvailability = .fallback(reason: "sprawdzam model")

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

    func review(state: KreatorReviewState, recommendation: AdaptationResult) async -> KreatorAIReview {
        let fallback = KreatorChefFallback.review(state, recommendation: recommendation)
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), case .foundationModels = availability {
            do {
                let text = try await foundationInsight(state: state, recommendation: recommendation)
                if !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    var review = fallback
                    review.insight = text
                    review.engine = .foundationModels
                    return review
                }
            } catch {
                return fallback
            }
        }
        #endif
        return fallback
    }

    #if canImport(FoundationModels)
    @available(iOS 26.0, *)
    private func foundationAvailability() -> AdvisorAvailability {
        switch SystemLanguageModel.default.availability {
        case .available:
            guard SystemLanguageModel.default.supportsLocale(Locale(identifier: "pl_PL")) else {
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
    private func foundationInsight(state: KreatorReviewState, recommendation: AdaptationResult) async throws -> String {
        let session = LanguageModelSession(instructions: """
        Jesteś pizzaiolo w Fermento. Odpowiadasz wyłącznie po polsku, krótko, maksymalnie 80 słów.
        Użytkownik ma spiralny mikser Maxima MSM 50: 15 kg minimalnego wsadu, maksymalnie 32 kg ciasta i 20 kg mąki. Nie dziel receptury, jeśli cała mieści się w tych limitach.
        Nie wymyślaj pomiarów spoza kontekstu. Nie proponuj nadpisywania pól oznaczonych Ręcznie.
        """)
        let locks = state.locks.manual.map(\.rawValue).sorted().joined(separator: ", ")
        let blend = FlourBlend.normalized(state.recipe.flourBlend)
            .map { "\($0.name) \(TimeFormat.percent($0.percent))" }
            .joined(separator: ", ")
        let prompt = """
        Oceń to ciasto i daj 2–3 praktyczne zdania: autoliza, metoda, wytrzymałość glutenu, piec.
        Cel: \(state.recipe.crustGoal.polishName)
        Piec: \(state.recipe.ovenKind.polishName) \(Int(state.recipe.ovenTopC))/\(Int(state.recipe.ovenBottomC))°C
        Mąka: \(blend), W \(Int(state.effectiveW.rounded()))
        Hydracja \(TimeFormat.percent(state.recipe.hydrationPercent)), oliwa \(TimeFormat.percent(state.recipe.oilPercent)), cukier \(TimeFormat.percent(state.recipe.sugarPercent))
        Zaczyn: \(state.recipe.leaveningKind.polishName), metoda \(state.recipe.prefermentStyle.polishName)
        Czas: \(Int(state.recipe.targetFermentationHours)) h, kuchnia \(state.roomC)°C, lodówka \(state.fridgeC)°C
        Kule: \(state.recipe.ballCount) × \(Int(state.recipe.ballWeightGrams)) g
        Rekomendacja Auto: hydracja \(TimeFormat.percent(recommendation.hydration)), metoda \(recommendation.method.polishName)
        Pola Ręcznie: \(locks.isEmpty ? "brak" : locks)
        """
        let response = try await session.respond(to: prompt)
        return String(describing: response.content)
    }
    #endif
}
