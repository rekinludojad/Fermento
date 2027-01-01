import Foundation

enum CurveKind: String, Codable, Hashable {
    case recorded
    case forecast
}

struct FermentationPoint: Identifiable, Hashable {
    var id: UUID
    var date: Date
    var progress: Double
    var temperatureC: Double
    var kind: CurveKind

    init(id: UUID = UUID(), date: Date, progress: Double, temperatureC: Double, kind: CurveKind) {
        self.id = id
        self.date = date
        self.progress = progress
        self.temperatureC = temperatureC
        self.kind = kind
    }
}

struct FermentationForecast: Hashable {
    var points: [FermentationPoint]
    var currentProgress: Double
    var peakDate: Date
    var readyWindowStart: Date
    var readyWindowEnd: Date
    var note: String
}

struct FermentationWhatIf: Equatable, Hashable {
    var fridgeC: Double
    var kitchenC: Double
    var bakeShiftHours: Double

    static let baseline = FermentationWhatIf(fridgeC: 4, kitchenC: 22, bakeShiftHours: 0)

    var isActive: Bool {
        abs(fridgeC - 4) > 0.05 || abs(kitchenC - 22) > 0.05 || abs(bakeShiftHours) > 0.05
    }
}

enum FermentationStatus: String, Equatable, Hashable {
    case under
    case ideal
    case over

    var polishName: String {
        switch self {
        case .under: return "niedofermentowane"
        case .ideal: return "okno idealne"
        case .over: return "ryzyko przefermentowania"
        }
    }
}

struct FermentationInspection: Equatable, Hashable {
    var date: Date
    var progress: Double
    var phase: String
    var doughC: Double
    var ambientC: Double
    var status: FermentationStatus
}

struct FermentationMilestone: Identifiable, Hashable {
    var id: String
    var title: String
    var date: Date
    var progress: Double
}

struct FermentationCurveAnalysis: Equatable, Hashable {
    var status: FermentationStatus
    var peakDate: Date
    var bakeDate: Date
    var peakVsBakeHours: Double
    var progressAtBake: Double
    var flourEnduranceHours: Double
    var flourWarning: String?
    var recommendation: String
    var summary: String
}

struct WhatIfComparison: Equatable, Hashable {
    var baseline: FermentationForecast
    var scenario: FermentationForecast
    var peakDeltaHours: Double
    var windowStartDeltaHours: Double
    var windowEndDeltaHours: Double
}

enum FermentationDuration {
    static let minimumHours = 4.0
    static let maximumHours = 168.0
    static let presets: [Double] = [24, 48, 72, 96, 120]

    static func clamp(_ hours: Double) -> Double {
        min(max(hours, minimumHours), maximumHours)
    }

    static func presetLabel(_ hours: Double) -> String {
        if hours >= 120 {
            return "\(Int(hours)) h · \(Int(hours / 24)) dni"
        }
        return "\(Int(hours)) h"
    }

    static func dayLabel(for date: Date, start: Date, calendar: Calendar = .current) -> String {
        let startDay = calendar.startOfDay(for: start)
        let day = calendar.dateComponents([.day], from: startDay, to: calendar.startOfDay(for: date)).day ?? 0
        return "Dzień \(max(day, 0) + 1)"
    }
}

enum FermentationModel {
    static let estimateNote = "Prognoza jest szacunkiem na podstawie temperatury, dawki zaczynu, hydracji, soli i siły mąki. Nie zastępuje oceny ciasta w rękach."

    static func forecast(batch: DoughBatch, now: Date = Date()) -> FermentationForecast {
        forecast(batch: batch, scenario: nil, now: now)
    }

