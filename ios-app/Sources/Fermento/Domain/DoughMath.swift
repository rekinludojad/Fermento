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

struct IngredientStage: Equatable, Identifiable {
    var id: String
    var title: String
    var ingredients: [ScaledIngredient]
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
    var stages: [IngredientStage]
}

struct BowlMassBalance: Equatable {
    var bowlFlourGrams: Double
    var bowlWaterGrams: Double
    var prefermentOrLMGrams: Double
    var saltGrams: Double
    var oilGrams: Double
    var sugarGrams: Double
    var extraYeastGrams: Double
    var weighedTotalGrams: Double
    var targetDoughGrams: Double
    var effectiveHydrationPercent: Double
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

        let hybridLeaven = (recipe.usesLievitoMadre && recipe.usesHybridYeast) ? recipe.hybridYeastPercent / 100 : 0
        let yeastInTotal: Double
        if recipe.leaveningKind.isPreferment {
            yeastInTotal = hybridLeaven
        } else {
            // Yeast added to a built biga/poolish is part of the target dough mass too.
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

        if recipe.usesBuiltPreferment {
            let flourInPreferment = totalFlour * (min(max(recipe.prefermentFlourPercent, 5), 80) / 100)
            let waterInPreferment = flourInPreferment * (recipe.prefermentHydrationPercent / 100)
            yeastGrams = totalFlour * leaven
            preferment = PrefermentSplit(
                totalGrams: flourInPreferment + waterInPreferment + yeastGrams,
                flourGrams: flourInPreferment,
                waterGrams: waterInPreferment
            )
            flourToAdd = totalFlour - flourInPreferment
            waterToAdd = totalWater - waterInPreferment
        } else if let prefermentHydration = recipe.effectiveLeavenHydration {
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
            yeastGrams = totalFlour * hybridLeaven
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
        if let preferment, !recipe.usesBuiltPreferment {
            ingredients.append(
                ScaledIngredient(
                    id: "preferment",
                    name: recipe.leaveningKind.polishName,
                    grams: preferment.totalGrams,
                    bakerPercent: recipe.leaveningPercent
                )
            )
        } else if !recipe.usesBuiltPreferment {
            ingredients.append(
                ScaledIngredient(
                    id: "yeast",
                    name: recipe.leaveningKind.polishName,
                    grams: yeastGrams,
                    bakerPercent: recipe.leaveningPercent
                )
            )
        } else if let preferment {
            ingredients.append(
                ScaledIngredient(
                    id: "preferment",
                    name: recipe.prefermentStyle.polishName,
                    grams: preferment.totalGrams,
                    bakerPercent: recipe.prefermentFlourPercent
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

        let stages = makeStages(
            recipe: recipe,
            blend: blend,
            totalFlour: totalFlour,
            flourToAdd: flourToAdd,
            waterToAdd: waterToAdd,
            yeastGrams: yeastGrams,
            saltGrams: saltGrams,
            oilGrams: oilGrams,
            sugarGrams: sugarGrams,
            preferment: preferment
        )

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
            ingredients: ingredients,
            stages: stages
        )
    }

    /// Returns per-ball dough weight for a requested total dough mass.
    static func ballWeightGrams(forDoughMass doughGrams: Double, recipe: DoughRecipe) -> Double {
        max(doughGrams, 0) / Double(max(recipe.ballCount, 1))
    }

    /// Returns per-ball dough weight for a requested total flour mass, preserving the current formula.
    static func ballWeightGrams(forFlourMass flourGrams: Double, recipe: DoughRecipe) -> Double {
        let current = scale(recipe)
        let flourShare = current.totalFlourGrams / max(current.totalDoughGrams, 1)
        guard flourShare.isFinite, flourShare > 0 else { return recipe.ballWeightGrams }
        let targetDoughMass = max(flourGrams, 0) / flourShare
        return targetDoughMass / Double(max(recipe.ballCount, 1))
    }

    private static func makeStages(
        recipe: DoughRecipe,
        blend: [FlourBlendItem],
        totalFlour: Double,
        flourToAdd: Double,
        waterToAdd: Double,
        yeastGrams: Double,
        saltGrams: Double,
        oilGrams: Double,
        sugarGrams: Double,
        preferment: PrefermentSplit?
    ) -> [IngredientStage] {
        if recipe.usesBuiltPreferment, let preferment {
            let prefFlour = blend.map { item in
                ScaledIngredient(
                    id: "pref-" + item.id.uuidString,
                    name: item.name,
                    grams: preferment.flourGrams * (item.percent / 100),
                    bakerPercent: recipe.prefermentFlourPercent * item.percent / 100
                )
            }
            var stage1 = prefFlour
            stage1.append(ScaledIngredient(id: "pref-water", name: "Woda", grams: preferment.waterGrams, bakerPercent: recipe.prefermentHydrationPercent * recipe.prefermentFlourPercent / 100))
            stage1.append(ScaledIngredient(id: "pref-yeast", name: recipe.leaveningKind.polishName, grams: yeastGrams, bakerPercent: recipe.leaveningPercent))

            var stage2 = blend.map { item in
                ScaledIngredient(
                    id: "final-" + item.id.uuidString,
                    name: item.name,
                    grams: flourToAdd * (item.percent / 100),
                    bakerPercent: (flourToAdd / totalFlour) * item.percent
                )
            }
            stage2.append(ScaledIngredient(id: "final-water", name: "Woda", grams: waterToAdd, bakerPercent: (waterToAdd / totalFlour) * 100))
            stage2.append(ScaledIngredient(id: "final-pref", name: recipe.prefermentStyle.polishName, grams: preferment.totalGrams, bakerPercent: recipe.prefermentFlourPercent))
            stage2.append(ScaledIngredient(id: "final-salt", name: "Sól", grams: saltGrams, bakerPercent: recipe.saltPercent))
            if oilGrams > 0.01 {
                stage2.append(ScaledIngredient(id: "final-oil", name: "Oliwa", grams: oilGrams, bakerPercent: recipe.oilPercent))
            }
            if sugarGrams > 0.01 {
                stage2.append(ScaledIngredient(id: "final-sugar", name: "Cukier", grams: sugarGrams, bakerPercent: recipe.sugarPercent))
            }
            return [
                IngredientStage(id: "stage1", title: "1 · Zaczyn — przygotuj wcześniej", ingredients: stage1),
                IngredientStage(id: "stage2", title: "2 · Ciasto właściwe — do dzieży", ingredients: stage2)
            ]
        }

        var single = blend.map { item in
            ScaledIngredient(
                id: item.id.uuidString,
                name: item.name,
                grams: flourToAdd * (item.percent / 100),
                bakerPercent: (flourToAdd / totalFlour) * item.percent
            )
        }
        single.append(ScaledIngredient(id: "water", name: "Woda", grams: waterToAdd, bakerPercent: (waterToAdd / totalFlour) * 100))
        if let preferment {
            let starterName = recipe.usesLievitoMadre
                ? "Lievito Madre dojrzały (\(recipe.lievitoMadreStyle.polishName))"
                : recipe.leaveningKind.polishName
            single.append(ScaledIngredient(id: "preferment", name: starterName, grams: preferment.totalGrams, bakerPercent: recipe.leaveningPercent))
            if recipe.usesHybridYeast && yeastGrams > 0.01 {
                single.append(ScaledIngredient(id: "yeast", name: "Drożdże hybrydowe", grams: yeastGrams, bakerPercent: recipe.hybridYeastPercent))
            }
        } else {
            single.append(ScaledIngredient(id: "yeast", name: recipe.leaveningKind.polishName, grams: yeastGrams, bakerPercent: recipe.leaveningPercent))
        }
        single.append(ScaledIngredient(id: "salt", name: "Sól", grams: saltGrams, bakerPercent: recipe.saltPercent))
        if oilGrams > 0.01 {
            single.append(ScaledIngredient(id: "oil", name: "Oliwa", grams: oilGrams, bakerPercent: recipe.oilPercent))
        }
        if sugarGrams > 0.01 {
            single.append(ScaledIngredient(id: "sugar", name: "Cukier", grams: sugarGrams, bakerPercent: recipe.sugarPercent))
        }
        return [IngredientStage(id: "direct", title: "Składniki — do dzieży", ingredients: single)]
    }

    static func massBalance(_ recipe: DoughRecipe) -> BowlMassBalance {
        let scaled = scale(recipe)
        let prefermentGrams = scaled.preferment?.totalGrams ?? 0
        let extraYeast: Double
        if recipe.usesBuiltPreferment {
            extraYeast = 0
        } else if scaled.preferment != nil {
            extraYeast = scaled.yeastGrams
        } else {
            extraYeast = scaled.yeastGrams
        }
        let weighed = scaled.flourToAddGrams
            + scaled.waterToAddGrams
            + prefermentGrams
            + scaled.saltGrams
            + scaled.oilGrams
            + scaled.sugarGrams
            + extraYeast
        let flour = scaled.totalFlourGrams
        let water = scaled.totalWaterGrams
        return BowlMassBalance(
            bowlFlourGrams: scaled.flourToAddGrams,
            bowlWaterGrams: scaled.waterToAddGrams,
            prefermentOrLMGrams: prefermentGrams,
            saltGrams: scaled.saltGrams,
            oilGrams: scaled.oilGrams,
            sugarGrams: scaled.sugarGrams,
            extraYeastGrams: extraYeast,
            weighedTotalGrams: weighed,
            targetDoughGrams: recipe.totalDoughGrams,
            effectiveHydrationPercent: flour > 0 ? (water / flour) * 100 : 0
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
