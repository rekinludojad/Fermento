import Foundation

enum AdvisorEngineKind: String, Equatable {
    case foundationModels
    case fallback
}

struct AdvisorReply: Equatable {
    var text: String
    var engine: AdvisorEngineKind
}

enum FallbackDoughAdvisor {
    static func answer(question: String, context: AdvisorBatchContext?) -> String {
        let q = normalize(question)
        guard let context else {
            return generalAnswer(for: q)
        }

        if matches(q, ["krzyw", "wykres", "moment", "dojrzal", "przeferment", "niedoferment", "okno ideal"]) {
            return curveAnswer(context, question: question)
        }
        if matches(q, ["lodowk", "fridge", "chlod"]) {
            return fridgeAnswer(context)
        }
        if matches(q, ["kulk", "staglio", "kule"]) {
            return ballingAnswer(context)
        }
        if matches(q, ["klej", "sticky", "skladan", "mokre"]) {
            return stickyAnswer(context)
        }
        if matches(q, ["szybko", "rosnie", "przero", "za mocno"]) {
            return fastAnswer(context)
        }
        if matches(q, ["zimn", "chlodn", "cold kitchen", "niska temp"]) {
            return coldAnswer(context)
        }
        if matches(q, ["ogrza", "temper", "wyjac", "wyjm"]) {
            return temperAnswer(context)
        }
        if matches(q, ["rinfresco", "lievito", "madre", "licoli", "zakwas", "odswiez", "kapiel"]) {
            return lievitoAnswer(context)
        }
        if matches(q, ["wsad", "dziez", "85", "podziel"]) {
            return mixerAnswer(context)
        }
        if matches(q, ["rant", "450", "350"]) {
            return crustAnswer(context)
        }
        if matches(q, ["przeferment", "uratow"]) {
            return rescueAnswer(context)
        }
        if matches(q, ["klei", "dziezy", "dzieży"]) {
            return stickyAnswer(context)
        }
        if matches(q, ["sol", "sól"]) {
            return "Sól dodaj po zaczynie, nie bezpośrednio na drożdże. W tej partii sól to \(TimeFormat.percent(context.saltPercent)) mąki. Po dosypaniu wyrabiaj, aż ciasto znów będzie gładkie. Aktualny krok: \(context.currentStepTitle)."
        }
        return statusAnswer(context, question: question)
    }

    private static func lievitoAnswer(_ context: AdvisorBatchContext) -> String {
        "Dla \(context.doughName) Lievito Madre odśwież 3,5–4,5 h przed miesieniem w 26–28°C. Pasta Madre: 1:1:0,45, LiCoLi: 1:1:1, plus rezerwa do lodówki. Gotowy zaczyn urośnie 2,5–3×, zrobi kopułę i zapachnie słodkawo. Do dzieży dodaj go przed solą. Przy 48–120 h trzymaj lodówkę na 3–4°C. Aktualny krok: \(context.currentStepTitle)."
    }

    private static func fridgeAnswer(_ context: AdvisorBatchContext) -> String {
        if let fridgeAt = context.fridgeAt {
            let late = fridgeAt < context.capturedAt
            let when = TimeFormat.dayClock.string(from: fridgeAt)
            if late {
                return "Według harmonogramu lodówka dla \(context.doughName) była na \(when). Jeśli kule albo masa są już gładkie i lekko napuszone, wstaw teraz i zanotuj temperaturę. Jeśli ciasto jest jeszcze zbite, daj 15–20 minut odpoczynku i dopiero wtedy chłodź."
            }
            return "Dla \(context.doughName) lodówka jest zaplanowana na \(when). Przedtem masa ma być gładka, nie kwaśna. Zanotuj temperaturę ciasta i lodówki — model liczy dalej od tych pomiarów."
        }
        return "Ta partia idzie bez długiej lodówki. Trzymaj ją w chłodniejszym miejscu kuchni i pilnuj objętości, nie tylko zegarka."
    }