    static func forecast(batch: DoughBatch, scenario: FermentationWhatIf?, now: Date = Date()) -> FermentationForecast {
        let recipe = batch.recipe
        let target = readinessTarget(for: recipe)
        var points: [FermentationPoint] = []
        var progress = 0.0
        var cursor = batch.startedAt

        let observedSegments = recordedSegments(batch: batch, now: now, scenario: scenario)
        for segment in observedSegments {
            let hours = max(segment.end.timeIntervalSince(segment.start) / 3600, 0)
            let rate = hourlyRate(recipe: recipe, temperatureC: segment.temperatureC)
            let startProgress = progress
            progress += hours * rate / target
            points.append(FermentationPoint(date: segment.start, progress: startProgress, temperatureC: segment.temperatureC, kind: segment.kind))
            points.append(FermentationPoint(date: segment.end, progress: progress, temperatureC: segment.temperatureC, kind: segment.kind))
            cursor = segment.end
        }

        if observedSegments.isEmpty {
            let startTemperature = plannedTemperature(batch: batch, at: batch.startedAt, scenario: nil)
            points.append(FermentationPoint(date: batch.startedAt, progress: 0, temperatureC: startTemperature, kind: .forecast))
            cursor = batch.startedAt
        }

        let currentProgress = min(max(progress, 0), 1.4)
        var forecastProgress = progress
        var forecastCursor = max(cursor, now)
        let bakeShift = (scenario?.bakeShiftHours ?? 0) * 3600
        let horizon = batch.readyDate.addingTimeInterval(8 * 3600 + bakeShift)
        let step: TimeInterval = 30 * 60

        while forecastCursor < horizon && forecastProgress < 1.25 {
            let temp = plannedTemperature(batch: batch, at: forecastCursor, scenario: scenario)
            let rate = hourlyRate(recipe: recipe, temperatureC: temp)
            forecastProgress += (step / 3600) * rate / target
            forecastCursor = forecastCursor.addingTimeInterval(step)
            points.append(FermentationPoint(date: forecastCursor, progress: forecastProgress, temperatureC: temp, kind: .forecast))
        }

        let bakeDate = batch.readyDate.addingTimeInterval(bakeShift)
        let peak = date(when: 1.0, points: points) ?? bakeDate
        let windowStart = date(when: 0.90, points: points) ?? peak.addingTimeInterval(-2 * 3600)
        let windowEnd = date(when: 1.12, points: points) ?? peak.addingTimeInterval(3 * 3600)

        return FermentationForecast(
            points: points,
            currentProgress: currentProgress,
            peakDate: peak,
            readyWindowStart: windowStart,
            readyWindowEnd: windowEnd,
            note: estimateNote
        )
    }

    static func compare(batch: DoughBatch, scenario: FermentationWhatIf, now: Date = Date()) -> WhatIfComparison {
        let baseline = forecast(batch: batch, now: now)
        let changed = forecast(batch: batch, scenario: scenario, now: now)
        return WhatIfComparison(
            baseline: baseline,
            scenario: changed,
            peakDeltaHours: changed.peakDate.timeIntervalSince(baseline.peakDate) / 3600,
            windowStartDeltaHours: changed.readyWindowStart.timeIntervalSince(baseline.readyWindowStart) / 3600,
            windowEndDeltaHours: changed.readyWindowEnd.timeIntervalSince(baseline.readyWindowEnd) / 3600
        )
    }

    static func inspect(batch: DoughBatch, forecast: FermentationForecast, at date: Date) -> FermentationInspection {
        let sample = sample(forecast: forecast, at: date)
        let dough = sample?.temperatureC ?? plannedTemperature(batch: batch, at: date, scenario: nil)
        let ambient = ambientTemperature(batch: batch, at: date, doughC: dough)
        return FermentationInspection(
            date: date,
            progress: sample?.progress ?? forecast.currentProgress,
            phase: phaseName(batch: batch, at: date),
            doughC: dough,
            ambientC: ambient,
            status: status(for: sample?.progress ?? forecast.currentProgress)
        )
    }

    static func milestones(batch: DoughBatch, forecast: FermentationForecast) -> [FermentationMilestone] {
        let items: [(String, String, Date?)] = [
            ("mix", "Wyrabianie", batch.startedAt),
            ("fridge", "Lodówka", GuidedSchedule.fridgeStep(in: batch.steps)?.scheduledAt),
            ("ball", "Kulkowanie", GuidedSchedule.ballingStep(in: batch.steps)?.scheduledAt),
            ("temper", "Wyjęcie", GuidedSchedule.temperStep(in: batch.steps)?.scheduledAt),
            ("bake", "Wypiek", batch.steps.last?.scheduledAt)
        ]
        return items.compactMap { id, title, date in
            guard let date else { return nil }
            let progress = sample(forecast: forecast, at: date)?.progress ?? 0
            return FermentationMilestone(id: id, title: title, date: date, progress: progress)
        }
    }

