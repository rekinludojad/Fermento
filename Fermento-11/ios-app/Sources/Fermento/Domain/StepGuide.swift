import Foundation

struct StepGuide: Equatable {
    var ingredients: [ScaledIngredient]
    var waterC: Double?
    var vessel: String
    var microSteps: [String]
    var readySigns: [String]
    var warning: String?
    var advisorPrompt: String
}

enum StepGuideBuilder {
    static func guide(
        for step: GuideStep,
        recipe: DoughRecipe,
        roomC: Double = 22,
        flourC: Double = 20,
        mixer: MixerKind = .spiral
    ) -> StepGuide {
        let scaled = DoughMath.scale(recipe)
        let waterC = waterTemperature(recipe: recipe, scaled: scaled, roomC: roomC, flourC: flourC, mixer: mixer, step: step)
        let ingredients = ingredients(for: step, recipe: recipe, scaled: scaled)
        let vessel = vessel(for: step, recipe: recipe)
        let microSteps = microSteps(for: step, recipe: recipe, scaled: scaled, waterC: waterC, roomC: roomC)
        let readySigns = readySigns(for: step, recipe: recipe)
        let warning = warning(for: step, recipe: recipe)
        let prompt = advisorPrompt(step: step, recipe: recipe, ingredients: ingredients, waterC: waterC, vessel: vessel)
        return StepGuide(
            ingredients: ingredients,
            waterC: waterC,
            vessel: vessel,
            microSteps: microSteps,
            readySigns: readySigns,
            warning: warning,
            advisorPrompt: prompt
        )
    }

    private static func waterTemperature(
        recipe: DoughRecipe,
        scaled: ScaledDough,
        roomC: Double,
        flourC: Double,
        mixer: MixerKind,
        step: GuideStep
    ) -> Double? {
        let water: Double
        switch step.kind {
        case .mixPreferment:
            if recipe.usesLievitoMadre, let refresh = RinfrescoMath.plan(for: recipe) {
                water = refresh.waterGrams
            } else {
                water = scaled.preferment?.waterGrams ?? scaled.totalWaterGrams
            }
        case .autolyse, .addLeaven, .addSalt:
            water = scaled.preferment == nil ? scaled.totalWaterGrams : scaled.waterToAddGrams
        default:
            return nil
        }
        let result = DDTMath.calculate(
            DDTInput(
                targetDoughC: step.kind == .mixPreferment ? 20 : 24,
                roomC: roomC,
                flourC: flourC,
                mixer: step.kind == .mixPreferment ? .hand : mixer,
                prefermentC: scaled.preferment != nil && step.kind != .mixPreferment && step.kind != .autolyse
                    ? DDTMath.defaultPrefermentC
                    : nil,
                waterGrams: water
            )
        )
        return result.requiredWaterC
    }

