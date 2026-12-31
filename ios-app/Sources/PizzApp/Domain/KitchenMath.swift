import Foundation

struct ProductionPlan: Codable, Hashable, Identifiable {
    var id: UUID
    var title: String
    var serviceDate: Date
    var recipe: DoughRecipe
    var ballCount: Int
    var maturationHours: Double

    init(
        id: UUID = UUID(),
        title: String,
        serviceDate: Date,
        recipe: DoughRecipe,
        ballCount: Int,
        maturationHours: Double
    ) {
        self.id = id
        self.title = title
        self.serviceDate = serviceDate
        self.recipe = recipe
        self.ballCount = ballCount
        self.maturationHours = maturationHours
    }

    var mixAt: Date { serviceDate.addingTimeInterval(-maturationHours * 3600) }
    var fridgeAt: Date { mixAt.addingTimeInterval(3 * 3600) }
    var ballAt: Date {
        if recipe.workflow == .ballThenCold {
            return mixAt.addingTimeInterval(2.5 * 3600)
        }
        return serviceDate.addingTimeInterval(-3 * 3600)
    }
}

struct PullItem: Identifiable, Hashable {
    var id: String
    var name: String
    var grams: Double
}

enum PullListMath {
    static func consolidate(recipes: [DoughRecipe]) -> [PullItem] {
        var totals: [String: Double] = [:]
        for recipe in recipes {
            let scaled = DoughMath.scale(recipe)
            for stage in scaled.stages {
                for item in stage.ingredients where item.id != "preferment" && item.id != "final-pref" {
                    totals[item.name, default: 0] += item.grams
                }
            }
        }
        return totals.keys.sorted().map { PullItem(id: $0, name: $0, grams: totals[$0] ?? 0) }
    }
}

enum BatchRescue {
    struct Advice: Equatable {
        var summary: String
        var shiftHours: Double
        var fridgeHint: String
    }

    static func advise(batch: DoughBatch, kitchenTempC: Double, serviceShiftHours: Double) -> Advice {
        var shift = serviceShiftHours
        var notes: [String] = []
        if kitchenTempC >= 26 {
            shift -= 0.5
            notes.append("Kuchnia jest ciepła (\(Int(kitchenTempC))°C): skróć ciepło i wcześniej daj ciasto do chłodniejszej lodówki.")
        } else if kitchenTempC <= 18 {
            shift += 0.75
            notes.append("Kuchnia jest chłodna (\(Int(kitchenTempC))°C): daj kulom więcej czasu przed wypiekiem.")
        }
        if serviceShiftHours < 0 {
            notes.append("Serwis jest wcześniej: przyspiesz kulkowanie i ogrzewanie o \(TimeFormat.duration(abs(serviceShiftHours) * 3600)).")
        } else if serviceShiftHours > 0 {
            notes.append("Serwis jest później: wydłuż chłodzenie i przesuń wyjęcie kul.")
        }
        if notes.isEmpty {
            notes.append("Warunki są stabilne. Zostaw harmonogram i oceń kule w rękach.")
        }
        return Advice(summary: notes.joined(separator: " "), shiftHours: shift, fridgeHint: kitchenTempC >= 26 ? "Obniż lodówkę bliżej 3°C." : "Zostaw lodówkę w zakresie 3–5°C.")
    }

    static func apply(steps: [GuideStep], shiftHours: Double) -> [GuideStep] {
        steps.map { step in
            var copy = step
            if copy.completedAt == nil {
                copy.scheduledAt = copy.scheduledAt.addingTimeInterval(shiftHours * 3600)
            }
            return copy
        }
    }
}

enum TrayMath {
    static func boxes(for recipe: DoughRecipe, ballsPerBox: Int = 6) -> [DoughBox] {
        let flour = recipe.flourBlend.first?.name ?? recipe.style.polishName
        var remaining = recipe.ballCount
        var boxes: [DoughBox] = []
        var number = 1
        while remaining > 0 {
            let count = min(ballsPerBox, remaining)
            boxes.append(DoughBox(number: number, flourLabel: flour, hours: recipe.targetFermentationHours, ballCount: count))
            remaining -= count
            number += 1
        }
        return boxes
    }
}

struct TemperingPlan: Equatable {
    var pullAt: Date
    var temperHours: Double
    var targetDoughC: Double
    var note: String
}

enum TemperingMath {
    /// Pull time so balls reach 18–20°C before service without tearing or overproofing.
    static func plan(
        serviceStart: Date,
        kitchenC: Double,
        fridgeC: Double,
        ballWeightGrams: Double,
        targetDoughC: Double = 19
    ) -> TemperingPlan {
        let delta = max(targetDoughC - fridgeC, 1)
        let ambientBoost = max(kitchenC - 16, 2)
        let weightFactor = max(ballWeightGrams, 120) / 270
        let rate = max(1.6, ambientBoost * 0.28) / weightFactor
        var hours = delta / rate
        hours = min(max(hours, 1.0), 4.5)
        if kitchenC >= 28 { hours = min(hours, 2.2) }
        if kitchenC <= 19 { hours = max(hours, 2.4) }
        let pullAt = serviceStart.addingTimeInterval(-hours * 3600)
        let note = "Wyjmij kuwety o \(TimeFormat.clock.string(from: pullAt)), żeby kule doszły do \(Int(targetDoughC))°C na serwis \(TimeFormat.clock.string(from: serviceStart))."
        return TemperingPlan(pullAt: pullAt, temperHours: hours, targetDoughC: targetDoughC, note: note)
    }
}