    static func analyze(batch: DoughBatch, forecast: FermentationForecast, scenario: FermentationWhatIf? = nil) -> FermentationCurveAnalysis {
        let bakeShift = (scenario?.bakeShiftHours ?? 0) * 3600
        let bakeDate = batch.readyDate.addingTimeInterval(bakeShift)
        let progressAtBake = sample(forecast: forecast, at: bakeDate)?.progress ?? forecast.currentProgress
        let peakVsBake = forecast.peakDate.timeIntervalSince(bakeDate) / 3600
        let status = status(for: progressAtBake)
        let fridgeC = scenario?.fridgeC ?? 4
        let endurance = flourEnduranceHours(w: batch.recipe.flourW, fridgeC: fridgeC)
        let hours = batch.recipe.targetFermentationHours
        var flourWarning: String?
        if hours > endurance + 4 {
            flourWarning = "Mąka W \(Int(batch.recipe.flourW.rounded())) utrzyma gluten około \(Int(endurance.rounded())) h przy \(Int(fridgeC.rounded()))°C. Przy \(Int(hours.rounded())) h jest ryzyko osłabienia siatki."
        }
        let recommendation: String
        switch status {
        case .under:
            let delay = max(-peakVsBake, 0.5)
            recommendation = "W planowanym wypieku ciasto będzie jeszcze niedofermentowane (\(Int((progressAtBake * 100).rounded()))%). Przesuń wypiek o około \(PolishFormat.decimal(delay, digits: 1)) h albo podnieś lodówkę o 1°C."
        case .ideal:
            recommendation = "Szczyt krzywej pokrywa się z planowanym wypiekiem. Zostaw lodówkę i wyjęcie bez zmian, potem oceń kule w rękach."
        case .over:
            recommendation = "W planowanym wypieku ciasto będzie już za oknem (\(Int((progressAtBake * 100).rounded()))%). Przyspiesz wypiek albo zejdź z lodówką o 1°C."
        }
        var summary = "Szczyt \(TimeFormat.dayClock.string(from: forecast.peakDate)), wypiek \(TimeFormat.dayClock.string(from: bakeDate)), różnica \(PolishFormat.signed(peakVsBake, digits: 1)) h. Status: \(status.polishName)."
        if let flourWarning {
            summary += " \(flourWarning)"
        }
        return FermentationCurveAnalysis(
            status: status,
            peakDate: forecast.peakDate,
            bakeDate: bakeDate,
            peakVsBakeHours: peakVsBake,
            progressAtBake: progressAtBake,
            flourEnduranceHours: endurance,
            flourWarning: flourWarning,
            recommendation: recommendation,
            summary: summary
        )
    }

    static func status(for progress: Double) -> FermentationStatus {
        if progress < 0.90 { return .under }
        if progress <= 1.12 { return .ideal }
        return .over
    }

    /// Cold-hold endurance. High-W flour at 2–5°C can carry 4–5+ days; weak flour cannot.
    static func flourEnduranceHours(w: Double, fridgeC: Double = 4) -> Double {
        let strength = min(max(w, 160), 420)
        let baseAtFourC = 40 + (strength - 200) * 0.80
        let coldBonus = pow(1.35, (4 - min(max(fridgeC, 2), 8)) / 3)
        return min(max(baseAtFourC * coldBonus, 20), 180)
    }

    static func suggestedLeaveningPercent(kind: LeaveningKind, hours: Double, fridgeC: Double = 4) -> Double {
        // The supplier's recommended 4% dosage is a product-specific standard.
        if kind == .molinoGrassi { return kind.defaultPercent }

        let duration = FermentationDuration.clamp(hours)
        let base48: Double
        switch kind {
        case .freshYeast: base48 = 0.12
        case .instantYeast: base48 = 0.04
        case .levain100: base48 = 18
        case .lievitoMadre: base48 = 12
        case .molinoGrassi: base48 = 4
        }
        let durationFactor = 48 / max(duration, 8)
        let coldFactor = pow(1.12, (4 - min(max(fridgeC, 2), 8)) / 2)
        let value = base48 * durationFactor * coldFactor
        if kind.isPreferment {
            return min(max(value, 6), 30)
        }
        return min(max(value, kind == .instantYeast ? 0.015 : 0.02), kind == .instantYeast ? 0.35 : 0.8)
    }

