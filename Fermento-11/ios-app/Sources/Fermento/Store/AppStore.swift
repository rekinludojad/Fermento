import Foundation
import Combine
import WidgetKit

enum KitchenTab: Int, Hashable {
    case home = 0
    case kitchen = 1
    case recipes = 2
    case kreator = 3
    case advisor = 4
}

@MainActor
final class AppStore: ObservableObject {
    @Published var recipes: [DoughRecipe] = []
    @Published var batches: [DoughBatch] = []
    @Published var plans: [ProductionPlan] = []
    @Published var searchText: String = ""
    @Published var showFoodCost: Bool = UserDefaults.standard.bool(forKey: "fermento.showFoodCost")
    @Published var flourPricePLN: Double = UserDefaults.standard.object(forKey: "fermento.flourPrice") as? Double ?? 6.5
    @Published var notificationsEnabled: Bool = UserDefaults.standard.object(forKey: "fermento.notificationsEnabled") as? Bool ?? true
    @Published var alarmsEnabled: Bool = UserDefaults.standard.object(forKey: "fermento.alarmsEnabled") as? Bool ?? true
    @Published var kitchenPresets: [KitchenPreset] = KitchenPreset.builtIn
    @Published var activePresetID: UUID?
    @Published var ovenProfiles: [OvenProfile] = OvenProfile.builtIn
    @Published var activeOvenID: UUID?
    @Published var mixerCapacityKg: Double = 32
    @Published var selectedTab: KitchenTab = .home
    @Published var calculatorRecipe: DoughRecipe?
    @Published var openedBatchID: UUID?
    @Published var kitchenBanner: String?
    @Published var advisorBatchID: UUID?
    @Published var advisorPrompt: String?
    @Published var advisorPromptToken = UUID()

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
            plans = backup.plans ?? []
            kitchenPresets = backup.kitchenPresets?.isEmpty == false ? backup.kitchenPresets! : KitchenPreset.builtIn
            activePresetID = backup.activePresetID
            ovenProfiles = backup.ovenProfiles?.isEmpty == false ? backup.ovenProfiles! : OvenProfile.builtIn
            activeOvenID = backup.activeOvenID ?? ovenProfiles.first?.id
            mixerCapacityKg = min(max(backup.mixerCapacityKg ?? 32, 15), 32)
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

    var activePreset: KitchenPreset? {
        kitchenPresets.first { $0.id == activePresetID } ?? kitchenPresets.first
    }

    var remainingBallsAcrossTrays: Int {
        activeBatches.reduce(0) { $0 + $1.remainingBalls }
    }

    var goldenRecipes: [DoughRecipe] {
        recipes.filter(\.isGolden).sorted { $0.updatedAt > $1.updatedAt }
    }

    var activeOven: OvenProfile? {
        ovenProfiles.first { $0.id == activeOvenID } ?? ovenProfiles.first
    }

    func lastOutcome(for recipe: DoughRecipe) -> ShiftOutcome? {
        batches
            .filter { $0.recipe.style == recipe.style && $0.shiftOutcome != nil }
            .sorted { ($0.archivedAt ?? $0.startedAt) > ($1.archivedAt ?? $1.startedAt) }
            .first?
            .shiftOutcome
    }

    @discardableResult
    func startBatch(from recipe: DoughRecipe, start: Date = Date(), name: String? = nil, applyLastAdjustment: Bool = true, customSteps: [GuideStep]? = nil) -> DoughBatch {
        var working = recipe
        if applyLastAdjustment, let outcome = lastOutcome(for: recipe) {
            working = ShiftAdjustment.suggestion(for: outcome).apply(to: recipe)
        }
        let steps = (customSteps ?? GuidedSchedule.makeSteps(for: working, start: start)).sorted { $0.scheduledAt < $1.scheduledAt }
        let batch = DoughBatch(
            recipeID: recipe.id,
            name: name ?? recipe.name,
            recipe: working,
            startedAt: start,
            steps: steps,
            log: [
                FermentationLogEntry(stage: .mixing, startedAt: start, doughTemperatureC: 22, ambientTemperatureC: activePreset?.ambientC ?? 23, notes: "Start partii")
            ],
            boxes: TrayMath.boxes(for: working)
        )
        batches.insert(batch, at: 0)
        persist()
        Task { await notifications.reschedule(for: batch) }
        LiveActivityService.shared.startOrUpdate(batch: batch)
        selectedTab = .kitchen
        openedBatchID = batch.id
        kitchenBanner = "Partia ruszyła."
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

    func saveBakeReview(batchID: UUID, review: BakeReview) {
        guard let index = batches.firstIndex(where: { $0.id == batchID }) else { return }
        batches[index].bakeReview = review
        persist()
    }

    func reloadFromDisk() {
        if let backup = persistence.load() {
            recipes = backup.recipes
            batches = backup.batches
            plans = backup.plans ?? []
            kitchenPresets = backup.kitchenPresets?.isEmpty == false ? backup.kitchenPresets! : KitchenPreset.builtIn
            activePresetID = backup.activePresetID
            ovenProfiles = backup.ovenProfiles?.isEmpty == false ? backup.ovenProfiles! : OvenProfile.builtIn
            activeOvenID = backup.activeOvenID ?? ovenProfiles.first?.id
            mixerCapacityKg = min(max(backup.mixerCapacityKg ?? 32, 15), 32)
        }
    }

    func savePlan(_ plan: ProductionPlan) {
        if let index = plans.firstIndex(where: { $0.id == plan.id }) {
            plans[index] = plan
        } else {
            plans.append(plan)
        }
        persist()
    }

    func deletePlan(_ plan: ProductionPlan) {
        plans.removeAll { $0.id == plan.id }
        persist()
    }

    func applyRescue(batchID: UUID, shiftHours: Double) {
        guard let index = batches.firstIndex(where: { $0.id == batchID }) else { return }
        batches[index].steps = BatchRescue.apply(steps: batches[index].steps, shiftHours: shiftHours)
        persist()
        Task { await notifications.reschedule(for: batches[index]) }
        LiveActivityService.shared.startOrUpdate(batch: batches[index])
    }

    func setFoodCostVisible(_ visible: Bool) {
        showFoodCost = visible
        UserDefaults.standard.set(visible, forKey: "fermento.showFoodCost")
    }

    func setFlourPrice(_ price: Double) {
        flourPricePLN = price
        UserDefaults.standard.set(price, forKey: "fermento.flourPrice")
    }

    func setNotificationsEnabled(_ enabled: Bool) {
        notificationsEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "fermento.notificationsEnabled")
        Task {
            if enabled {
                await notifications.requestAuthorization()
                await notifications.rescheduleAll(batches: activeBatches)
            } else {
                for batch in activeBatches {
                    await notifications.cancel(for: batch)
                }
            }
        }
    }