    private static func ingredients(for step: GuideStep, recipe: DoughRecipe, scaled: ScaledDough) -> [ScaledIngredient] {
        switch step.kind {
        case .mixPreferment:
            if recipe.usesLievitoMadre, let plan = RinfrescoMath.plan(for: recipe) {
                return [
                    ScaledIngredient(id: "lm-mother", name: "Lievito Madre z lodówki", grams: plan.motherGrams, bakerPercent: 0),
                    ScaledIngredient(id: "lm-flour", name: "Mąka do rinfresco", grams: plan.flourGrams, bakerPercent: 0),
                    ScaledIngredient(id: "lm-water", name: "Woda do rinfresco", grams: plan.waterGrams, bakerPercent: 0),
                    ScaledIngredient(id: "lm-needed", name: "LM do ciasta", grams: plan.neededStarterGrams, bakerPercent: 0),
                    ScaledIngredient(id: "lm-reserve", name: "Rezerwa z powrotem do lodówki", grams: plan.reserveGrams, bakerPercent: 0)
                ]
            }
            return scaled.stages.first?.ingredients ?? []
        case .autolyse:
            if recipe.usesBuiltPreferment {
                return (scaled.stages.last?.ingredients ?? []).filter {
                    $0.id.hasPrefix("final-") && $0.id != "final-salt" && $0.id != "final-oil" && $0.id != "final-pref" && $0.id != "final-sugar"
                }
            }
            return scaled.ingredients.filter { ["salt", "oil", "yeast", "preferment", "sugar"].contains($0.id) == false }
        case .addLeaven:
            if recipe.usesBuiltPreferment {
                return scaled.stages.last?.ingredients.filter { $0.id == "final-pref" } ?? []
            }
            var items = scaled.ingredients.filter { $0.id == "yeast" || $0.id == "preferment" }
            if recipe.leaveningKind.isPreferment, let preferment = scaled.preferment {
                let starterName = recipe.usesLievitoMadre ? "Lievito Madre" : "zakwas 100%"
                items.append(ScaledIngredient(id: "starter-flour-in", name: "Mąka z \(starterName)", grams: preferment.flourGrams, bakerPercent: 0))
                items.append(ScaledIngredient(id: "starter-water-in", name: "Woda z \(starterName)", grams: preferment.waterGrams, bakerPercent: 0))
                items.append(ScaledIngredient(id: "flour-bowl", name: "Mąka do dzieży", grams: scaled.flourToAddGrams, bakerPercent: 0))
                items.append(ScaledIngredient(id: "water-bowl", name: "Woda do dzieży", grams: scaled.waterToAddGrams, bakerPercent: 0))
            }
            return items
        case .addSalt:
            return [ScaledIngredient(id: "salt", name: "Sól", grams: scaled.saltGrams, bakerPercent: recipe.saltPercent)]
        case .addOil:
            var items: [ScaledIngredient] = []
            if scaled.oilGrams > 0.01 {
                items.append(ScaledIngredient(id: "oil", name: "Oliwa", grams: scaled.oilGrams, bakerPercent: recipe.oilPercent))
            }
            if scaled.sugarGrams > 0.01 {
                items.append(ScaledIngredient(id: "sugar", name: "Cukier / słód", grams: scaled.sugarGrams, bakerPercent: recipe.sugarPercent))
            }
            return items
        case .balling:
            return [
                ScaledIngredient(id: "balls", name: "Kule", grams: Double(recipe.ballCount), bakerPercent: 0),
                ScaledIngredient(id: "ball-weight", name: "Waga 1 kuli", grams: recipe.ballWeightGrams, bakerPercent: 0)
            ]
        default:
            return []
        }
    }

    private static func vessel(for step: GuideStep, recipe: DoughRecipe) -> String {
        switch step.kind {
        case .mixPreferment, .prefermentRest:
            if recipe.usesLievitoMadre {
                return recipe.lievitoMadreStyle == .licoli
                    ? "Słoik albo pojemnik z pokrywką. Zostaw miejsce na 3× wzrost."
                    : "Miska, przykryta wilgotną ściereczką albo folią."
            }
            return recipe.prefermentStyle == .poolish
                ? "Wysoki pojemnik z pokrywką. Zostaw miejsce na 3× wzrost."
                : "Pojemnik z pokrywką lekko rozszczelnioną."
        case .autolyse, .addLeaven, .addSalt, .addOil, .fold, .bulkRest:
            return "Dzieża albo miska, przykryta folią lub pokrywką."
        case .balling, .fridgeIn, .temper:
            return "Kuweta 60×40 z pokrywką albo folią."
        case .bake:
            return "Łopata, mąka do podsypania, piec nagrzany."
        }
    }

