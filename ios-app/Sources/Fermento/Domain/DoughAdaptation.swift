import Foundation

enum AdaptedField: String, CaseIterable, Hashable {
    case hydration
    case salt
    case oil
    case sugar
    case leavening
    case workflow
    case flourW
    case ddtTarget
    case method
    case ballWeight
}

enum OvenHeatBand: Equatable {
    case high
    case mid
    case low
}

struct AdaptationInput: Equatable {
    var style: PizzaStyle
    var flourBlend: [FlourBlendItem]
    var flourWOverride: Double? = nil
    var hydrationOverride: Double? = nil
    var saltOverride: Double? = nil
    var workflowOverride: FermentWorkflow? = nil
    var hours: Double
    var roomC: Double
    var fridgeC: Double
    var flourC: Double
    var leavening: LeaveningKind
    var method: PrefermentStyle
    var mixer: MixerKind
    var coldWaterC: Double
    var ovenKind: OvenKind = .electric
    var ovenTopC: Double = 450
    var ovenBottomC: Double = 350
    var crustGoal: CrustGoal = .stg
    var doughGrams: Double = 1620
}

struct AdaptationResult: Equatable {
    var effectiveW: Double
    var proteinPercent: Double?
    var hydration: Double
    var hydrationMin: Double
    var hydrationMax: Double
    var salt: Double
    var oil: Double
    var sugar: Double
    var leaveningPercent: Double
    var workflow: FermentWorkflow
    var method: PrefermentStyle
    var ballWeightGrams: Double
    var ddtTarget: Double
    var bulkHours: Double
    var fridgeHours: Double
    var temperHours: Double
    var scheduleNote: String
    var bakeAdvice: String
    var handlingCue: String
    var summary: String
}

struct FieldLocks: Equatable {
    var manual: Set<AdaptedField> = []

    func isManual(_ field: AdaptedField) -> Bool {
        manual.contains(field)
    }

    mutating func lock(_ field: AdaptedField) {
        manual.insert(field)
    }

    mutating func unlock(_ field: AdaptedField) {
        manual.remove(field)
    }

    mutating func unlockAll() {
        manual.removeAll()
    }
}

enum DoughAdaptation {
    static func effectiveW(blend: [FlourBlendItem], extras: [FlourRecord] = [], fallback: Double = 270) -> Double {
        let items = FlourBlend.normalized(blend)
        guard !items.isEmpty else { return fallback }
        var weighted = 0.0
        var total = 0.0
        for item in items {
            let w = FlourAtlas.flour(id: item.flourID, extras: extras)?.strengthW ?? fallback
            weighted += w * item.percent
            total += item.percent
        }
        return total > 0 ? weighted / total : fallback
    }

    static func effectiveProtein(blend: [FlourBlendItem], extras: [FlourRecord] = []) -> Double? {
        let items = FlourBlend.normalized(blend)
        var weighted = 0.0
        var total = 0.0
        for item in items {
            guard let protein = FlourAtlas.flour(id: item.flourID, extras: extras)?.proteinPercent else { continue }
            weighted += protein * item.percent
            total += item.percent
        }
        return total > 0 ? weighted / total : nil
    }

    static func heatBand(topC: Double, kind: OvenKind) -> OvenHeatBand {
        if topC >= 420 { return .high }
        if topC <= 320 || kind == .home { return .low }
        return .mid
    }

    static func wHydrationCap(effectiveW: Double, flourMax: Double) -> Double {
        min(flourMax, 60 + max(0, effectiveW - 240) * 0.12)
    }

    static func absorptionRange(blend: [FlourBlendItem], extras: [FlourRecord] = [], style: PizzaStyle) -> (min: Double, max: Double) {
        let items = FlourBlend.normalized(blend)
        var minH = 0.0
        var maxH = 0.0
        var total = 0.0
        for item in items {
            if let flour = FlourAtlas.flour(id: item.flourID, extras: extras) {
                minH += flour.hydrationMin * item.percent
                maxH += flour.hydrationMax * item.percent
                total += item.percent
            }
        }
        if total > 0 {
            return (minH / total, maxH / total)
        }
        let base = styleHydration(style)
        return (base - 4, base + 4)
    }