    private static func ballingAnswer(_ context: AdvisorBatchContext) -> String {
        let progress = Int((context.progress * 100).rounded())
        if let ballingAt = context.ballingAt {
            let when = TimeFormat.dayClock.string(from: ballingAt)
            if context.currentStepTitle.lowercased().contains("kulk") || ballingAt <= context.capturedAt.addingTimeInterval(20 * 60) {
                return "Tak — kulkowanie \(context.doughName) jest teraz na stole albo za chwilę (\(when)). Tnij wagą, napnij powierzchnię, nie odgazowuj na siłę. Postęp modelu: \(progress)%."
            }
            return "Jeszcze nie. Kulkowanie \(context.doughName) jest zaplanowane na \(when). Do tego czasu trzymaj masę w spokoju i sprawdź, czy gluten jest rozwinięty. Postęp modelu: \(progress)%."
        }
        return "W tej partii nie ma osobnego kroku kulkowania w harmonogramie. Oceń masę: jeśli jest napuszona i sprężysta, możesz dzielić; jeśli zbita, daj jej czas."
    }

    private static func stickyAnswer(_ context: AdvisorBatchContext) -> String {
        var tips = "Przy składaniu \(context.doughName) klejenie zwykle oznacza za krótką autolizę, za wysoką hydrację względem mąki albo za ciepłe ciasto."
        if context.hydrationPercent >= 70 {
            tips += " Hydracja \(TimeFormat.percent(context.hydrationPercent)) jest wysoka — zwilż dłonie, nie dosypuj mąki garściami."
        }
        if context.flourW < 240 {
            tips += " Mąka ma W \(Int(context.flourW.rounded())), więc gluten jest słabszy: wydłuż autolizę i składaj delikatniej."
        } else {
            tips += " Mąka W \(Int(context.flourW.rounded())) powinna to unieść, jeśli dasz ciastu 10–15 minut odpoczynku między składaniami."
        }
        tips += " Aktualny krok: \(context.currentStepTitle)."
        return tips
    }

    private static func fastAnswer(_ context: AdvisorBatchContext) -> String {
        let doughTemps = context.logs.compactMap(\.doughTemperatureC)
        let lastTemp = doughTemps.last
        var text = "Jeśli \(context.doughName) rośnie za szybko, najpierw sprawdź temperaturę. "
        if let lastTemp, lastTemp >= 25 {
            text += "Ostatni pomiar ciasta to \(PolishFormat.celsius(lastTemp)) — to już ciepło. "
        }
        if context.progress >= 0.75 {
            text += "Model pokazuje już \(Int((context.progress * 100).rounded()))% — możesz przyspieszyć lodówkę albo skrócić ciepło. "
        } else {
            text += "Schłodź pojemnik, zmniejsz przeciągi ciepła i nie dokładaj zaczynu. "
        }
        if let fridgeAt = context.fridgeAt, fridgeAt > context.capturedAt {
            text += "Planowana lodówka: \(TimeFormat.clock.string(from: fridgeAt))."
        }
        return text
    }

    private static func coldAnswer(_ context: AdvisorBatchContext) -> String {
        let ambient = context.logs.compactMap(\.ambientTemperatureC).last
        var text = "W zimnej kuchni \(context.doughName) będzie szło wolniej. "
        if let ambient {
            text += "Ostatnie otoczenie: \(PolishFormat.celsius(ambient)). "
        }
        text += "Nie dokładaj drożdży w panice. Wydłuż ciepło po wyrobieniu, a lodówkę wstaw dopiero gdy masa będzie gładka i lekko napuszona. "
        if let next = context.nextScheduledAt {
            text += "Najbliższy krok „\(context.currentStepTitle)” jest na \(TimeFormat.clock.string(from: next)); jeśli ciasto jest wyraźnie zapóźnione, dokończ go i pozwól harmonogramowi się przesunąć."
        }
        return text
    }