struct RecipeAdjustment: Equatable {
    var hydrationDelta: Double
    var yeastFactor: Double
    var hoursDelta: Double
    var summary: String

    func apply(to recipe: DoughRecipe) -> DoughRecipe {
        var copy = recipe
        copy.hydrationPercent = min(max(copy.hydrationPercent + hydrationDelta, 50), 90)
        if !copy.leaveningKind.isPreferment {
            copy.leaveningPercent = max(copy.leaveningPercent * yeastFactor, 0.02)
        }
        copy.targetFermentationHours = FermentationDuration.clamp(copy.targetFermentationHours + hoursDelta)
        return copy
    }
}

enum ShiftAdjustment {
    static func suggestion(for outcome: ShiftOutcome) -> RecipeAdjustment {
        switch outcome {
        case .hardRim:
            return RecipeAdjustment(hydrationDelta: 2, yeastFactor: 1.0, hoursDelta: 0, summary: "Następna podobna partia: +2% hydracji, rant powinien być bardziej podatny.")
        case .slightlyOver:
            return RecipeAdjustment(hydrationDelta: 0, yeastFactor: 0.85, hoursDelta: -4, summary: "Następna podobna partia: −15% drożdży i −4 h fermentacji.")
        case .underproofed:
            return RecipeAdjustment(hydrationDelta: 0, yeastFactor: 1.15, hoursDelta: 4, summary: "Następna podobna partia: +15% drożdży i +4 h fermentacji.")
        case .perfect:
            return RecipeAdjustment(hydrationDelta: 0, yeastFactor: 1.0, hoursDelta: 0, summary: "Partia wyszła świetnie. Zostaw recepturę bez zmian.")
        }
    }
}

struct MixerLoad: Identifiable, Equatable {
    var id: Int
    var doughGrams: Double
    var flourGrams: Double
    var ingredients: [ScaledIngredient]
}

enum MixerSplitMath {
    static let minimumDoughKg = 15.0
    static let maximumDoughKg = 32.0
    static let maximumFlourKg = 20.0
    static let bowlCapacityLitres = 50.0
    static let spiralRPM = [120, 240]
    static let bowlRPM = [15, 30]

    static func split(recipe: DoughRecipe, capacityKg: Double = maximumDoughKg) -> [MixerLoad] {
        let scaled = DoughMath.scale(recipe)
        let doughCapacity = min(max(capacityKg, minimumDoughKg), maximumDoughKg) * 1000
        let flourCapacity = maximumFlourKg * 1000
        let doughLoads = Int(ceil(scaled.totalDoughGrams / doughCapacity))
        let flourLoads = Int(ceil(scaled.totalFlourGrams / flourCapacity))
        let loadCount = max(max(doughLoads, flourLoads), 1)
        let divisor = Double(loadCount)

        return (1...loadCount).map { index in
            MixerLoad(
                id: index,
                doughGrams: scaled.totalDoughGrams / divisor,
                flourGrams: scaled.totalFlourGrams / divisor,
                ingredients: scaled.ingredients.map { item in
                    var copy = item
                    copy.grams = item.grams / divisor
                    return copy
                }
            )
        }
    }
}

enum OvenHints {
    static func hints(profile: OvenProfile, recipe: DoughRecipe) -> [String] {
        var notes: [String] = []
        if profile.topC >= 420 {
            notes.append("Wysoka góra \(Int(profile.topC))°C: trzymaj hydrację około \(TimeFormat.percent(recipe.hydrationPercent)), cukier na 0% i nie przedłużaj wypieku ponad \(profile.bakeSeconds) s.")
        } else {
            notes.append("\(profile.kind.polishName) \(Int(profile.topC))°C góra / \(Int(profile.bottomC))°C dół: wydłuż wypiek i rozważ +0,5% cukru lub słodu dla koloru.")
        }
        if profile.bottomC >= 340 && recipe.hydrationPercent < 62 {
            notes.append("Gorący spód i niższa hydracja mogą przypalić dno — podnieś hydrację o 1–2% albo zejdź ze spodem o 10–20°C.")
        }
        if recipe.sugarPercent < 0.2 && profile.topC < 380 {
            notes.append("Przy niższej temperaturze dodaj 0,3–0,8% cukru lub słodu, żeby rant złapał kolor.")
        }
        if profile.bakeSeconds < 90 && recipe.ballWeightGrams > 280 {
            notes.append("Cięższe kule przy krótkim wypieku zostaną blade w środku — wydłuż czas albo zmniejsz wagę kuli.")
        }
        return notes
    }
}

enum FoodCostMath {
    static func batchCost(recipe: DoughRecipe, flourPrice: Double, waterPrice: Double = 0.01, saltPrice: Double = 2, yeastPrice: Double = 20, oilPrice: Double = 25) -> Double {
        let scaled = DoughMath.scale(recipe)
        let flourKg = scaled.totalFlourGrams / 1000
        let waterKg = scaled.totalWaterGrams / 1000
        return flourKg * flourPrice
            + waterKg * waterPrice
            + (scaled.saltGrams / 1000) * saltPrice
            + (scaled.yeastGrams / 1000) * yeastPrice
            + (scaled.oilGrams / 1000) * oilPrice
    }

    static func ballCost(recipe: DoughRecipe, flourPrice: Double) -> Double {
        batchCost(recipe: recipe, flourPrice: flourPrice) / Double(max(recipe.ballCount, 1))
    }
}