    static func recommend(_ input: AdaptationInput, extras: [FlourRecord] = []) -> AdaptationResult {
        let hours = FermentationDuration.clamp(input.hours)
        let goal = input.crustGoal
        let style = goal.pizzaStyle
        let w = input.flourWOverride.map { min(max($0, 160), 420) }
            ?? effectiveW(blend: input.flourBlend, extras: extras)
        let protein = effectiveProtein(blend: input.flourBlend, extras: extras)
        let range = absorptionRange(blend: input.flourBlend, extras: extras, style: style)
        let heat = heatBand(topC: input.ovenTopC, kind: input.ovenKind)
        let wCap = wHydrationCap(effectiveW: w, flourMax: range.max)
        var hydration = goalHydration(goal) + (w - 270) / 35
        if goal == .canotto {
            hydration += 4
            hydration = min(hydration, wCap)
        }
        switch heat {
        case .high:
            hydration += goal == .canotto ? 1.0 : 0.5
        case .mid:
            break
        case .low:
            hydration -= goal == .tonda || goal == .tegliaPala ? 1.0 : 1.5
        }
        hydration = min(max(hydration, range.min), range.max)
        if goal == .canotto {
            hydration = min(hydration, wCap)
        }
        hydration = (hydration * 2).rounded() / 2
        hydration = min(hydration, range.max)
        if goal == .canotto {
            hydration = min(hydration, wCap)
        }

        let salt = styleSalt(style)
        var oil = goalOil(goal)
        var sugar = goalSugar(goal)
        switch heat {
        case .high:
            sugar = 0
            if goal == .canotto || goal == .stg {
                oil = 0
            } else {
                oil = min(oil, 1.0)
            }
        case .mid:
            if input.ovenTopC < 380 {
                sugar = max(sugar, 0.3)
            }
        case .low:
            sugar = max(sugar, input.ovenKind == .home ? 0.6 : 0.4)
            oil = max(oil, goal == .canotto || goal == .stg ? 1.2 : oil + 0.5)
        }

        let workflow = recommendedWorkflow(goal: goal, hours: hours)
        let method = recommendedMethod(goal: goal, hours: hours, leavening: input.leavening, current: input.method)
        let ballWeight = recommendedBallWeight(goal)
        let dose = yeastDose(
            kind: input.leavening,
            hours: hours,
            roomC: input.roomC,
            fridgeC: input.fridgeC,
            hydration: input.hydrationOverride ?? hydration,
            salt: input.saltOverride ?? salt,
            style: style,
            workflow: input.workflowOverride ?? workflow
        )
        let adjustedDose: Double = {
            let raw = dose * (input.leavening == .molinoGrassi ? 1 : FermentationModel.thermalMassDoseFactor(doughGrams: input.doughGrams))
            if input.leavening.isPreferment {
                return (min(max(raw, 6), 32) * 10).rounded() / 10
            }
            let precision = input.leavening == .instantYeast ? 1000.0 : 100.0
            return (raw * precision).rounded() / precision
        }()
        let ddt = ddtTarget(hours: hours, roomC: input.roomC)
        let split = scheduleSplit(hours: hours, workflow: workflow)
        let bakeAdvice = bakeAdvice(input: input, heat: heat, hydration: hydration)
        let handling = handlingCue(goal: goal)
        let summary = chefSummary(
            input: input,
            hydration: hydration,
            oil: oil,
            sugar: sugar,
            method: method,
            ballWeight: ballWeight,
            w: w,
            heat: heat
        )
        return AdaptationResult(
            effectiveW: w,
            proteinPercent: protein,
            hydration: hydration,
            hydrationMin: range.min,
            hydrationMax: min(range.max, goal == .canotto ? wCap : range.max),
            salt: salt,
            oil: oil,
            sugar: sugar,
            leaveningPercent: adjustedDose,
            workflow: workflow,
            method: method,
            ballWeightGrams: ballWeight,
            ddtTarget: ddt,
            bulkHours: split.bulk,
            fridgeHours: split.fridge,
            temperHours: split.temper,
            scheduleNote: split.note,
            bakeAdvice: bakeAdvice,
            handlingCue: handling,
            summary: summary
        )
    }

