import XCTest
@testable import PizzApp

final class PizzAppIconTests: XCTestCase {
    func testCraftIconsCoverKitchenStepsAndStyles() {
        XCTAssertEqual(PizzAppIconKind.allCases.count, 8)
        XCTAssertEqual(GuideStepKind.balling.pizzIcon, .doughBall)
        XCTAssertEqual(GuideStepKind.bake.pizzIcon, .peel)
        XCTAssertEqual(GuideStepKind.addLeaven.pizzIcon, .levainJar)
        XCTAssertEqual(PizzaStyle.neapolitan.pizzIcon, .cornicione)
        XCTAssertEqual(LivePhaseKind.cooling.pizzIcon, .fermentation)
        XCTAssertEqual(LivePhaseKind.mixing.pizzIcon, .flour)
    }
}
