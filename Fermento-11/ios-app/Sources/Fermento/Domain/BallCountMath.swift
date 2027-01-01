import Foundation

enum BallCountMath {
    static let minimum = 1
    static let maximum = 500
    static let range = minimum...maximum
    static let presets = [12, 30, 60, 85, 120]

    static func clamp(_ value: Int) -> Int {
        min(max(value, minimum), maximum)
    }
}