    static func apply(
        recommendation: AdaptationResult,
        to recipe: DoughRecipe,
        locks: FieldLocks
    ) -> DoughRecipe {
        var next = recipe
        next.style = recipe.crustGoal.pizzaStyle
        if !locks.isManual(.flourW) { next.flourW = recommendation.effectiveW }
        if !locks.isManual(.hydration) { next.hydrationPercent = recommendation.hydration }
        if !locks.isManual(.salt) { next.saltPercent = recommendation.salt }
        if !locks.isManual(.oil) { next.oilPercent = recommendation.oil }
        if !locks.isManual(.sugar) { next.sugarPercent = recommendation.sugar }
        if !locks.isManual(.leavening) { next.leaveningPercent = recommendation.leaveningPercent }
        if !locks.isManual(.workflow) { next.workflow = recommendation.workflow }
        if !locks.isManual(.ballWeight) { next.ballWeightGrams = recommendation.ballWeightGrams }
        if !locks.isManual(.method), !recipe.leaveningKind.isPreferment, !recipe.usesMolinoGrassi {
            next.prefermentStyle = recommendation.method
            next.prefermentFlourPercent = recommendation.method.defaultFlourPercent
            next.prefermentHours = recommendation.method.defaultMaturationHours
        }
        return next
    }

    static func yeastDose(
        kind: LeaveningKind,
        hours: Double,
        roomC: Double,
        fridgeC: Double,
        hydration: Double,
        salt: Double,
        style: PizzaStyle,
        workflow: FermentWorkflow
    ) -> Double {
        // Molino Grassi's own product sheet specifies 4% of flour weight.
        // Keep that manufacturer dosage independent of the yeast-only model below.
        if kind == .molinoGrassi { return kind.defaultPercent }

        let duration = FermentationDuration.clamp(hours)
        let split = scheduleSplit(hours: duration, workflow: workflow)
        let q10 = FermentationModel.q10(for: kind)
        let roomRate = FermentationModel.activity(temperatureC: roomC, q10: q10)
        let fridgeRate = FermentationModel.activity(temperatureC: fridgeC, q10: q10)
        let activityHours = split.bulk * roomRate + split.fridge * fridgeRate + split.temper * roomRate
        let reference = 2.2 * FermentationModel.activity(temperatureC: 22, q10: q10)
            + 43.8 * FermentationModel.activity(temperatureC: 4, q10: q10)
            + 2.0 * FermentationModel.activity(temperatureC: 20, q10: q10)
        let base48: Double
        switch kind {
        case .freshYeast: base48 = 0.12
        case .instantYeast: base48 = 0.04
        case .levain100: base48 = 18
        case .lievitoMadre: base48 = 12
        case .molinoGrassi: base48 = 4
        }
        let hydrationFactor = 62 / max(hydration, 50)
        let saltFactor = salt / 2.8
        let styleFactor: Double
        switch style {
        case .teglia, .sicilian, .sfincione: styleFactor = 1.08
        case .roman, .allaPala: styleFactor = 0.96
        case .neapolitan: styleFactor = 1.0
        }
        let raw = base48 * (reference / max(activityHours, 0.4)) * hydrationFactor * saltFactor * styleFactor
        if kind.isPreferment {
            return (min(max(raw, 6), 32) * 10).rounded() / 10
        }
        let precision = kind == .instantYeast ? 1000.0 : 100.0
        let clamped = kind == .instantYeast ? min(max(raw, 0.015), 0.40) : min(max(raw, 0.02), 1.10)
        return (clamped * precision).rounded() / precision
    }