    private static func microSteps(
        for step: GuideStep,
        recipe: DoughRecipe,
        scaled: ScaledDough,
        waterC: Double?,
        roomC: Double
    ) -> [String] {
        let water = waterC.map { PolishFormat.celsius($0) } ?? "wody o wyliczonej temperaturze"
        switch step.kind {
        case .mixPreferment:
            if recipe.usesLievitoMadre {
                return rinfrescoSteps(recipe: recipe, water: water)
            }
            return prefermentMixSteps(recipe: recipe, water: water)
        case .prefermentRest:
            if recipe.usesLievitoMadre {
                return [
                    "Zostaw Lievito Madre w 26–28°C na 3,5–4,5 h.",
                    "Nie wstawiaj go z powrotem do lodówki przed pieczeniem ciasta.",
                    "Gdy urośnie i pachnie słodkawo, odważ porcję do dzieży, a rezerwę schowaj."
                ]
            }
            return prefermentRestSteps(recipe: recipe, roomC: roomC)
        case .autolyse:
            return [
                "Odważ mąkę i wodę z listy powyżej. Nie dodawaj soli ani drożdży.",
                "Wlej wodę \(water) do mąki.",
                "Mieszaj 1–2 minuty tylko do nawilżenia suchej mąki. Nie wyrabiaj na gładko.",
                "Przykryj i zostaw na 30–60 minut."
            ]
        case .addLeaven:
            return leavenSteps(recipe: recipe, water: water)
        case .addSalt:
            return [
                "Posyp sól równomiernie na ciasto.",
                "Wyrabiaj na 1. biegu, potem na 2., aż sól zniknie, a masa znów będzie gładka.",
                "Jeśli ciasto jest twarde, dolewaj resztę zimnej wody cienkim strumieniem (bassinage).",
                "Cel: ciasto 23–25°C, elastyczne, odchodzące od ścianek dzieży."
            ]
        case .addOil:
            return [
                "Gdy ciasto jest już gładkie po soli, wlewaj oliwę cienkim strumieniem.",
                "Mieszaj na 1. biegu, aż tłuszcz całkowicie się wchłonie.",
                "Nie dolewaj oliwy na suchą mąkę."
            ]
        case .fold:
            return [
                "Zwilż dłonie. Chwyć brzeg ciasta i rozciągnij je do góry.",
                "Złóż płat na środek. Obróć pojemnik i powtórz z każdej strony.",
                "Zrób 4 składania. Ciasto ma nabrać siły, nie ciepła.",
                "Przykryj i zostaw w spokoju do następnego składania."
            ]
        case .bulkRest:
            return [
                "Zostaw ciasto w masie, przykryte.",
                "Pilnuj temperatury: około \(Int(roomC.rounded()))°C w kuchni.",
                "Nie dokładaj mąki. Jeśli powierzchnia przesycha, zwilż dłonie i przykryj szczelniej."
            ]
        case .fridgeIn:
            return [
                "Przełóż kule albo masę do kuwety 60×40.",
                "Zostaw odstęp między kulami, żeby się nie skleiły.",
                "Przykryj pokrywką i wstaw do lodówki.",
                "Zapisz temperaturę ciasta i lodówki w dzienniku."
            ]
        case .balling:
            return [
                "Wysyp ciasto na lekko podsypany blat.",
                "Podziel na \(recipe.ballCount) kule po \(TimeFormat.grams(recipe.ballWeightGrams)).",
                "Podwijaj brzegi pod spód, aż powierzchnia będzie napięta.",
                "Nie odgazowuj na siłę. Ułóż kule łączeniem do dołu."
            ]
        case .temper:
            return [
                "Wyjmij kuwetę z lodówki.",
                "Zostaw kule w temperaturze pokojowej do wypieku.",
                "Nie zdejmuj pokrywki za wcześnie, żeby kule nie obeschły.",
                "Kula jest gotowa, gdy po lekkim naciśnięciu palcem wraca powoli."
            ]
        case .bake:
            return [
                "Sprawdź, czy piec trzyma \(Int(recipe.ovenTopC))°C góra / \(Int(recipe.ovenBottomC))°C dół.",
                "Rozciągnij kulę od środka, zostaw rant.",
                "Nałóż sos i dodatki, wsuń na kamień.",
                "Obracaj, aż rant będzie wypieczony, a spód suchy."
            ]
        }
    }

    private static func rinfrescoSteps(recipe: DoughRecipe, water: String) -> [String] {
        let ratio = recipe.lievitoMadreStyle.refreshRatioLabel
        return [
            "Jeśli zaczyn był w lodówce, zrób kąpiel wodną 10–15 minut.",
            "Odważ matkę, mąkę i wodę z listy. Proporcja \(ratio).",
            recipe.lievitoMadreStyle == .pastaMadre
                ? "Wyrób Pasta Madre z mąką i wodą \(water) na gładkie, zwarte ciasto."
                : "Wymieszaj LiCoLi z mąką i wodą \(water) na gładką, lejącą masę.",
            "Przykryj i trzymaj w 26–28°C przez 3,5–4,5 h.",
            "Odważ porcję do ciasta, a rezerwę odłóż z powrotem do lodówki."
        ]
    }

