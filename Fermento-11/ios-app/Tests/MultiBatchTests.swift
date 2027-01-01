import XCTest
@testable import Fermento

@MainActor
final class MultiBatchTests: XCTestCase {
    func testStartingMultipleBatchesKeepsIndependentSchedules() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fermento-multibatch-\(UUID().uuidString).json")
        let store = AppStore(persistence: Persistence(fileURL: url), notifications: SilentNotifications(), seedIfEmpty: false)
        let napoli = StylePresets.recipe(for: .neapolitan)
        let teglia = StylePresets.recipe(for: .teglia)
        store.saveRecipe(napoli)
        store.saveRecipe(teglia)

        let firstStart = Date(timeIntervalSince1970: 1_800_000_000)
        let secondStart = firstStart.addingTimeInterval(24 * 3600)
        let first = store.startBatch(from: napoli, start: firstStart, name: "Wczorajsza")
        let second = store.startBatch(from: teglia, start: secondStart, name: "Dzisiejsza")

        XCTAssertEqual(store.activeBatches.count, 2)
        XCTAssertNotEqual(first.steps.first?.scheduledAt, second.steps.first?.scheduledAt)
        XCTAssertEqual(store.batch(id: first.id)?.name, "Wczorajsza")
        XCTAssertEqual(store.batch(id: second.id)?.recipe.style, .teglia)

        let firstStep = store.batch(id: first.id)!.steps[0]
        store.completeStep(batchID: first.id, stepID: firstStep.id, at: firstStep.scheduledAt.addingTimeInterval(600))

        XCTAssertEqual(store.batch(id: first.id)?.steps[0].isComplete, true)
        XCTAssertEqual(store.batch(id: second.id)?.steps[0].isComplete, false)
        XCTAssertEqual(store.batch(id: second.id)?.steps[1].scheduledAt, second.steps[1].scheduledAt)
    }

    func testLibraryDuplicateFavoriteAndSearch() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fermento-library-\(UUID().uuidString).json")
        let store = AppStore(persistence: Persistence(fileURL: url), notifications: SilentNotifications(), seedIfEmpty: false)
        var recipe = StylePresets.recipe(for: .roman)
        recipe.name = "Rzymska służbowa"
        store.saveRecipe(recipe)
        store.toggleFavorite(recipe)
        store.duplicateRecipe(recipe)
        store.searchText = "służbowa"

        XCTAssertEqual(store.filteredRecipes.count, 2)
        XCTAssertTrue(store.recipes.contains { $0.isFavorite && $0.name == "Rzymska służbowa" })
        XCTAssertTrue(store.recipes.contains { $0.name.contains("kopia") })
    }
}

final class SilentNotifications: NotificationScheduling {
    func reschedule(for batch: DoughBatch) async {}
    func rescheduleAll(batches: [DoughBatch]) async {}
    func cancel(for batch: DoughBatch) async {}
    func requestAuthorization() async {}
}