    private static func styleHydration(_ style: PizzaStyle) -> Double {
        switch style {
        case .neapolitan: return 62
        case .roman: return 70
        case .teglia: return 80
        case .allaPala: return 75
        case .sfincione: return 70
        case .sicilian: return 68
        }
    }

    private static func goalHydration(_ goal: CrustGoal) -> Double {
        switch goal {
        case .canotto: return 64
        case .stg: return 62
        case .tonda: return 70
        case .tegliaPala: return 78
        }
    }

    private static func goalOil(_ goal: CrustGoal) -> Double {
        switch goal {
        case .canotto, .stg: return 0
        case .tonda: return 2
        case .tegliaPala: return 3
        }
    }

    private static func goalSugar(_ goal: CrustGoal) -> Double {
        switch goal {
        case .canotto, .stg, .tonda: return 0
        case .tegliaPala: return 0
        }
    }

    private static func recommendedBallWeight(_ goal: CrustGoal) -> Double {
        switch goal {
        case .canotto: return 275
        case .stg: return 270
        case .tonda: return 180
        case .tegliaPala: return 800
        }
    }

    private static func recommendedMethod(
        goal: CrustGoal,
        hours: Double,
        leavening: LeaveningKind,
        current: PrefermentStyle
    ) -> PrefermentStyle {
        if leavening.isPreferment || leavening == .molinoGrassi { return .direct }
        switch goal {
        case .canotto:
            if hours >= 24 { return .biga }
            if hours >= 12 { return .poolish }
            return .direct
        case .stg:
            return hours >= 48 ? .poolish : .direct
        case .tonda:
            return hours >= 24 ? .poolish : .direct
        case .tegliaPala:
            return hours >= 24 ? .biga : .direct
        }
    }

    private static func handlingCue(goal: CrustGoal) -> String {
        switch goal {
        case .canotto:
            return "Kulkuj delikatnie, zostaw gaz w rancie i nie odgazowuj krawędzi przy formowaniu."
        case .stg:
            return "Napnij kulę równo, rant zostaw pełny, środek rozciągnij cienko."
        case .tonda:
            return "Rozwałkuj albo rozciągnij cienko, rant trzymaj niski i chrupiący."
        case .tegliaPala:
            return "Rozłóż ciasto w blasze na oliwie, bez wałka, z kilkoma spokojnymi składaniami."
        }
    }

    private static func bakeAdvice(input: AdaptationInput, heat: OvenHeatBand, hydration: Double) -> String {
        let top = Int(input.ovenTopC.rounded())
        let bottom = Int(input.ovenBottomC.rounded())
        switch heat {
        case .high:
            return "Góra \(top)°C i dół \(bottom)°C: szybki wypiek radiacyjny. Cukier zostaje na 0%, żeby rant nie spalił się, a hydracja \(TimeFormat.percent(hydration)) daje parę i skok w piecu."
        case .mid:
            return "Piec \(top)/\(bottom)°C: pilnuj koloru rantu i nie skracaj wypieku, aż spód złapie równomierny rumieniec."
        case .low:
            return "Niższa temperatura \(top)/\(bottom)°C: odrobina oliwy i słodu pomaga w kolorze, a nieco niższa hydracja daje chrupkość w dłuższym wypieku."
        }
    }