    private static func temperAnswer(_ context: AdvisorBatchContext) -> String {
        if let temperAt = context.temperAt {
            return "Kule \(context.doughName) wyjmij i ogrzej: \(TimeFormat.dayClock.string(from: temperAt)). Prosto z lodówki są twarde i słabo się rozciągają. Okno gotowości modelu: \(TimeFormat.dayClock.string(from: context.readyWindowStart)) – \(TimeFormat.clock.string(from: context.readyWindowEnd)). To szacunek — sprawdź objętość i sprężystość."
        }
        return "Ogrzej kule w temperaturze pokojowej, aż będą miękkie i podatne. Nie formuj ich prosto z zimna."
    }

    private static func curveAnswer(_ context: AdvisorBatchContext, question: String) -> String {
        let progress = Int((context.progress * 100).rounded())
        let window = "\(TimeFormat.dayClock.string(from: context.readyWindowStart)) – \(TimeFormat.clock.string(from: context.readyWindowEnd))"
        if context.progress < 0.90 {
            return "Krzywa \(context.doughName) jest jeszcze przed oknem: postęp \(progress)%. Szczyt modelu: \(TimeFormat.dayClock.string(from: context.peakDate)). Nie przyspieszaj wypieku. Jeśli kuchnia jest chłodna, daj kulom więcej czasu w cieple. Pytanie: \(question)"
        }
        if context.progress > 1.12 {
            return "Krzywa \(context.doughName) weszła w ryzyko przefermentowania: postęp \(progress)%. Jeśli kule są już bardzo luźne, piecz wcześniej i nie dokładaj ciepła. Okno było \(window)."
        }
        return "Krzywa \(context.doughName) jest w oknie idealnym: postęp \(progress)%, okno \(window). Oceń kule w rękach i piecz, gdy rant jest napowietrzony, a spód kuli sprężysty. \(question)"
    }

    private static func statusAnswer(_ context: AdvisorBatchContext, question: String) -> String {
        var text = "Dla \(context.doughName) (\(context.styleName)) teraz: \(context.currentStepTitle). \(context.currentStepInstruction) "
        if let next = context.nextScheduledAt {
            text += "Godzina: \(TimeFormat.dayClock.string(from: next)). "
        }
        text += "Postęp modelu \(Int((context.progress * 100).rounded()))%, okno gotowości \(TimeFormat.dayClock.string(from: context.readyWindowStart)) – \(TimeFormat.clock.string(from: context.readyWindowEnd)). "
        text += "Pytanie „\(question)” oceń też w rękach — model jest szacunkiem."
        return text
    }

    private static func mixerAnswer(_ context: AdvisorBatchContext) -> String {
        let doughKg = context.totalDoughGrams / 1000
        let flourKg = context.totalFlourGrams / 1000
        let fitsMaximum = doughKg <= MixerSplitMath.maximumDoughKg && flourKg <= MixerSplitMath.maximumFlourKg
        let recommendation: String
        if doughKg < MixerSplitMath.minimumDoughKg {
            recommendation = "Ta partia jest poniżej minimalnego wsadu 15 kg."
        } else if fitsMaximum {
            recommendation = "Cała partia mieści się w jednym wsadzie. Nie dziel jej."
        } else {
            let doughLoadCount = Int(ceil(doughKg / MixerSplitMath.maximumDoughKg))
            let flourLoadCount = Int(ceil(flourKg / MixerSplitMath.maximumFlourKg))
            let count = max(max(doughLoadCount, flourLoadCount), 1)
            recommendation = "Przekracza limit, zaplanuj \(count) równych wsadów."
        }
        return "Maxima MSM 50: misa 50 l, minimum 15 kg ciasta, maksymalnie 32 kg ciasta i 20 kg mąki. Ta partia ma około \(PolishFormat.decimal(doughKg, digits: 2)) kg ciasta i \(PolishFormat.decimal(flourKg, digits: 2)) kg mąki. \(recommendation) Aktualny krok: \(context.currentStepTitle)."
    }

