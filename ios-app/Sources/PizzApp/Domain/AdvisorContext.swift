import Foundation

struct AdvisorLogSnapshot: Codable, Equatable, Hashable {
    var stage: String
    var startedAt: Date
    var endedAt: Date?
    var doughTemperatureC: Double?
    var ambientTemperatureC: Double?
    var notes: String
}

struct AdvisorBatchContext: Codable, Equatable, Hashable {
    var batchID: UUID
    var doughName: String
    var styleName: String
    var flourBlend: String
    var totalDoughGrams: Double
    var totalFlourGrams: Double
    var flourW: Double
    var hydrationPercent: Double
    var saltPercent: Double
    var oilPercent: Double
    var leaveningName: String
    var leaveningPercent: Double
    var targetFermentationHours: Double
    var workflowName: String
    var ovenName: String
    var ovenTopC: Double
    var ovenBottomC: Double
    var currentStepTitle: String
    var currentStepInstruction: String
    var nextScheduledAt: Date?
    var fridgeAt: Date?
    var ballingAt: Date?
    var temperAt: Date?
    var bakeAt: Date?
    var progress: Double
    var readyWindowStart: Date
    var readyWindowEnd: Date
    var peakDate: Date
    var logs: [AdvisorLogSnapshot]
    var capturedAt: Date

    func serializedPrompt() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(self), let json = String(data: data, encoding: .utf8) {
            return json
        }
        return kitchenSummary()
    }

    func kitchenSummary() -> String {
        var lines: [String] = [
            "Partia: \(doughName) (\(styleName))",
            "Mąka: \(flourBlend), razem \(TimeFormat.grams(totalFlourGrams)), W \(Int(flourW.rounded()))",
            "Cała partia: \(TimeFormat.grams(totalDoughGrams)) ciasta",
            "Hydracja \(TimeFormat.percent(hydrationPercent)), sól \(TimeFormat.percent(saltPercent)), oliwa \(TimeFormat.percent(oilPercent))",
            "Zaczyn: \(leaveningName) \(TimeFormat.percent(leaveningPercent))",
            "Plan fermentacji: \(Int(targetFermentationHours.rounded())) h, \(workflowName)",
            "Piec: \(ovenName), góra \(Int(ovenTopC.rounded()))°C / dół \(Int(ovenBottomC.rounded()))°C",
            "Aktualny krok: \(currentStepTitle)",
            "Instrukcja: \(currentStepInstruction)"
        ]
        if let nextScheduledAt {
            lines.append("Następna godzina: \(TimeFormat.full.string(from: nextScheduledAt))")
        }
        if let fridgeAt {
            lines.append("Lodówka: \(TimeFormat.full.string(from: fridgeAt))")
        }
        if let ballingAt {
            lines.append("Kulkowanie: \(TimeFormat.full.string(from: ballingAt))")
        }
        if let temperAt {
            lines.append("Ogrzewanie: \(TimeFormat.full.string(from: temperAt))")
        }
        if let bakeAt {
            lines.append("Wypiek: \(TimeFormat.full.string(from: bakeAt))")
        }
        lines.append("Postęp modelu: \(Int((progress * 100).rounded()))%")
        lines.append("Szacowane okno gotowości: \(TimeFormat.full.string(from: readyWindowStart)) – \(TimeFormat.full.string(from: readyWindowEnd))")
        if logs.isEmpty {
            lines.append("Dziennik: brak wpisów")
        } else {
            lines.append("Dziennik:")
            for log in logs {
                var row = "- \(log.stage) od \(TimeFormat.dayClock.string(from: log.startedAt))"
                if let dough = log.doughTemperatureC {
                    row += ", ciasto \(PolishFormat.celsius(dough))"
                }
                if let ambient = log.ambientTemperatureC {
                    row += ", otoczenie \(PolishFormat.celsius(ambient))"
                }
                if !log.notes.isEmpty {
                    row += ", \(log.notes)"
                }
                lines.append(row)
            }
        }
        return lines.joined(separator: "\n")
    }
}

enum AdvisorContextBuilder {
    static func context(for batch: DoughBatch, now: Date = Date()) -> AdvisorBatchContext {
        let forecast = FermentationModel.forecast(batch: batch, now: now)
        let blend = FlourBlend.normalized(batch.recipe.flourBlend)
            .map { "\($0.name) \(TimeFormat.percent($0.percent))" }
            .joined(separator: ", ")
        let step = batch.currentStep
        let scaled = DoughMath.scale(batch.recipe)
        return AdvisorBatchContext(
            batchID: batch.id,
            doughName: batch.name,
            styleName: batch.recipe.style.polishName,
            flourBlend: blend,
            totalDoughGrams: scaled.totalDoughGrams,
            totalFlourGrams: scaled.totalFlourGrams,
            flourW: batch.recipe.flourW,
            hydrationPercent: batch.recipe.hydrationPercent,
            saltPercent: batch.recipe.saltPercent,
            oilPercent: batch.recipe.oilPercent,
            leaveningName: batch.recipe.leaveningKind.polishName,
            leaveningPercent: batch.recipe.leaveningPercent,
            targetFermentationHours: batch.recipe.targetFermentationHours,
            workflowName: batch.recipe.workflow.polishName,
            ovenName: batch.recipe.ovenKind.polishName,
            ovenTopC: batch.recipe.ovenTopC,
            ovenBottomC: batch.recipe.ovenBottomC,
            currentStepTitle: step?.title ?? "Gotowe do wypieku",
            currentStepInstruction: step?.instruction ?? "Oceń kule w rękach i piecz, gdy są napowietrzone.",
            nextScheduledAt: step?.scheduledAt,
            fridgeAt: GuidedSchedule.fridgeStep(in: batch.steps)?.scheduledAt,
            ballingAt: GuidedSchedule.ballingStep(in: batch.steps)?.scheduledAt,
            temperAt: GuidedSchedule.temperStep(in: batch.steps)?.scheduledAt,
            bakeAt: batch.steps.last?.scheduledAt,
            progress: forecast.currentProgress,
            readyWindowStart: forecast.readyWindowStart,
            readyWindowEnd: forecast.readyWindowEnd,
            peakDate: forecast.peakDate,
            logs: batch.log.map {
                AdvisorLogSnapshot(
                    stage: $0.stage.polishName,
                    startedAt: $0.startedAt,
                    endedAt: $0.endedAt,
                    doughTemperatureC: $0.doughTemperatureC,
                    ambientTemperatureC: $0.ambientTemperatureC,
                    notes: $0.notes
                )
            },
            capturedAt: now
        )
    }
}