    private static func prefermentMixSteps(recipe: DoughRecipe, water: String) -> [String] {
        switch recipe.prefermentStyle {
        case .poolish:
            return [
                "Rozpuść drożdże w wodzie o temperaturze \(water).",
                "Wsyp mąkę z listy powyżej.",
                "Wymieszaj rózgą albo łyżką na gładką, lejącą papkę bez grudek. Konsystencja jak ciasto naleśnikowe.",
                "Przykryj szczelnie i zostaw miejsce na 3× wzrost.",
                "Odstaw na \(Int(recipe.prefermentHours.rounded())) h w temperaturze około 18–20°C."
            ]
        case .biga:
            return [
                "Rozpuść drożdże w zimnej wodzie o temperaturze \(water).",
                "Wymieszaj krótko z mąką: 2–3 minuty w dzieży na 1. biegu albo ręcznie.",
                "Mieszaj TYLKO do luźnych, suchawych grudek. NIE wyrabiaj na gładką kulę.",
                "Przełóż do pojemnika z pokrywką lekko rozszczelnioną.",
                "Fermentuj w 16–18°C przez \(Int(recipe.prefermentHours.rounded())) h."
            ]
        case .direct:
            return [
                "To ciasto bezpośrednie. Preferment nie jest potrzebny."
            ]
        }
    }

    private static func prefermentRestSteps(recipe: DoughRecipe, roomC: Double) -> [String] {
        switch recipe.prefermentStyle {
        case .poolish:
            return [
                "Nie mieszaj poolishu w trakcie dojrzewania.",
                "Trzymaj pojemnik w około 18–20°C, z dala od pieca.",
                "Sprawdź zapach i powierzchnię przed dodaniem do ciasta."
            ]
        case .biga:
            return [
                "Nie ugniataj bigi. Ma zostać grudkowata.",
                "Trzymaj w 16–18°C. W cieplejszej kuchni (\(Int(roomC.rounded()))°C) skróć czas, jeśli zapach robi się ostry.",
                "Przed ciastem porwij bigę na kawałki."
            ]
        case .direct:
            return ["Preferment nie jest używany."]
        }
    }

    private static func leavenSteps(recipe: DoughRecipe, water: String) -> [String] {
        if recipe.usesBuiltPreferment {
            let name = recipe.prefermentStyle.polishName
            return [
                "Porwij dojrzały \(name) na kawałki.",
                "Dodaj go do autolizy razem z resztą mąki, jeśli została.",
                "Dolewaj wodę \(water) stopniowo.",
                "Wyrabiaj na 1. biegu, aż preferment zniknie w cieście."
            ]
        }
        if recipe.usesLievitoMadre {
            var steps = [
                recipe.lievitoMadreStyle == .pastaMadre
                    ? "Porwij dojrzałą Pasta Madre i rozpuść ją w części wody \(water), albo wkrusz do mąki na 1. biegu."
                    : "Wlej dojrzały LiCoLi do autolizy.",
                "Dodaj mąkę i wodę do dzieży z listy powyżej. Mąka i woda z zaczynu są już wliczone w hydrację.",
                "Wyrabiaj na 1. biegu, aż zaczyn zniknie w cieście.",
                "Cel temperatury ciasta: 23–25°C. Sól dodasz w następnym kroku."
            ]
            if recipe.usesHybridYeast {
                steps.insert("Dodaj ślad drożdży hybrydowych z listy, żeby serwis był równy.", at: 2)
            }
            if recipe.targetFermentationHours >= 48 {
                steps.append("Przy 48–120 h trzymaj lodówkę na 3–4°C, żeby kwasowość nie osłabiła glutenu.")
            }
            return steps
        }
        if recipe.leaveningKind.isPreferment {
            return [
                "Odważ \(recipe.leaveningKind.polishName) z listy powyżej.",
                "Rozprowadź zakwas w części wody \(water).",
                "Wlej do autolizy i wyrabiaj, aż masa będzie jednolita.",
                "Nie dodawaj jeszcze soli."
            ]
        }
        return [
            "Rozpuść drożdże w odrobinie wody \(water).",
            "Wlej do autolizy.",
            "Wyrabiaj na 1. biegu, aż ciasto będzie jednolite.",
            "Sól dodasz w następnym kroku."
        ]
    }

