import AppIntents
import Foundation

struct CheckNextDoughStepIntent: AppIntent {
    static var title: LocalizedStringResource = "Sprawdź następny krok ciasta"
    static var description = IntentDescription("Podaje następny krok najpilniejszej aktywnej partii.")
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let snapshot = IntentBatchReader.nextStepSummary()
        return .result(dialog: IntentDialog(stringLiteral: snapshot))
    }
}

struct CompleteCurrentDoughStepIntent: AppIntent {
    static var title: LocalizedStringResource = "Oznacz krok ciasta jako zrobiony"
    static var description = IntentDescription("Kończy bieżący krok najpilniejszej partii i przesuwa harmonogram.")
    static var openAppWhenRun = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let message = IntentBatchReader.completeCurrentStep()
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

struct FermentoShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: CheckNextDoughStepIntent(),
            phrases: [
                "Jaki jest następny krok w \(.applicationName)",
                "Co teraz zrobić w \(.applicationName)",
                "Sprawdź ciasto w \(.applicationName)"
            ],
            shortTitle: "Następny krok",
            systemImageName: "list.bullet.clipboard"
        )
        AppShortcut(
            intent: CompleteCurrentDoughStepIntent(),
            phrases: [
                "Oznacz krok ciasta w \(.applicationName)",
                "Krok zrobiony w \(.applicationName)"
            ],
            shortTitle: "Krok zrobiony",
            systemImageName: "checkmark.circle"
        )
    }
}

enum IntentBatchReader {
    static func nextStepSummary() -> String {
        let persistence = Persistence()
        guard let backup = persistence.load() else {
            return "Nie mam jeszcze zapisanych partii."
        }
        let active = backup.batches
            .filter { $0.status == .active }
            .sorted { ($0.currentStep?.scheduledAt ?? $0.readyDate) < ($1.currentStep?.scheduledAt ?? $1.readyDate) }
        guard let batch = active.first else {
            return "Nie ma aktywnej partii. Uruchom ciasto w Fermento."
        }
        guard let step = batch.currentStep else {
            return "\(batch.name) przeszła cały harmonogram i jest gotowa do oceny."
        }
        return "\(batch.name): \(step.title) o \(TimeFormat.clock.string(from: step.scheduledAt)). \(step.instruction)"
    }

    static func completeCurrentStep() -> String {
        let persistence = Persistence()
        guard var backup = persistence.load() else {
            return "Nie mam jeszcze zapisanych partii."
        }
        guard let index = backup.batches
            .enumerated()
            .filter({ $0.element.status == .active })
            .sorted(by: { ($0.element.currentStep?.scheduledAt ?? $0.element.readyDate) < ($1.element.currentStep?.scheduledAt ?? $1.element.readyDate) })
            .first?.offset
        else {
            return "Nie ma aktywnej partii do odhaczenia."
        }
        guard let step = backup.batches[index].currentStep else {
            return "\(backup.batches[index].name) nie ma już otwartego kroku."
        }
        backup.batches[index].steps = GuidedSchedule.complete(steps: backup.batches[index].steps, stepID: step.id, at: Date())
        persistence.save(
            recipes: backup.recipes,
            batches: backup.batches,
            plans: backup.plans ?? [],
            kitchenPresets: backup.kitchenPresets ?? KitchenPreset.builtIn,
            activePresetID: backup.activePresetID,
            ovenProfiles: backup.ovenProfiles ?? OvenProfile.builtIn,
            activeOvenID: backup.activeOvenID,
            mixerCapacityKg: backup.mixerCapacityKg ?? 32
        )
        if let next = backup.batches[index].currentStep {
            return "Odhaczone: \(step.title). Następny krok: \(next.title) o \(TimeFormat.clock.string(from: next.scheduledAt))."
        }
        return "Odhaczone: \(step.title). Partia \(backup.batches[index].name) przeszła cały harmonogram."
    }
}
