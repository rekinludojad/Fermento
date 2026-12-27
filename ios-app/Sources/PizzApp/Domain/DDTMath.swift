import Foundation

struct DDTInput: Equatable {
    var targetDoughC: Double
    var roomC: Double
    var flourC: Double
    var mixer: MixerKind
    var prefermentC: Double?
    var waterGrams: Double
    var coldWaterC: Double
    var iceC: Double

    init(
        targetDoughC: Double = 24,
        roomC: Double = 22,
        flourC: Double = 20,
        mixer: MixerKind = .hand,
        prefermentC: Double? = nil,
        waterGrams: Double = 600,
        coldWaterC: Double = 8,
        iceC: Double = 0
    ) {
        self.targetDoughC = targetDoughC
        self.roomC = roomC
        self.flourC = flourC
        self.mixer = mixer
        self.prefermentC = prefermentC
        self.waterGrams = waterGrams
        self.coldWaterC = coldWaterC
        self.iceC = iceC
    }
}

struct DDTResult: Equatable {
    var requiredWaterC: Double
    var frictionC: Double
    var iceGrams: Double
    var coldWaterGrams: Double
    var needsIce: Bool
    var note: String
}

enum DDTMath {
    /// Classic baker DDT: water temp = (target × factors) − room − flour [− preferment] − friction.
    static func calculate(_ input: DDTInput) -> DDTResult {
        let friction = input.mixer.frictionC
        let factors = input.prefermentC == nil ? 3.0 : 4.0
        var sum = input.roomC + input.flourC + friction
        if let prefermentC = input.prefermentC {
            sum += prefermentC
        }
        let required = (input.targetDoughC * factors) - sum
        let water = max(input.waterGrams, 0)

        if required >= input.coldWaterC {
            return DDTResult(
                requiredWaterC: required,
                frictionC: friction,
                iceGrams: 0,
                coldWaterGrams: water,
                needsIce: false,
                note: required < 4
                    ? "Woda wyszła poniżej 4°C. Użyj wody z lodem i schłodź mąkę."
                    : "Użyj wody o temperaturze \(format(required)). Lód nie jest potrzebny."
            )
        }

        let span = max(input.coldWaterC - input.iceC, 0.1)
        let iceFraction = min(max((input.coldWaterC - required) / span, 0), 1)
        let ice = water * iceFraction
        let cold = water - ice
        let note: String
        if required < 4 {
            note = "Woda wyszła poniżej 4°C. Użyj wody z lodem i schłodź mąkę, inaczej ciasto wyjdzie za ciepłe."
        } else if required < input.iceC {
            note = "Nawet sam lód może nie wystarczyć. Schłodź mąkę albo obniż tarcie miksera."
        } else {
            note = "Woda musi być zimniejsza niż kran. Zmieszaj lód z zimną wodą, żeby trafić w \(format(required))."
        }
        return DDTResult(
            requiredWaterC: required,
            frictionC: friction,
            iceGrams: ice,
            coldWaterGrams: cold,
            needsIce: true,
            note: note
        )
    }

    static func format(_ value: Double) -> String {
        PolishFormat.celsius(value)
    }

    static func waterHint(_ waterC: Double) -> String? {
        if waterC > 28 {
            return "Woda wyszła ciepła, powyżej 28°C. Schłodź ją albo mąkę, inaczej ciasto wyjdzie za ciepłe i przyspieszy."
        }
        if waterC < 12 {
            return "Woda wyszła zimna, poniżej 12°C. To pomaga w ciepłej kuchni albo przy długim miesieniu w dzieży."
        }
        return nil
    }

    static let defaultRoomC = 22.0
    static let defaultFlourC = 20.0
    static let defaultPrefermentC = 24.0
}

enum StepIngredients {
    static func lines(for step: GuideStep, recipe: DoughRecipe) -> [ScaledIngredient] {
        let scaled = DoughMath.scale(recipe)
        switch step.kind {
        case .mixPreferment:
            return scaled.stages.first?.ingredients ?? []
        case .autolyse:
            if recipe.usesBuiltPreferment {
                return scaled.stages.last?.ingredients.filter { $0.name != "Sól" && $0.name != "Oliwa" && $0.name != recipe.prefermentStyle.polishName } ?? []
            }
            return scaled.ingredients.filter { $0.id != "salt" && $0.id != "oil" && $0.id != "yeast" && $0.id != "preferment" && $0.id != "sugar" }
        case .addLeaven:
            if recipe.usesBuiltPreferment {
                return scaled.stages.last?.ingredients.filter { $0.id == "final-pref" } ?? []
            }
            return scaled.ingredients.filter { $0.id == "yeast" || $0.id == "preferment" }
        case .addSalt:
            return [ScaledIngredient(id: "salt", name: "Sól", grams: scaled.saltGrams, bakerPercent: recipe.saltPercent)]
        case .addOil:
            return scaled.oilGrams > 0.01 ? [ScaledIngredient(id: "oil", name: "Oliwa", grams: scaled.oilGrams, bakerPercent: recipe.oilPercent)] : []
        default:
            return []
        }
    }
}
