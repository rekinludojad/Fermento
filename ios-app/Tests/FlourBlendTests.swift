import XCTest
@testable import Fermento

final class FlourBlendTests: XCTestCase {
    func testNormalizationSumsToHundred() {
        let items = [
            FlourBlendItem(flourID: "a", name: "A", percent: 2),
            FlourBlendItem(flourID: "b", name: "B", percent: 2)
        ]
        let normalized = FlourBlend.normalized(items)
        XCTAssertEqual(normalized.reduce(0) { $0 + $1.percent }, 100, accuracy: 0.001)
        XCTAssertEqual(normalized[0].percent, 50, accuracy: 0.001)
    }

    func testSettingOneFlourRebalancesOthers() {
        let a = FlourBlendItem(flourID: "a", name: "A", percent: 70)
        let b = FlourBlendItem(flourID: "b", name: "B", percent: 30)
        let updated = FlourBlend.setting([a, b], id: a.id, percent: 40)
        XCTAssertEqual(updated.first { $0.id == a.id }?.percent ?? 0, 40, accuracy: 0.001)
        XCTAssertEqual(updated.first { $0.id == b.id }?.percent ?? 0, 60, accuracy: 0.001)
        XCTAssertEqual(updated.reduce(0) { $0 + $1.percent }, 100, accuracy: 0.001)
    }

    func testBlendGramsMatchFlourToAdd() {
        let recipe = DoughRecipe(
            name: "Mix",
            style: .roman,
            flourBlend: [
                FlourBlendItem(flourID: "caputo-cuoco", name: "Cuoco", percent: 70),
                FlourBlendItem(flourID: "manitoba", name: "Manitoba", percent: 30)
            ]
        )
        let scaled = DoughMath.scale(recipe)
        let grams = FlourBlend.grams(for: recipe.flourBlend, flourToAdd: scaled.flourToAddGrams)
        XCTAssertEqual(grams.reduce(0) { $0 + $1.1 }, scaled.flourToAddGrams, accuracy: 0.05)
        XCTAssertEqual(grams[0].1 / scaled.flourToAddGrams, 0.70, accuracy: 0.001)
    }
}
