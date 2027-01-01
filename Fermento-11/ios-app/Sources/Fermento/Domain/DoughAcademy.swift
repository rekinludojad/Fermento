import Foundation

struct AcademyStage: Equatable, Identifiable {
    var id: Int
    var title: String
    var body: String
    var steps: [String]
}

enum DoughAcademy {
    static let stages: [AcademyStage] = [
        AcademyStage(id: 1, title: "Mąka i zaczyn", body: "W mówi, jak długo mąka utrzyma ciasto. Poolish, biga i Lievito Madre dają smak, a ciasto bezpośrednie jest najprostsze na start.", steps: ["Sprawdź W mąki.", "Wybierz zaczyn.", "Przy Lievito Madre zrób kąpiel wodną i rinfresco."]),
        AcademyStage(id: 2, title: "Odważanie i temperatura wody", body: "Ciasto nie powinno wyjść z miesienia cieplejsze niż 23–25°C. Za ciepła woda przyspiesza fermentację i psuje smak.", steps: ["Odważ składniki.", "Zmierz kuchnię i mąkę.", "Dobierz temperaturę wody według DDT."]),
        AcademyStage(id: 3, title: "Miesienie krok po kroku", body: "W dzieży spiralnej i w domu kolejność jest ta sama: mąka i woda, zaczyn, sól, reszta wody, na końcu oliwa.", steps: ["W dzieży: 1. bieg do połączenia, potem 2. bieg.", "W domu: mieszaj ręką albo łyżką, potem wyrabiaj na blacie.", "Sól dodaj po zaczynie.", "Test okna: rozciągnij kawałek ciasta. Jeśli robi cienką błonę bez rwania, gluten jest gotowy."]),
        AcademyStage(id: 4, title: "Odpoczynek i składanie", body: "Składanie wzmacnia ciasto po miesieniu. Coil fold jest delikatny, slap and fold mocniejszy.", steps: ["Zostaw ciasto na 20–30 minut.", "Coil fold: unieś środek i złóż brzegi pod spód.", "Slap and fold: uderz ciastem o blat i złóż.", "Ciasto jest gotowe, gdy jest gładkie i trzyma kształt."]),
        AcademyStage(id: 5, title: "Fermentacja w masie i chłodnia", body: "Puntata to wzrost całego ciasta przed kulkowaniem. Przy 24–120 h lodówka powinna mieć 3–4°C.", steps: ["Przykryj pojemnik.", "Nie dokładaj mąki.", "Wstaw do lodówki, gdy masa jest gładka i lekko napuszona."]),
        AcademyStage(id: 6, title: "Dzielenie i kulkowanie", body: "Staglio to ważenie i napinanie kul. Spód kulki ma być zamknięty, a kule nie mogą się stykać.", steps: ["Tnij ciasto wagą.", "Podwijaj brzegi pod spód.", "Zamknij łączenie.", "Ułóż kule w kuwecie 60×40."]),
        AcademyStage(id: 7, title: "Temperowanie przed pieczeniem", body: "Kula z lodówki musi się ogrzać. Test palca mówi, czy jest niedofermentowana, idealna, czy przefermentowana.", steps: ["Wyjmij kule przed serwisem.", "Naciśnij palcem.", "Wgłębienie wraca szybko: jeszcze poczekaj.", "Wraca powoli: piecz.", "Zostaje dziura i kula się rozlewa: jest przefermentowana."]),
        AcademyStage(id: 8, title: "Rozciąganie i wypiek", body: "Gaz wypychasz ze środka do rantu. W piecu elektrycznym zacznij od 450°C góra i 350°C dół.", steps: ["Nie zgniataj rantu.", "Rozciągaj od środka.", "Obróć pizzę w piecu.", "Wyjmij, gdy rant jest wypieczony, a spód suchy."]),
        AcademyStage(id: 9, title: "Najczęstsze błędy amatora", body: "Większość wpadek da się naprawić od razu, jeśli wiesz, na co patrzeć.", steps: ["Ciasto się rwie: daj mu odpocząć i nie ciągnij na siłę.", "Lepi się: zwilż dłonie, nie dosypuj od razu mąki.", "Nie rośnie: sprawdź temperaturę i czy zaczyn był żywy.", "Ranty płaskie: zostaw więcej ciasta na brzegu i nie odgazowuj.", "Ranty blade: podnieś górę pieca.", "Spód przypalony: zejdź z temperaturą dołu."])
    ]

    static func tailored(for recipe: DoughRecipe, mixer: MixerKind = .spiral) -> [AcademyStage] {
        let scaled = DoughMath.scale(recipe)
        let starter: String
        if recipe.usesLievitoMadre, let preferment = scaled.preferment {
            starter = "Lievito Madre \(recipe.lievitoMadreStyle.polishName): do dzieży \(TimeFormat.grams(preferment.totalGrams)). Mąka do dzieży \(TimeFormat.grams(scaled.flourToAddGrams)), woda do dzieży \(TimeFormat.grams(scaled.waterToAddGrams))."
        } else if recipe.usesBuiltPreferment, let preferment = scaled.preferment {
            starter = "\(recipe.prefermentStyle.polishName): \(TimeFormat.grams(preferment.totalGrams)). Potem mąka \(TimeFormat.grams(scaled.flourToAddGrams)) i woda \(TimeFormat.grams(scaled.waterToAddGrams))."
        } else if recipe.leaveningKind == .levain100, let preferment = scaled.preferment {
            starter = "Zakwas 100%: \(TimeFormat.grams(preferment.totalGrams)). W dzieży dodatkowo mąka \(TimeFormat.grams(scaled.flourToAddGrams)) i woda \(TimeFormat.grams(scaled.waterToAddGrams))."
        } else {
            starter = "Ciasto bezpośrednie: mąka \(TimeFormat.grams(scaled.totalFlourGrams)), woda \(TimeFormat.grams(scaled.totalWaterGrams)), \(recipe.leaveningKind.polishName) \(TimeFormat.grams(scaled.yeastGrams))."
        }
        let mix = mixer == .hand
            ? "W domu mieszaj ręcznie: najpierw mąka z wodą, potem zaczyn, potem sól. Wyrabiaj, aż przejdziesz test okna glutenowego."
            : "W dzieży spiralnej: 1. bieg do połączenia, zaczyn, sól, bassinage na 2. biegu. Cel ciasta 23–25°C."
        return [
            AcademyStage(id: 1, title: "Ta receptura", body: "\(recipe.ballCount) kul po \(TimeFormat.grams(recipe.ballWeightGrams)). Hydracja \(TimeFormat.percent(recipe.hydrationPercent)), fermentacja \(Int(recipe.targetFermentationHours)) h.", steps: [starter]),
            AcademyStage(id: 2, title: "Miesienie tej partii", body: mix, steps: ["Sól: \(TimeFormat.grams(scaled.saltGrams)).", recipe.oilPercent > 0.05 ? "Oliwa: \(TimeFormat.grams(scaled.oilGrams))." : "Ta receptura nie potrzebuje oliwy."]),
            AcademyStage(id: 3, title: "Dalej jak w akademii", body: "Po miesieniu składaj, fermentuj, kulkuj, temperuj i piecz według 9 etapów akademii.", steps: ["Piec: \(Int(recipe.ovenTopC))°C góra / \(Int(recipe.ovenBottomC))°C dół."])
        ]
    }
}
