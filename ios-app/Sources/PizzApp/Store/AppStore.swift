import Foundation
import Combine
import WidgetKit

@MainActor
final class AppStore: ObservableObject {
    @Published var recipes: [DoughRecipe] = []
    @Published var batches: [DoughBatch] = []
    @Published var searchText: String = ""

    private let persistence: Persistence
    private let notifications: NotificationScheduling
    private var saveTask: Task<Void, Never>?

    init(
        persistence: Persistence = Persistence(),
        notifications: NotificationScheduling = NotificationService.shared,
        seedIfEmpty: Bool = true
    ) {
        self.persistence = persistence
        self.notifications = notifications
        if let backup = persistence.load() {
            recipes = backup.recipes
            batches = backup.batches
        }
        if seedIfEmpty && recipes.isEmpty {
            recipes = StylePresets.librarySeed
            persist()
        }
    }

    var activeBatches: [DoughBatch] {
        batches
            .filter { $0.status == .active }
            .sorted { lhs, rhs in
                let l = lhs.currentStep?.scheduledAt ?? lhs.readyDate
                let r = rhs.currentStep?.scheduledAt ?? rhs.readyDate
                return l < r
            }
    }

    var archivedBatches: [DoughBatch] {
        batches.filter { $0.status == .archived }.sorted { ($0.archivedAt ?? $0.startedAt) > ($1.archivedAt ?? $1.startedAt) }
    }

    var favoriteRecipes: [DoughRecipe] {
        recipes.filter(\.isFavorite).sorted { $0.name < $1.name }
    }

