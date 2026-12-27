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
}

struct AdaptationInput: Equatable {
    var style: PizzaStyle
    var flourBlend: [FlourBlendItem]
    var hours: Double
    var roomC: Double
    var fridgeC: Double
    var flourC: Double
    var leavening: LeaveningKind
    var method: PrefermentStyle
    var mixer: MixerKind
    var coldWaterC: Double
}

struct AdaptationResult: Equatable {
    var effectiveW: Double
    var hydration: Double
    var hydrationMin: Double
    var hydrationMax: Double
    var salt: Double
    var oil: Double
    var sugar: Double
    var leaveningPercent: Double
    var workflow: FermentWorkflow
    var ddtTarget: Double
    var bulkHours: Double
    var fridgeHours: Double
    var temperHours: Double
    var scheduleNote: String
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
        let w = effectiveW(blend: input.flourBlend, extras: extras)
        let range = absorptionRange(blend: input.flourBlend, extras: extras, style: input.style)
        let styleBase = styleHydration(input.style)
        let wBoost = (w - 270) / 35
        var hydration = styleBase + wBoost
        hydration = min(max(hydration, range.min), range.max)
        hydration = (hydration * 2).rounded() / 2

        let salt = styleSalt(input.style)
        let oil = styleOil(input.style)
        let sugar = styleSugar(input.style)
        let workflow = recommendedWorkflow(style: input.style, hours: hours)
        let dose = yeastDose(
            kind: input.leavening,
            hours: hours,
            roomC: input.roomC,
            fridgeC: input.fridgeC,
            hydration: hydration,
            salt: salt,
            style: input.style,
            workflow: workflow
        )
        let ddt = ddtTarget(hours: hours, roomC: input.roomC)
        let split = scheduleSplit(hours: hours, workflow: workflow)
        return AdaptationResult(
            effectiveW: w,
            hydration: hydration,
            hydrationMin: range.min,
            hydrationMax: range.max,
            salt: salt,
            oil: oil,
            sugar: sugar,
            leaveningPercent: dose,
            workflow: workflow,
            ddtTarget: ddt,
            bulkHours: split.bulk,
            fridgeHours: split.fridge,
            temperHours: split.temper,
            scheduleNote: split.note
        )
    }

    static func apply(
        recommendation: AdaptationResult,
        to recipe: DoughRecipe,
        locks: FieldLocks
    ) -> DoughRecipe {
        var next = recipe
        if !locks.isManual(.flourW) { next.flourW = recommendation.effectiveW }
        if !locks.isManual(.hydration) { next.hydrationPercent = recommendation.hydration }
        if !locks.isManual(.salt) { next.saltPercent = recommendation.salt }
        if !locks.isManual(.oil) { next.oilPercent = recommendation.oil }
        if !locks.isManual(.sugar) { next.sugarPercent = recommendation.sugar }
        if !locks.isManual(.leavening) { next.leaveningPercent = recommendation.leaveningPercent }
        if !locks.isManual(.workflow) { next.workflow = recommendation.workflow }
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
        let duration = FermentationDuration.clamp(hours)
        let split = scheduleSplit(hours: duration, workflow: workflow)
        let roomRate = FermentationModel.activity(temperatureC: roomC)
        let fridgeRate = FermentationModel.activity(temperatureC: fridgeC)
        let activityHours = split.bulk * roomRate + split.fridge * fridgeRate + split.temper * roomRate
        let reference = 2.2 * FermentationModel.activity(temperatureC: 22)
            + 43.8 * FermentationModel.activity(temperatureC: 4)
            + 2.0 * FermentationModel.activity(temperatureC: 20)
        let base48: Double
        switch kind {
        case .freshYeast: base48 = 0.12
        case .instantYeast: base48 = 0.04
        case .levain100: base48 = 18
        case .lievitoMadre: base48 = 12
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
        if hours <= 8 { return .roomTemperature }
        switch style {
        case .teglia, .allaPala, .sfincione, .sicilian: return .bulkThenCold
        case .neapolitan, .roman: return .ballThenCold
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
        String(format: "%.1f", value)
    }
}

enum BakerPrecision {
    static func grams(_ value: Double, fine: Bool) -> String {
        if fine {
            return String(format: "%.1f g", value)
        }
        return String(format: "%.0f g", value.rounded())
    }
}