    private static func crustAnswer(_ context: AdvisorBatchContext) -> String {
        "Żeby dostać większe ranty przy 450°C góra / 350°C dół, zostaw więcej ciasta na brzegu, nie zgniataj rantu palcami i wypychaj gaz ze środka na zewnątrz. Hydracja \(TimeFormat.percent(context.hydrationPercent)) i mąka W \(Int(context.flourW.rounded())) pomogą, jeśli kule są dobrze napowietrzone. Partia: \(context.doughName)."
    }

    private static func rescueAnswer(_ context: AdvisorBatchContext) -> String {
        "Jeśli kulki \(context.doughName) są przefermentowane, piecz wcześniej i nie dokładaj ciepła. Rozciągaj delikatnie, bo gluten jest już słaby. Jeśli da się jeszcze uformować placek, zrób cieńszą pizzę albo blachę zamiast wysokiego rantu. Postęp modelu: \(Int((context.progress * 100).rounded()))%."
    }

    private static func generalAnswer(for question: String) -> String {
        if matches(question, ["rinfresco", "lievito", "madre", "licoli", "kapiel"]) {
            return "Rinfresco: jeśli matka spała w lodówce, zrób kąpiel wodną 10–15 min w wodzie około 38°C z łyżeczką cukru, odciśnij i osusz. Potem odśwież Pasta Madre 1:1:0,50 albo LiCoLi 1:1:1, plus około 100 g rezerwy. Trzymaj 26–28°C przez 3,5–4,5 h, aż zaczyn urośnie 2,5–3× i zapachnie słodkawo."
        }
        if matches(question, ["85", "wsad", "podziel", "dziez"]) {
            return "Twój Maxima MSM 50 ma minimum 15 kg ciasta na wsad, ale maksymalnie 32 kg gotowego ciasta i 20 kg mąki. Przykład: 85 kulek po 270 g to 22,95 kg ciasta, więc mieści się w jednym wsadzie, o ile mąka nie przekracza 20 kg. Nie dziel tego automatycznie na dwie porcje."
        }
        if matches(question, ["klei", "klej", "dziez"]) {
            return "Gdy ciasto klei się w dzieży, nie dosypuj od razu mąki. Daj 10 minut odpoczynku, zwilż dłonie i sprawdź, czy woda nie była za ciepła. Jeśli hydracja jest wysoka, dolewaj resztę wody dopiero gdy gluten już trzyma."
        }
        if matches(question, ["rant", "450", "350"]) {
            return "Większe ranty przy 450°C góra / 350°C dół: zostaw gruby brzeg, wypchnij gaz ze środka do rantu i nie przebijaj krawędzi. Rozgrzej kamień i obracaj pizzę, aż rant urośnie i się zarumieni."
        }
        if matches(question, ["przeferment", "uratow"]) {
            return "Przefermentowane kulki piecz wcześniej. Formuj delikatnie, bez mocnego odgazowania. Jeśli kula się rozlewa, zrób cieńszy placek albo użyj ciasta na blachę zamiast wysokiego rantu."
        }
        if matches(question, ["lodowk"]) {
            return KnowledgeBase.articles.first { $0.id == "fridge" }?.body ?? "Wstaw ciasto do lodówki, gdy jest gładkie i lekko napuszone. Przy 48–120 h trzymaj 3–4°C."
        }
        if matches(question, ["kulk"]) {
            return "Kulkuj, gdy masa jest napowietrzona i sprężysta. Tnij wagą, podwiń brzegi pod spód, zamknij łączenie i ułóż kule w kuwecie z odstępem."
        }
        return "Mogę pomóc od razu: rinfresco, temperatura wody, klejące ciasto, kulkowanie, lodówka, ranty i ratowanie przefermentowanych kulek. Napisz, na którym kroku jesteś i co widzisz w dzieży albo w kuwecie."
    }

    private static func normalize(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pl_PL"))
            .lowercased()
    }

    private static func matches(_ text: String, _ needles: [String]) -> Bool {
        needles.contains { text.contains($0) }
    }
}
