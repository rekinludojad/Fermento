import XCTest
@testable import Fermento

final class FlagshipPolishTests: XCTestCase {
    func testPolishDecimalsUseComma() {
        XCTAssertEqual(PolishFormat.decimal(1.18, digits: 2), "1,18")
        XCTAssertEqual(PolishFormat.celsius(22, digits: 1), "22,0°C")
        XCTAssertEqual(TimeFormat.grams(1.18), "1,18 g")
        XCTAssertEqual(TimeFormat.percent(12.5), "12,5%")
        XCTAssertEqual(DDTMath.format(22), "22,0°C")
    }

    func testCountdownCopyIsClean() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        XCTAssertEqual(TimeFormat.countdown(to: now, now: now), "Teraz")
        XCTAssertEqual(TimeFormat.countdown(to: now.addingTimeInterval(30 * 60), now: now), "Za 30 min")
        XCTAssertEqual(TimeFormat.countdown(to: now.addingTimeInterval(-180), now: now), "Spóźnione o 3 min")
    }

    func testCrustPreviewRespondsToCanottoAndHeat() {
        let canotto = CrustPreviewMath.predict(
            hydration: 68,
            hours: 72,
            flourW: 320,
            ovenTopC: 450,
            ovenBottomC: 350,
            goal: .canotto
        )
        let tonda = CrustPreviewMath.predict(
            hydration: 62,
            hours: 24,
            flourW: 260,
            ovenTopC: 320,
            ovenBottomC: 340,
            goal: .tonda
        )
        XCTAssertGreaterThan(canotto.dome, tonda.dome)
        XCTAssertGreaterThan(canotto.leopard, tonda.leopard)
        XCTAssertGreaterThan(tonda.bottomBake, 0.4)
        XCTAssertFalse(canotto.caption.isEmpty)
    }

    @MainActor
    func testStartingBatchOpensKitchen() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("fermento-flagship-\(UUID().uuidString).json")
        let store = AppStore(persistence: Persistence(fileURL: url), notifications: SilentNotifications(), seedIfEmpty: false)
        let recipe = StylePresets.recipe(for: .neapolitan)
        store.saveRecipe(recipe)
        let batch = store.startBatch(from: recipe)
        XCTAssertEqual(store.selectedTab, .kitchen)
        XCTAssertEqual(store.openedBatchID, batch.id)
        XCTAssertEqual(store.kitchenBanner, "Partia ruszyła.")
    }
}