    static func sample(forecast: FermentationForecast, at date: Date) -> FermentationPoint? {
        let sorted = forecast.points.sorted { $0.date < $1.date }
        guard let first = sorted.first else { return nil }
        if date <= first.date { return first }
        if let last = sorted.last, date >= last.date { return last }
        for index in 1..<sorted.count {
            let a = sorted[index - 1]
            let b = sorted[index]
            if date >= a.date && date <= b.date {
                let span = b.date.timeIntervalSince(a.date)
                let t = span == 0 ? 0 : date.timeIntervalSince(a.date) / span
                return FermentationPoint(
                    date: date,
                    progress: a.progress + (b.progress - a.progress) * t,
                    temperatureC: a.temperatureC + (b.temperatureC - a.temperatureC) * t,
                    kind: b.kind
                )
            }
        }
        return sorted.last
    }

    static func hourlyRate(recipe: DoughRecipe, temperatureC: Double) -> Double {
        let q10 = q10(for: recipe.leaveningKind)
        let tempFactor = pow(q10, (temperatureC - 18) / 10)
        let doseFactor = doseActivity(recipe)
        let hydrationFactor = 0.85 + (recipe.hydrationPercent - 55) / 80
        let saltFactor = 2.8 / max(recipe.saltPercent, 1.6)
        let flourFactor = 280 / max(recipe.flourW, 180)
        return max(0.002, 0.085 * tempFactor * doseFactor * hydrationFactor * saltFactor * flourFactor)
    }

    static func q10(for kind: LeaveningKind) -> Double {
        switch kind {
        case .levain100, .lievitoMadre: return 2.1
        case .freshYeast, .instantYeast, .molinoGrassi: return 2.0
        }
    }

    static func activity(temperatureC: Double, q10: Double = 2.0) -> Double {
        pow(q10, (temperatureC - 18) / 10)
    }

    /// Large commercial doughs cool slowly in the fridge, so they keep fermenting longer.
    static func thermalMassDoseFactor(doughGrams: Double) -> Double {
        guard doughGrams > 5000 else { return 1 }
        let extra = min((doughGrams - 5000) / 25000, 1)
        return 1 - extra * 0.12
    }

    private static func doseActivity(_ recipe: DoughRecipe) -> Double {
        switch recipe.leaveningKind {
        case .freshYeast:
            return max(recipe.leaveningPercent, 0.02) / 0.20
        case .instantYeast:
            return max(recipe.leaveningPercent, 0.01) / 0.07
        case .levain100:
            return max(recipe.leaveningPercent, 4) / 18
        case .lievitoMadre:
            return max(recipe.leaveningPercent, 3) / 14
        case .molinoGrassi:
            return max(recipe.leaveningPercent, 0.1) / 0.7
        }
    }

    private static func readinessTarget(for recipe: DoughRecipe) -> Double {
        let hours = max(recipe.targetFermentationHours, 4)
        // Integrate a canonical 48 h cold workflow so "1.0" means ready for that recipe's plan.
        let mixHours = 2.2
        let temperHours = 2.0
        let coldHours = max(hours - mixHours - temperHours, 0)
        let mix = mixHours * hourlyRate(recipe: recipe, temperatureC: 22)
        let cold = coldHours * hourlyRate(recipe: recipe, temperatureC: 4)
        let temper = temperHours * hourlyRate(recipe: recipe, temperatureC: 20)
        return max(mix + cold + temper, 0.2)
    }

    private struct Segment {
        var start: Date
        var end: Date
        var temperatureC: Double
        var kind: CurveKind
    }