    func setAlarmsEnabled(_ enabled: Bool) {
        alarmsEnabled = enabled
        UserDefaults.standard.set(enabled, forKey: "fermento.alarmsEnabled")
        Task {
            if enabled {
                await AlarmService.shared.requestAuthorization()
            }
            await notifications.rescheduleAll(batches: activeBatches)
        }
    }

    func selectPreset(_ preset: KitchenPreset) {
        activePresetID = preset.id
        persist()
    }

    func savePreset(_ preset: KitchenPreset) {
        if let index = kitchenPresets.firstIndex(where: { $0.id == preset.id }) {
            kitchenPresets[index] = preset
        } else {
            kitchenPresets.append(preset)
        }
        persist()
    }

    func useBall(batchID: UUID, boxID: UUID) {
        guard let b = batches.firstIndex(where: { $0.id == batchID }) else { return }
        guard let x = batches[b].boxes.firstIndex(where: { $0.id == boxID }) else { return }
        if batches[b].boxes[x].usedBalls < batches[b].boxes[x].ballCount {
            batches[b].boxes[x].usedBalls += 1
            persist()
        }
    }

    func setShiftOutcome(batchID: UUID, outcome: ShiftOutcome) {
        guard let index = batches.firstIndex(where: { $0.id == batchID }) else { return }
        batches[index].shiftOutcome = outcome
        persist()
    }

    func saveGolden(from batch: DoughBatch) {
        var recipe = batch.recipe
        recipe.id = UUID()
        recipe.isGolden = true
        recipe.isFavorite = true
        recipe.name = batch.name + " · złoty"
        recipe.createdAt = Date()
        recipe.updatedAt = Date()
        saveRecipe(recipe)
    }

    func openAdvisor(batchID: UUID?, prompt: String) {
        advisorBatchID = batchID
        advisorPrompt = prompt
        advisorPromptToken = UUID()
        selectedTab = .advisor
    }

    func startGolden(_ recipe: DoughRecipe, ballCount: Int) {
        var copy = recipe
        copy.ballCount = BallCountMath.clamp(ballCount)
        startBatch(from: copy, name: recipe.name)
    }

    func saveOven(_ profile: OvenProfile) {
        if let index = ovenProfiles.firstIndex(where: { $0.id == profile.id }) {
            ovenProfiles[index] = profile
        } else {
            ovenProfiles.append(profile)
        }
        persist()
    }

    func selectOven(_ profile: OvenProfile) {
        activeOvenID = profile.id
        persist()
    }

    func setMixerCapacity(_ kg: Double) {
        mixerCapacityKg = min(max(kg, 15), 32)
        persist()
    }

    func deleteBatch(_ batch: DoughBatch) {
        batches.removeAll { $0.id == batch.id }
        persist()
        Task { await notifications.cancel(for: batch) }
        LiveActivityService.shared.end(batchID: batch.id)
    }

    func exportBackup() throws -> Data {
        try persistence.exportData(recipes: recipes, batches: batches, plans: plans, kitchenPresets: kitchenPresets, activePresetID: activePresetID, ovenProfiles: ovenProfiles, activeOvenID: activeOvenID, mixerCapacityKg: mixerCapacityKg)
    }

    func restoreBackup(_ data: Data) throws {
        let backup = try persistence.decodeBackup(data)
        recipes = backup.recipes
        batches = backup.batches
        plans = backup.plans ?? []
        kitchenPresets = backup.kitchenPresets?.isEmpty == false ? backup.kitchenPresets! : KitchenPreset.builtIn
        activePresetID = backup.activePresetID
        ovenProfiles = backup.ovenProfiles?.isEmpty == false ? backup.ovenProfiles! : OvenProfile.builtIn
        activeOvenID = backup.activeOvenID ?? ovenProfiles.first?.id
        mixerCapacityKg = min(max(backup.mixerCapacityKg ?? 32, 15), 32)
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
        persistence.save(recipes: recipes, batches: batches, plans: plans, kitchenPresets: kitchenPresets, activePresetID: activePresetID, ovenProfiles: ovenProfiles, activeOvenID: activeOvenID, mixerCapacityKg: mixerCapacityKg)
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
        case .mixPreferment, .prefermentRest: return 21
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
