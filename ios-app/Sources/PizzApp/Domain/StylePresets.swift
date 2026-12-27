import Foundation

enum StylePresets {
    static func recipe(for style: PizzaStyle) -> DoughRecipe {
        switch style {
        case .neapolitan:
            return DoughRecipe(
                name: "Neapolitańska 48 h",
                style: .neapolitan,
                notes: "Klasyka AVPN: miękkie kule, długa zimna fermentacja, wypiek w bardzo wysokiej temperaturze.",
                ballCount: 6,
                ballWeightGrams: 270,
                hydrationPercent: 62,
                saltPercent: 2.8,
                oilPercent: 0,
                sugarPercent: 0,
                leaveningKind: .freshYeast,
                leaveningPercent: 0.12,
                targetFermentationHours: 48,
                workflow: .ballThenCold,
                flourBlend: [FlourBlendItem(flourID: "caputo-pizzeria", name: "Caputo Pizzeria", percent: 100)],
                flourW: 270,
                crustGoal: .stg
            )
        case .roman:
            return DoughRecipe(
                name: "Rzymska tonda 48 h",
                style: .roman,
                notes: "Cieńsze, chrupiące placki. Wyższa hydracja, odrobina oliwy.",
                ballCount: 6,
                ballWeightGrams: 180,
                hydrationPercent: 70,
                saltPercent: 2.5,
                oilPercent: 2.0,
                sugarPercent: 0,
                leaveningKind: .freshYeast,
                leaveningPercent: 0.10,
                targetFermentationHours: 48,
                workflow: .ballThenCold,
                flourBlend: [
                    FlourBlendItem(flourID: "caputo-cuoco", name: "Caputo Cuoco", percent: 70),
                    FlourBlendItem(flourID: "manitoba", name: "Manitoba", percent: 30)
                ],
                flourW: 320,
                crustGoal: .tonda
            )
        case .teglia:
            return DoughRecipe(
                name: "Teglia romana 48 h",
                style: .teglia,
                notes: "Wysoka hydracja, oliwa, długie składania. Ciasto do blachy, nie do wałka.",
                ballCount: 2,
                ballWeightGrams: 800,
                hydrationPercent: 80,
                saltPercent: 2.6,
                oilPercent: 3.0,
                sugarPercent: 0,
                leaveningKind: .levain100,
                leaveningPercent: 16,
                targetFermentationHours: 48,
                workflow: .bulkThenCold,
                flourBlend: [FlourBlendItem(flourID: "caputo-nuvola", name: "Caputo Nuvola", percent: 100)],
                flourW: 340,
                crustGoal: .tegliaPala
            )
        case .allaPala:
            return DoughRecipe(
                name: "Alla Pala 48 h",
                style: .allaPala,
                notes: "Wydłużone placki, sprężysty miękisz, oliwa w cieście.",
                ballCount: 4,
                ballWeightGrams: 320,
                hydrationPercent: 75,
                saltPercent: 2.5,
                oilPercent: 2.5,
                sugarPercent: 0,
                leaveningKind: .freshYeast,
                leaveningPercent: 0.10,
                targetFermentationHours: 48,
                workflow: .bulkThenCold,
                flourBlend: [FlourBlendItem(flourID: "caputo-cuoco", name: "Caputo Cuoco", percent: 100)],
                flourW: 300,
                crustGoal: .tegliaPala
            )
        case .sfincione:
            return DoughRecipe(
                name: "Sfincione 24 h",
                style: .sfincione,
                notes: "Sycylijski placek z blachy. Miększe, bardziej pieczywne ciasto.",
                ballCount: 2,
                ballWeightGrams: 700,
                hydrationPercent: 70,
                saltPercent: 2.2,
                oilPercent: 4.0,
                sugarPercent: 1.0,
                leaveningKind: .freshYeast,
                leaveningPercent: 0.25,
                targetFermentationHours: 24,
                workflow: .bulkThenCold,
                flourBlend: [
                    FlourBlendItem(flourID: "rimacinata", name: "Semola rimacinata", percent: 40),
                    FlourBlendItem(flourID: "caputo-pizzeria", name: "Caputo Pizzeria", percent: 60)
                ],
                flourW: 260,
                crustGoal: .tegliaPala
            )
        case .sicilian:
            return DoughRecipe(
                name: "Sycylijska 24 h",
                style: .sicilian,
                notes: "Grubszy placek, oliwa, wyraźny miękisz.",
                ballCount: 2,
                ballWeightGrams: 650,
                hydrationPercent: 68,
                saltPercent: 2.3,
                oilPercent: 3.5,
                sugarPercent: 0.5,
                leaveningKind: .instantYeast,
                leaveningPercent: 0.08,
                targetFermentationHours: 24,
                workflow: .bulkThenCold,
                flourBlend: [FlourBlendItem(flourID: "rimacinata", name: "Semola rimacinata", percent: 100)],
                flourW: 240,
                crustGoal: .tegliaPala
            )
        }
    }

    static var librarySeed: [DoughRecipe] {
        PizzaStyle.allCases.map { recipe(for: $0) }
    }
}
