import Foundation

enum GuidedSchedule {
    static func makeSteps(for recipe: DoughRecipe, start: Date) -> [GuideStep] {
        let hours = max(recipe.targetFermentationHours, 4)
        let mix = mixOffsets(includeOil: recipe.oilPercent > 0.05)
        var steps: [GuideStep] = []
        let doughStart: Date
        if recipe.usesLievitoMadre {
            steps.append(step(.mixPreferment, start: start, minutes: 0, title: "Odśwież Lievito Madre (rinfresco)"))
            steps.append(step(.prefermentRest, start: start, hours: 4, title: "Dojrzewanie Lievito Madre"))
            doughStart = start.addingTimeInterval(4 * 3600)
        } else if recipe.usesBuiltPreferment {
            let mature = max(recipe.prefermentHours, 4)
            steps.append(step(.mixPreferment, start: start, minutes: 0, title: "Zrób \(recipe.prefermentStyle.polishName)"))
            steps.append(step(.prefermentRest, start: start, hours: mature, title: "Dojrzewanie \(recipe.prefermentStyle.polishName)"))
            doughStart = start.addingTimeInterval(mature * 3600)
        } else {
            doughStart = start
        }

        steps.append(step(.autolyse, start: doughStart, minutes: mix.autolyse))
        let leavenTitle: String?
        if recipe.usesLievitoMadre {
            leavenTitle = "Dodaj Lievito Madre"
        } else if recipe.usesMolinoGrassi {
            leavenTitle = "Dodaj Molino Grassi Lievito Madre"
        } else if recipe.usesBuiltPreferment {
            leavenTitle = "Dodaj \(recipe.prefermentStyle.polishName)"
        } else {
            leavenTitle = nil
        }
        steps.append(step(.addLeaven, start: doughStart, minutes: mix.leaven, title: leavenTitle))
        steps.append(step(.addSalt, start: doughStart, minutes: mix.salt))
        if recipe.oilPercent > 0.05 {
            steps.append(step(.addOil, start: doughStart, minutes: mix.oil))
        }
        steps.append(step(.fold, start: doughStart, minutes: mix.fold1, title: "Pierwsze składanie", fold: 1))
        steps.append(step(.fold, start: doughStart, minutes: mix.fold2, title: "Drugie składanie", fold: 2))
        steps.append(step(.bulkRest, start: doughStart, minutes: mix.bulk))

        let temperHours = temperDurationHours(for: hours, workflow: recipe.workflow)
        let mixHours = mix.bulk / 60 + 0.4
        let coldHours = max(hours - mixHours - temperHours, 1)

        switch recipe.workflow {
        case .ballThenCold:
            steps.append(step(.balling, start: doughStart, minutes: mix.bulk + 20))
            if hours >= 12 {
                steps.append(step(.fridgeIn, start: doughStart, minutes: mix.bulk + 45))
            }
            let temperAt = hours - temperHours
            steps.append(step(.temper, start: doughStart, hours: temperAt))
        case .bulkThenCold:
            if hours >= 12 {
                steps.append(step(.fridgeIn, start: doughStart, minutes: mix.bulk + 15))
                let ballAt = max(hours - temperHours - 1.0, mixHours + coldHours * 0.85)
                steps.append(step(.balling, start: doughStart, hours: ballAt))
            } else {
                steps.append(step(.balling, start: doughStart, minutes: mix.bulk + 20))
            }
            steps.append(step(.temper, start: doughStart, hours: hours - temperHours))
        case .roomTemperature:
            steps.append(step(.balling, start: doughStart, hours: max(hours - temperHours - 0.5, mixHours + 0.5)))
            steps.append(step(.temper, start: doughStart, hours: hours - temperHours))
        }

        steps.append(step(.bake, start: doughStart, hours: hours))
        return steps.enumerated()
            .sorted { lhs, rhs in
                if lhs.element.scheduledAt == rhs.element.scheduledAt {
                    return lhs.offset < rhs.offset
                }
                return lhs.element.scheduledAt < rhs.element.scheduledAt
            }
            .map(\.element)
    }

    /// Builds the same process backwards from a fixed bake time while preserving every interval.
    static func makeSteps(for recipe: DoughRecipe, endingAt bakeDate: Date) -> [GuideStep] {
        let reference = Date(timeIntervalSince1970: 0)
        let baseline = makeSteps(for: recipe, start: reference)
        guard let plannedBake = baseline.last?.scheduledAt else { return baseline }
        let shift = bakeDate.timeIntervalSince(plannedBake)
        return baseline.map { step in
            var shifted = step
            shifted.scheduledAt = shifted.scheduledAt.addingTimeInterval(shift)
            return shifted
        }
    }

    /// Completing a step early or late shifts every remaining step by the same delta,
    /// so intervals stay intact and wall-clock times stay honest.
    static func complete(steps: [GuideStep], stepID: UUID, at date: Date) -> [GuideStep] {
        guard let index = steps.firstIndex(where: { $0.id == stepID }) else { return steps }
        var updated = steps
        let planned = updated[index].scheduledAt
        updated[index].completedAt = date
        let delta = date.timeIntervalSince(planned)
        if abs(delta) >= 30 {
            for i in updated.indices where i > index && updated[i].completedAt == nil {
                updated[i].scheduledAt = updated[i].scheduledAt.addingTimeInterval(delta)
            }
        }
        return updated
    }

    static func nextStep(in steps: [GuideStep]) -> GuideStep? {
        steps.first(where: { !$0.isComplete })
    }

    static func fridgeStep(in steps: [GuideStep]) -> GuideStep? {
        steps.first(where: { $0.kind == .fridgeIn })
    }

    static func ballingStep(in steps: [GuideStep]) -> GuideStep? {
        steps.first(where: { $0.kind == .balling })
    }

    static func temperStep(in steps: [GuideStep]) -> GuideStep? {
        steps.first(where: { $0.kind == .temper })
    }

    private static func mixOffsets(includeOil: Bool) -> (autolyse: Double, leaven: Double, salt: Double, oil: Double, fold1: Double, fold2: Double, bulk: Double) {
        if includeOil {
            return (0, 30, 42, 52, 70, 95, 130)
        }
        return (0, 30, 40, 50, 60, 85, 120)
    }

    private static func temperDurationHours(for totalHours: Double, workflow: FermentWorkflow) -> Double {
        if workflow == .roomTemperature { return min(1.0, totalHours * 0.12) }
        if totalHours >= 60 { return 3 }
        if totalHours >= 36 { return 2 }
        if totalHours >= 16 { return 1.5 }
        return 1
    }

    private static func step(
        _ kind: GuideStepKind,
        start: Date,
        minutes: Double? = nil,
        hours: Double? = nil,
        title: String? = nil,
        fold: Int? = nil
    ) -> GuideStep {
        let offset: TimeInterval
        if let hours {
            offset = hours * 3600
        } else {
            offset = (minutes ?? 0) * 60
        }
        return GuideStep(
            kind: kind,
            title: title,
            scheduledAt: start.addingTimeInterval(offset),
            foldIndex: fold
        )
    }
}