    private static func readySigns(for step: GuideStep, recipe: DoughRecipe) -> [String] {
        switch step.kind {
        case .mixPreferment:
            return ["Wszystkie składniki są połączone, bez suchych kieszeni mąki."]
        case .prefermentRest:
            if recipe.usesLievitoMadre {
                return [
                    "Objętość 2,5–3× większa.",
                    "Kopulasty szczyt i struktura plastra miodu.",
                    "Zapach słodkawy, mleczno-jogurtowy."
                ]
            }
            if recipe.prefermentStyle == .poolish {
                return [
                    "Kopuła z gęstą siatką bąbelków.",
                    "Objętość około 3× większa, środek lekko zapada się.",
                    "Zapach owocowo-jogurtowy."
                ]
            }
            return [
                "Objętość około 2× większa.",
                "W środku nitkowata struktura jak pajęczyna.",
                "Zapach mleczno-fermentacyjny."
            ]
        case .autolyse:
            return ["Mąka jest w pełni nawilżona, bez suchych grudek.", "Masa jest kudłata, jeszcze nie gładka."]
        case .addLeaven:
            return ["Drożdże albo preferment zniknęły w cieście.", "Masa jest jednolita."]
        case .addSalt:
            return ["Ciasto jest gładkie i sprężyste.", "Temperatura 23–25°C."]
        case .addOil:
            return ["Oliwa wchłonęła się, ciasto nie jest tłuste na powierzchni."]
        case .fold:
            return ["Ciasto trzyma kształt i jest wyraźnie mocniejsze."]
        case .bulkRest:
            return ["Masa lekko urosła i jest napowietrzona."]
        case .balling:
            return ["Każda kula ma napiętą skórkę i zadaną wagę."]
        case .fridgeIn:
            return ["Pojemnik jest przykryty i stoi w lodówce."]
        case .temper:
            return ["Kula po naciśnięciu wraca powoli i jest miękka, nie zimna w środku."]
        case .bake:
            return ["Rant jest wypieczony, spód suchy, ser w punkt."]
        }
    }

    private static func warning(for step: GuideStep, recipe: DoughRecipe) -> String? {
        switch step.kind {
        case .prefermentRest where recipe.usesLievitoMadre:
            return "Zbyt kwaśny albo octowy zapach i opadanie oznaczają, że Lievito Madre jest za słaby albo przefermentowany."
        case .prefermentRest where recipe.prefermentStyle == .poolish:
            return "Ostry zapach octu i mocne opadnięcie oznaczają, że poolish jest przefermentowany."
        case .prefermentRest where recipe.prefermentStyle == .biga:
            return "Jeśli biga zrobi się mokra i kwaśna, jest za ciepło albo za długo."
        case .mixPreferment where recipe.prefermentStyle == .biga:
            return "Gładka kula zamiast grudek to za długie mieszanie."
        default:
            return nil
        }
    }

    private static func advisorPrompt(
        step: GuideStep,
        recipe: DoughRecipe,
        ingredients: [ScaledIngredient],
        waterC: Double?,
        vessel: String
    ) -> String {
        let grams = ingredients.map { item in
            if item.id == "balls" {
                return "\(Int(item.grams)) kul"
            }
            return "\(item.name) \(TimeFormat.grams(item.grams))"
        }.joined(separator: ", ")
        var text = "Jestem przy kroku „\(step.title)” w partii \(recipe.name). Metoda: \(recipe.prefermentStyle.polishName), zaczyn: \(recipe.leaveningKind.polishName)."
        if !grams.isEmpty {
            text += " Składniki tego kroku: \(grams)."
        }
        if let waterC {
            text += " Woda \(PolishFormat.celsius(waterC))."
        }
        text += " Naczynie: \(vessel) Co mam zrobić teraz, krok po kroku?"
        return text
    }
}