    /// Creates a continuous, non-overlapping history. Logged intervals use measured
    /// temperatures; unlogged gaps are split at planned fridge and tempering boundaries.
    private static func recordedSegments(batch: DoughBatch, now: Date, scenario: FermentationWhatIf?) -> [Segment] {
        var segments: [Segment] = []
        var cursor = batch.startedAt
        let observationEnd = max(now, batch.startedAt)
        let logs = batch.log.sorted { $0.startedAt < $1.startedAt }

        func appendForecastGap(to end: Date) {
            guard end > cursor else { return }

            var boundaries: [Date] = []
            if let fridge = GuidedSchedule.fridgeStep(in: batch.steps) {
                boundaries.append(fridge.scheduledAt)
            }
            if let temper = GuidedSchedule.temperStep(in: batch.steps) {
                boundaries.append(
                    temper.scheduledAt.addingTimeInterval((scenario?.bakeShiftHours ?? 0) * 3600)
                )
            }

            let interior = boundaries
                .filter { $0 > cursor && $0 < end }
                .sorted()
            let points = [cursor] + interior + [end]

            for (start, finish) in zip(points, points.dropFirst()) where finish > start {
                let midpoint = start.addingTimeInterval(finish.timeIntervalSince(start) / 2)
                let temperature = plannedTemperature(batch: batch, at: midpoint, scenario: scenario)
                segments.append(Segment(start: start, end: finish, temperatureC: temperature, kind: .forecast))
            }
            cursor = end
        }

        for entry in logs {
            let entryStart = max(entry.startedAt, batch.startedAt)
            guard entryStart < observationEnd else { continue }
            let rawEnd = entry.endedAt ?? now
            let entryEnd = min(max(rawEnd, entryStart), observationEnd)
            if entryStart > cursor {
                appendForecastGap(to: entryStart)
            }

            // Clip an overlapping entry to the previous interval's end, avoiding
            // counting the same fermentation hours twice.
            let start = max(entryStart, cursor)
            guard entryEnd > start else { continue }
            let temperature = entry.doughTemperatureC ?? entry.ambientTemperatureC ?? defaultTemp(for: entry.stage)
            segments.append(Segment(start: start, end: entryEnd, temperatureC: temperature, kind: .recorded))
            cursor = entryEnd
        }

        appendForecastGap(to: observationEnd)
        return segments
    }

    private static func defaultTemp(for stage: FermentationStage) -> Double {
        switch stage {
        case .mixing, .rest, .balling: return 22
        case .cooling: return 4
        case .tempering: return 20
        }
    }

    private static func plannedTemperature(batch: DoughBatch, at date: Date, scenario: FermentationWhatIf?) -> Double {
        let fridgeC = scenario?.fridgeC ?? 4
        let kitchenC = scenario?.kitchenC ?? 22
        let temperC = scenario == nil ? 20 : min(max((scenario?.kitchenC ?? 22) - 2, 16), 24)
        let shift = (scenario?.bakeShiftHours ?? 0) * 3600
        if let current = batch.currentStep, scenario == nil {
            switch current.kind {
            case .fridgeIn:
                if date >= current.scheduledAt { return fridgeC }
            case .temper, .bake:
                if date >= current.scheduledAt { return temperC }
            default:
                break
            }
        }
        if let fridge = GuidedSchedule.fridgeStep(in: batch.steps),
           let temper = GuidedSchedule.temperStep(in: batch.steps) {
            if date >= temper.scheduledAt.addingTimeInterval(shift) { return temperC }
            if date >= fridge.scheduledAt { return fridgeC }
        }
        return kitchenC
    }

    private static func ambientTemperature(batch: DoughBatch, at date: Date, doughC: Double) -> Double {
        if let entry = batch.log.last(where: { $0.startedAt <= date && ($0.endedAt ?? date) >= date }) {
            return entry.ambientTemperatureC ?? doughC
        }
        return doughC
    }

    private static func phaseName(batch: DoughBatch, at date: Date) -> String {
        if let step = batch.steps.last(where: { $0.scheduledAt <= date }) {
            return step.title
        }
        return "Wyrabianie"
    }

    private static func date(when threshold: Double, points: [FermentationPoint]) -> Date? {
        let sorted = points.sorted { $0.date < $1.date }
        for index in 1..<sorted.count {
            let a = sorted[index - 1]
            let b = sorted[index]
            if a.progress < threshold && b.progress >= threshold {
                let span = b.progress - a.progress
                let t = span == 0 ? 0 : (threshold - a.progress) / span
                return a.date.addingTimeInterval(b.date.timeIntervalSince(a.date) * t)
            }
        }
        return sorted.last(where: { $0.progress >= threshold })?.date
    }
}