    private static func chefSummary(
        input: AdaptationInput,
        hydration: Double,
        oil: Double,
        sugar: Double,
        method: PrefermentStyle,
        ballWeight: Double,
        w: Double,
        heat: OvenHeatBand
    ) -> String {
        let oven = "\(input.ovenKind.polishName) \(Int(input.ovenTopC.rounded()))°C góra / \(Int(input.ovenBottomC.rounded()))°C dół"
        let blend = FlourBlend.normalized(input.flourBlend).map(\.name).joined(separator: " + ")
        let first = "\(oven) i \(input.crustGoal.polishName.lowercased()) na mieszance \(blend) (W \(Int(w.rounded()))): hydracja \(TimeFormat.percent(hydration)), bo tyle uniesie ta mąka przy tym wypieku."
        let extras: String
        switch heat {
        case .high:
            extras = "Cukier \(TimeFormat.percent(sugar)) i oliwa \(TimeFormat.percent(oil)), metoda \(method.polishName.lowercased()), kule \(Int(ballWeight.rounded())) g — szybka radiacja nie potrzebuje słodu."
        case .low:
            extras = "Przy chłodniejszym piecu cukier \(TimeFormat.percent(sugar)) i oliwa \(TimeFormat.percent(oil)) budują kolor i chrupkość, metoda \(method.polishName.lowercased()), kule \(Int(ballWeight.rounded())) g."
        case .mid:
            extras = "Oliwa \(TimeFormat.percent(oil)), cukier \(TimeFormat.percent(sugar)), metoda \(method.polishName.lowercased()), kule \(Int(ballWeight.rounded())) g."
        }
        return first + " " + extras
    }

    private static func styleSalt(_ style: PizzaStyle) -> Double {
        switch style {
        case .neapolitan: return 2.8
        case .roman, .allaPala: return 2.5
        case .teglia: return 2.6
        case .sfincione: return 2.2
        case .sicilian: return 2.3
        }
    }

    private static func styleOil(_ style: PizzaStyle) -> Double {
        switch style {
        case .neapolitan: return 0
        case .roman: return 2
        case .teglia: return 3
        case .allaPala: return 2.5
        case .sfincione: return 4
        case .sicilian: return 3.5
        }
    }

    private static func styleSugar(_ style: PizzaStyle) -> Double {
        switch style {
        case .sfincione: return 1
        case .sicilian: return 0.5
        default: return 0
        }
    }

    private static func recommendedWorkflow(style: PizzaStyle, hours: Double) -> FermentWorkflow {
        recommendedWorkflow(goal: CrustGoal.from(style: style), hours: hours)
    }

    private static func recommendedWorkflow(goal: CrustGoal, hours: Double) -> FermentWorkflow {
        if hours <= 8 { return .roomTemperature }
        switch goal {
        case .tegliaPala: return .bulkThenCold
        case .canotto, .stg, .tonda: return hours >= 48 ? .ballThenCold : .ballThenCold
        }
    }

    private static func ddtTarget(hours: Double, roomC: Double) -> Double {
        if hours <= 8 { return min(max(roomC + 1, 25), 27) }
        if hours >= 96 { return 23 }
        return 24
    }

    private static func scheduleSplit(hours: Double, workflow: FermentWorkflow) -> (bulk: Double, fridge: Double, temper: Double, note: String) {
        let temper = hours <= 8 ? 0.6 : 2.0
        let bulk = hours <= 8 ? max(hours - temper, 1.5) : 2.5
        switch workflow {
        case .roomTemperature:
            return (bulk, 0, temper, "Całość w temperaturze kuchni: bulk \(fmt(bulk)) h, potem kulkowanie i \(fmt(temper)) h ogrzewania.")
        case .ballThenCold:
            let fridge = max(hours - bulk - temper, 0)
            return (bulk, fridge, temper, "Bulk \(fmt(bulk)) h, lodówka \(fmt(fridge)) h, ogrzewanie \(fmt(temper)) h.")
        case .bulkThenCold:
            let fridge = max(hours - bulk - temper - 1, 0)
            return (bulk, fridge, temper, "Bulk \(fmt(bulk)) h, lodówka \(fmt(fridge)) h, kulkowanie po chłodzie, ogrzewanie \(fmt(temper)) h.")
        }
    }

    private static func fmt(_ value: Double) -> String {
        PolishFormat.decimal(value, digits: 1)
    }
}

enum BakerPrecision {
    static func grams(_ value: Double, fine: Bool) -> String {
        if fine {
            return PolishFormat.decimal(value, digits: 1) + " g"
        }
        if value >= 10_000 {
            return PolishFormat.decimal(value / 1000, digits: 2) + " kg"
        }
        return String(format: "%.0f g", value.rounded())
    }
}
