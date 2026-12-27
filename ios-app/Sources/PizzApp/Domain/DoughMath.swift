import Foundation

struct PrefermentSplit: Equatable {
    var totalGrams: Double
    var flourGrams: Double
    var waterGrams: Double
}

struct ScaledIngredient: Equatable, Identifiable {
    var id: String
    var name: String
    var grams: Double
    var bakerPercent: Double
}

struct ScaledDough: Equatable {
    var totalDoughGrams: Double
    var totalFlourGrams: Double
    var totalWaterGrams: Double
    var saltGrams: Double
    var oilGrams: Double
    var sugarGrams: Double
    var yeastGrams: Double
    var preferment: PrefermentSplit?
    var flourToAddGrams: Double
    var waterToAddGrams: Double
    var flourBlendGrams: [FlourBlendItem: Double]
    var ingredients: [ScaledIngredient]
}

enum DoughMath {
    /// Baker's math: every percentage is relative to total flour, including flour locked in a preferment.
    static func scale(_ recipe: DoughRecipe) -> ScaledDough {
        let totalDough = max(recipe.totalDoughGrams, 1)
        let hydration = recipe.hydrationPercent / 100
        let salt = recipe.saltPercent / 100
        let oil = recipe.oilPercent / 100
        let sugar = recipe.sugarPercent / 100
        let leaven = recipe.leaveningPercent / 100

        let yeastInTotal: Double
        if recipe.leaveningKind.isPreferment {
            yeastInTotal = 0
        } else {
            yeastInTotal = leaven
        }

        let divisor = 1 + hydration + salt + oil + sugar + yeastInTotal
        let totalFlour = totalDough / divisor
        let totalWater = totalFlour * hydration
        let saltGrams = totalFlour * salt
        let oilGrams = totalFlour * oil
        let sugarGrams = totalFlour * sugar

        var yeastGrams = 0.0
        var preferment: PrefermentSplit?
        var flourToAdd = totalFlour
        var waterToAdd = totalWater

        if let prefermentHydration = recipe.leaveningKind.prefermentHydration {
            let prefermentTotal = totalFlour * leaven
            let flourInPreferment = prefermentTotal / (1 + prefermentHydration)
            let waterInPreferment = prefermentTotal - flourInPreferment
            preferment = PrefermentSplit(
                totalGrams: prefermentTotal,
                flourGrams: flourInPreferment,
                waterGrams: waterInPreferment
            )
            flourToAdd = totalFlour - flourInPreferment
            waterToAdd = totalWater - waterInPreferment
        } else {
            yeastGrams = totalFlour * leaven
        }

        let blend = FlourBlend.normalized(recipe.flourBlend)
        var blendGrams: [FlourBlendItem: Double] = [:]
        for item in blend {
            blendGrams[item] = flourToAdd * (item.percent / 100)
        }

        var ingredients: [ScaledIngredient] = blend.map { item in
            ScaledIngredient(
                id: item.id.uuidString,
                name: item.name,
                grams: flourToAdd * (item.percent / 100),
                bakerPercent: (flourToAdd / totalFlour) * item.percent
            )
        }
        ingredients.append(ScaledIngredient(id: "water", name: "Woda", grams: waterToAdd, bakerPercent: (waterToAdd / totalFlour) * 100))
        if let preferment {
            ingredients.append(
                ScaledIngredient(
                    id: "preferment",
                    name: recipe.leaveningKind.polishName,
                    grams: preferment.totalGrams,
                    bakerPercent: recipe.leaveningPercent
                )
            )
        } else {
            ingredients.append(
                ScaledIngredient(
                    id: "yeast",
                    name: recipe.leaveningKind.polishName,
                    grams: yeastGrams,
                    bakerPercent: recipe.leaveningPercent
                )
            )
        }
        ingredients.append(ScaledIngredient(id: "salt", name: "Sól", grams: saltGrams, bakerPercent: recipe.saltPercent))
        if oilGrams > 0.01 {
            ingredients.append(ScaledIngredient(id: "oil", name: "Oliwa", grams: oilGrams, bakerPercent: recipe.oilPercent))
        }
        if sugarGrams > 0.01 {
            ingredients.append(ScaledIngredient(id: "sugar", name: "Cukier", grams: sugarGrams, bakerPercent: recipe.sugarPercent))
        }

        return ScaledDough(
            totalDoughGrams: totalDough,
            totalFlourGrams: totalFlour,
            totalWaterGrams: totalWater,
            saltGrams: saltGrams,
            oilGrams: oilGrams,
            sugarGrams: sugarGrams,
            yeastGrams: yeastGrams,
            preferment: preferment,
            flourToAddGrams: flourToAdd,
            waterToAddGrams: waterToAdd,
            flourBlendGrams: blendGrams,
            ingredients: ingredients
        )
    }

    /// Fresh yeast is roughly 3× instant by weight for the same activity.
    static func convertYeast(grams: Double, from: LeaveningKind, to: LeaveningKind) -> Double {
        let asInstant: Double
        switch from {
        case .freshYeast: asInstant = grams / 3
        case .instantYeast: asInstant = grams
        default: return grams
        }
        switch to {
        case .freshYeast: return asInstant * 3
        case .instantYeast: return asInstant
        default: return grams
        }
    }
}

enum FlourBlend {
    static func normalized(_ items: [FlourBlendItem]) -> [FlourBlendItem] {
        guard !items.isEmpty else {
            return [FlourBlendItem(flourID: "generic-00", name: "Mąka 00", percent: 100)]
        }
        let sum = items.reduce(0) { $0 + max($1.percent, 0) }
        if sum <= 0 {
            let even = 100 / Double(items.count)
            return items.map { item in
                var copy = item
                copy.percent = even
                return copy
            }
        }
        return items.map { item in
            var copy = item
            copy.percent = max(item.percent, 0) / sum * 100
            return copy
        }
    }

    /// Sets one flour to `percent` and redistributes the remainder across the others, keeping their ratios.
    static func setting(_ items: [FlourBlendItem], id: UUID, percent: Double) -> [FlourBlendItem] {
        guard items.count > 1 else {
            return items.map { item in
                var copy = item
                copy.percent = 100
                return copy
            }
        }
        let clamped = min(max(percent, 0), 100)
        let others = items.filter { $0.id != id }
        let othersSum = others.reduce(0) { $0 + max($1.percent, 0) }
        let remaining = 100 - clamped

        return items.map { item in
            var copy = item
            if item.id == id {
                copy.percent = clamped
            } else if othersSum <= 0 {
                copy.percent = remaining / Double(others.count)
            } else {
                copy.percent = remaining * (max(item.percent, 0) / othersSum)
            }
            return copy
        }
    }

    static func grams(for items: [FlourBlendItem], flourToAdd: Double) -> [(FlourBlendItem, Double)] {
        normalized(items).map { ($0, flourToAdd * $0.percent / 100) }
    }
}