    var filteredRecipes: [DoughRecipe] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let base = recipes.sorted { lhs, rhs in
            if lhs.isFavorite != rhs.isFavorite { return lhs.isFavorite && !rhs.isFavorite }
            return lhs.updatedAt > rhs.updatedAt
        }
        guard !q.isEmpty else { return base }
        return base.filter {
            $0.name.lowercased().contains(q)
                || $0.style.polishName.lowercased().contains(q)
                || $0.notes.lowercased().contains(q)
        }
    }

    var urgentBatch: DoughBatch? {
        activeBatches.first
    }

    func recipe(id: UUID) -> DoughRecipe? {
        recipes.first { $0.id == id }
    }

    func batch(id: UUID) -> DoughBatch? {
        batches.first { $0.id == id }
    }

    func saveRecipe(_ recipe: DoughRecipe) {
        var copy = recipe
        copy.updatedAt = Date()
        copy.flourBlend = FlourBlend.normalized(copy.flourBlend)
        if let index = recipes.firstIndex(where: { $0.id == copy.id }) {
            recipes[index] = copy
        } else {
            recipes.insert(copy, at: 0)
        }
        persist()
    }

    func deleteRecipe(_ recipe: DoughRecipe) {
        recipes.removeAll { $0.id == recipe.id }
        persist()
    }

    func duplicateRecipe(_ recipe: DoughRecipe) {
        var copy = recipe
        copy.id = UUID()
        copy.name = recipe.name + " kopia"
        copy.isFavorite = false
        copy.createdAt = Date()
        copy.updatedAt = Date()
        recipes.insert(copy, at: 0)
        persist()
    }

    func toggleFavorite(_ recipe: DoughRecipe) {
        guard let index = recipes.firstIndex(where: { $0.id == recipe.id }) else { return }
        recipes[index].isFavorite.toggle()
        recipes[index].updatedAt = Date()
        persist()
    }

    @discardableResult
    func startBatch(from recipe: DoughRecipe, start: Date = Date(), name: String? = nil) -> DoughBatch {
        let steps = GuidedSchedule.makeSteps(for: recipe, start: start)
        let batch = DoughBatch(
            recipeID: recipe.id,
            name: name ?? recipe.name,
            recipe: recipe,
            startedAt: start,
            steps: steps,
            log: [
                FermentationLogEntry(stage: .mixing, startedAt: start, doughTemperatureC: 22, ambientTemperatureC: 23, notes: "Start partii")
            ]
        )
        batches.insert(batch, at: 0)
        persist()
        Task { await notifications.reschedule(for: batch) }
        LiveActivityService.shared.startOrUpdate(batch: batch)
        return batch
    }

    func completeStep(batchID: UUID, stepID: UUID, at date: Date = Date()) {
        guard let index = batches.firstIndex(where: { $0.id == batchID }) else { return }
        var batch = batches[index]
        guard let step = batch.steps.first(where: { $0.id == stepID }) else { return }
        batch.steps = GuidedSchedule.complete(steps: batch.steps, stepID: stepID, at: date)
        closeOpenLog(in: &batch, at: date)
        batch.log.append(
            FermentationLogEntry(
                stage: step.kind.logStage,
                startedAt: date,
                doughTemperatureC: suggestedDoughTemp(for: step.kind),
                ambientTemperatureC: suggestedAmbientTemp(for: step.kind),
                notes: step.title
            )
        )
        batches[index] = batch
        persist()
        Task { await notifications.reschedule(for: batch) }
        LiveActivityService.shared.startOrUpdate(batch: batch)
    }

    func updateLogEntry(batchID: UUID, entry: FermentationLogEntry) {
        guard let bIndex = batches.firstIndex(where: { $0.id == batchID }) else { return }
        guard let eIndex = batches[bIndex].log.firstIndex(where: { $0.id == entry.id }) else { return }
        batches[bIndex].log[eIndex] = entry
        persist()
    }

    func addLogEntry(batchID: UUID, entry: FermentationLogEntry) {
        guard let index = batches.firstIndex(where: { $0.id == batchID }) else { return }
        batches[index].log.append(entry)
        persist()
    }

    func archiveBatch(_ batch: DoughBatch) {
        guard let index = batches.firstIndex(where: { $0.id == batch.id }) else { return }
        batches[index].status = .archived
        batches[index].archivedAt = Date()
        persist()
        Task { await notifications.cancel(for: batches[index]) }
        LiveActivityService.shared.end(batchID: batch.id)
    }

    func deleteBatch(_ batch: DoughBatch) {
        batches.removeAll { $0.id == batch.id }
        persist()
        Task { await notifications.cancel(for: batch) }
        LiveActivityService.shared.end(batchID: batch.id)
    }

    func exportBackup() throws -> Data {
        try persistence.exportData(recipes: recipes, batches: batches)
    }

    func restoreBackup(_ data: Data) throws {
        let backup = try persistence.decodeBackup(data)
        recipes = backup.recipes
        batches = backup.batches
        persist()
        Task { await notifications.rescheduleAll(batches: activeBatches) }
        for batch in activeBatches {
            LiveActivityService.shared.startOrUpdate(batch: batch)
        }
    }

    func refreshLiveSurfaces() {
        persistWidgetSnapshot()
        for batch in activeBatches {
            LiveActivityService.shared.startOrUpdate(batch: batch)
        }
    }

    private func persist() {
        persistence.save(recipes: recipes, batches: batches)
        persistWidgetSnapshot()
    }

    private func persistWidgetSnapshot() {
        let snapshot = WidgetSnapshot(
            updatedAt: Date(),
            batches: activeBatches.prefix(4).map { batch in
                WidgetBatchSnapshot(
                    id: batch.id.uuidString,
                    name: batch.name,
                    styleName: batch.recipe.style.polishName,
                    phaseName: batch.currentPhaseName,
                    nextAction: batch.currentStep?.title ?? "Gotowe do wypieku",
                    nextActionDate: batch.currentStep?.scheduledAt ?? batch.readyDate,
                    progress: FermentationModel.forecast(batch: batch).currentProgress,
                    readyDate: batch.readyDate
                )
            }
        )
        snapshot.save()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func closeOpenLog(in batch: inout DoughBatch, at date: Date) {
        if let last = batch.log.indices.last, batch.log[last].endedAt == nil {
            batch.log[last].endedAt = date
        }
    }

    private func suggestedDoughTemp(for kind: GuideStepKind) -> Double {
        switch kind {
        case .fridgeIn: return 8
        case .temper, .bake: return 18
        default: return 23
        }
    }

    private func suggestedAmbientTemp(for kind: GuideStepKind) -> Double {
        switch kind {
        case .fridgeIn: return 4
        case .temper, .bake: return 22
        default: return 23
        }
    }
}
