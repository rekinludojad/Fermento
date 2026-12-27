import Foundation

struct RinfrescoPlan: Equatable {
    var neededStarterGrams: Double
    var reserveGrams: Double
    var totalRefreshGrams: Double
    var motherGrams: Double
    var flourGrams: Double
    var waterGrams: Double
    var ratioLabel: String
    var hydrationPercent: Double
    var readyHours: Double
    var temperatureNote: String
}

enum RinfrescoMath {
    static func plan(
        neededStarterGrams: Double,
        reserveGrams: Double = 100,
        style: LievitoMadreStyle,
        hydrationPercent: Double? = nil
    ) -> RinfrescoPlan {
        let needed = max(neededStarterGrams, 1)
        let reserve = max(reserveGrams, 0)
        let total = needed + reserve
        let hydration = style == .licoli ? 100 : min(max(hydrationPercent ?? style.defaultHydrationPercent, 45), 50)
        let waterRatio = hydration / 100
        let parts = 1 + 1 + waterRatio
        return RinfrescoPlan(
            neededStarterGrams: needed,
            reserveGrams: reserve,
            totalRefreshGrams: total,
            motherGrams: total / parts,
            flourGrams: total / parts,
            waterGrams: total * waterRatio / parts,
            ratioLabel: style == .licoli ? "1 : 1 : 1" : "1 : 1 : \(PolishFormat.decimal(waterRatio, digits: 2))",
            hydrationPercent: hydration,
            readyHours: 4,
            temperatureNote: "Odświeżaj w 26–28°C przez 3,5–4,5 h. Po chłodni zrób najpierw kąpiel wodną 10–15 min, potem rinfresco."
        )
    }

    static func plan(for recipe: DoughRecipe) -> RinfrescoPlan? {
        guard recipe.usesLievitoMadre, let preferment = DoughMath.scale(recipe).preferment else { return nil }
        return plan(
            neededStarterGrams: preferment.totalGrams,
            reserveGrams: recipe.rinfrescoReserveGrams,
            style: recipe.lievitoMadreStyle,
            hydrationPercent: recipe.lievitoMadreHydrationPercent
        )
    }

    static func syncedInputs(from recipe: DoughRecipe) -> (needed: Double, reserve: Double, style: LievitoMadreStyle, hydration: Double)? {
        guard let plan = plan(for: recipe) else { return nil }
        let hydration = recipe.lievitoMadreStyle == .licoli ? 100 : recipe.lievitoMadreHydrationPercent
        return (plan.neededStarterGrams, plan.reserveGrams, recipe.lievitoMadreStyle, hydration)
    }
}
