import Foundation
import ActivityKit

struct BatchActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var batchName: String
        var phaseName: String
        var nextAction: String
        var nextActionDate: Date
        var progress: Double
        var remainingLabel: String
    }

    var batchID: String
}
