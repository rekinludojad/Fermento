import XCTest
@testable import Fermento

final class PrecisionInputTests: XCTestCase {
    func testPolishCommaAndDotParseToSameNumber() {
        XCTAssertEqual(PolishNumberParser.parse("67,5") ?? -1, 67.5, accuracy: 0.0001)
        XCTAssertEqual(PolishNumberParser.parse("67.5") ?? -1, 67.5, accuracy: 0.0001)
        XCTAssertEqual(PolishNumberParser.parse(" 2,8 ") ?? -1, 2.8, accuracy: 0.0001)
        XCTAssertNil(PolishNumberParser.parse(""))
        XCTAssertNil(PolishNumberParser.parse(","))
    }

    func testTypedValuesClampToChefBounds() {
        XCTAssertEqual(PolishNumberParser.clamp(120, to: 45...100), 100, accuracy: 0.0001)
        XCTAssertEqual(PolishNumberParser.clamp(40, to: 45...100), 45, accuracy: 0.0001)
        XCTAssertEqual(PolishNumberParser.clamp(68.5, to: 45...100), 68.5, accuracy: 0.0001)
        XCTAssertEqual(PolishNumberParser.clamp(600, to: 180...550), 550, accuracy: 0.0001)
        XCTAssertEqual(PolishNumberParser.clamp(0, to: 1...500), 1, accuracy: 0.0001)
    }

    func testPolishFormattingUsesComma() {
        XCTAssertEqual(PolishNumberParser.format(68.5, digits: 1, unit: "%"), "68,5 %")
        XCTAssertEqual(PolishNumberParser.format(275, digits: 0, unit: "g"), "275 g")
    }
}
