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

enum FermentationModel {
    static let estimateNote = "Prognoza jest szacunkiem na podstawie temperatury, dawki zaczynu, hydracji, soli i siły mąki. Nie zastępuje oceny ciasta w rękach."

    static func forecast(batch: DoughBatch, now: Date = Date()) -> FermentationForecast {
        let recipe = batch.recipe
        let target = readinessTarget(for: recipe)
        var points: [FermentationPoint] = []
        var progress = 0.0
        var cursor = batch.startedAt

        let recorded = recordedSegments(batch: batch, now: now)
        for segment in recorded {
            let hours = max(segment.end.timeIntervalSince(segment.start) / 3600, 0)
            let rate = hourlyRate(recipe: recipe, temperatureC: segment.temperatureC)
            let startProgress = progress
            progress += hours * rate / target
            points.append(FermentationPoint(date: segment.start, progress: startProgress, temperatureC: segment.temperatureC, kind: .recorded))
            points.append(FermentationPoint(date: segment.end, progress: progress, temperatureC: segment.temperatureC, kind: .recorded))
            cursor = segment.end
        }

        if recorded.isEmpty {
            points.append(FermentationPoint(date: batch.startedAt, progress: 0, temperatureC: 22, kind: .forecast))
            cursor = batch.startedAt
        }

        let currentProgress = min(max(progress, 0), 1.4)
        var forecastProgress = progress
        var forecastCursor = max(cursor, now)
        let horizon = batch.readyDate.addingTimeInterval(8 * 3600)
        let step: TimeInterval = 30 * 60

        while forecastCursor < horizon && forecastProgress < 1.25 {
            let temp = plannedTemperature(batch: batch, at: forecastCursor)
            let rate = hourlyRate(recipe: recipe, temperatureC: temp)
            forecastProgress += (step / 3600) * rate / target
            forecastCursor = forecastCursor.addingTimeInterval(step)
            points.append(FermentationPoint(date: forecastCursor, progress: forecastProgress, temperatureC: temp, kind: .forecast))
        }

        let peak = date(when: 1.0, points: points) ?? batch.readyDate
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

    static func hourlyRate(recipe: DoughRecipe, temperatureC: Double) -> Double {
        let q10 = 2.15
        let tempFactor = pow(q10, (temperatureC - 18) / 10)
        let doseFactor = doseActivity(recipe)
        let hydrationFactor = 0.85 + (recipe.hydrationPercent - 55) / 80
        let saltFactor = 2.8 / max(recipe.saltPercent, 1.6)
        let flourFactor = 280 / max(recipe.flourW, 180)
        return max(0.002, 0.085 * tempFactor * doseFactor * hydrationFactor * saltFactor * flourFactor)
    }

    static func activity(temperatureC: Double) -> Double {
        pow(2.15, (temperatureC - 18) / 10)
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
    }

    private static func recordedSegments(batch: DoughBatch, now: Date) -> [Segment] {
        let logs = batch.log.sorted { $0.startedAt < $1.startedAt }
        guard !logs.isEmpty else { return [] }
        return logs.map { entry in
            let end = entry.endedAt ?? min(now, Date())
            let temp = entry.doughTemperatureC ?? entry.ambientTemperatureC ?? defaultTemp(for: entry.stage)
            return Segment(start: entry.startedAt, end: max(end, entry.startedAt), temperatureC: temp)
        }
    }

    private static func defaultTemp(for stage: FermentationStage) -> Double {
        switch stage {
        case .mixing, .rest, .balling: return 22
        case .cooling: return 4
        case .tempering: return 20
        }
    }

    private static func plannedTemperature(batch: DoughBatch, at date: Date) -> Double {
        if let current = batch.currentStep {
            switch current.kind {
            case .fridgeIn:
                if date >= current.scheduledAt { return 4 }
            case .temper, .bake:
                if date >= current.scheduledAt { return 20 }
            default:
                break
            }
        }
        if let fridge = GuidedSchedule.fridgeStep(in: batch.steps),
           let temper = GuidedSchedule.temperStep(in: batch.steps) {
            if date >= temper.scheduledAt { return 20 }
            if date >= fridge.scheduledAt { return 4 }
        }
        return 22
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
