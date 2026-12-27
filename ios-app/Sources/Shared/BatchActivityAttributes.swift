import Foundation
import ActivityKit

enum LivePhaseKind: String, Codable, Hashable {
    case mixing
    case balling
    case cooling
    case tempering

    var polishName: String {
        switch self {
        case .mixing: return "Dzieża / Mieszanie"
        case .balling: return "Kulkowanie / Staglio"
        case .cooling: return "Chłodnia / Fermentacja"
        case .tempering: return "Wyjmowanie przed serwisem"
        }
    }

    var symbolName: String {
        switch self {
        case .mixing: return "circle.circle"
        case .balling: return "circle.fill"
        case .cooling: return "thermometer.snowflake"
        case .tempering: return "sun.max.fill"
        }
    }
}

struct BatchActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var batchName: String
        var phaseName: String
        var nextAction: String
        var nextActionDate: Date
        var progress: Double
        var remainingLabel: String
        var phaseKind: LivePhaseKind
        var phaseStartedAt: Date
        var ballCount: Int
        var doughTempC: Double?
        var targetTempC: Double
        var maturityPercent: Int

        init(
            batchName: String,
            phaseName: String,
            nextAction: String,
            nextActionDate: Date,
            progress: Double,
            remainingLabel: String,
            phaseKind: LivePhaseKind = .mixing,
            phaseStartedAt: Date = Date(),
            ballCount: Int = 0,
            doughTempC: Double? = nil,
            targetTempC: Double = 19,
            maturityPercent: Int = 0
        ) {
            self.batchName = batchName
            self.phaseName = phaseName
            self.nextAction = nextAction
            self.nextActionDate = nextActionDate
            self.progress = progress
            self.remainingLabel = remainingLabel
            self.phaseKind = phaseKind
            self.phaseStartedAt = phaseStartedAt
            self.ballCount = ballCount
            self.doughTempC = doughTempC
            self.targetTempC = targetTempC
            self.maturityPercent = maturityPercent
        }

        var countdownRange: ClosedRange<Date> {
            let end = max(nextActionDate, phaseStartedAt.addingTimeInterval(1))
            let start = min(phaseStartedAt, end.addingTimeInterval(-1))
            return start...end
        }
    }

    var batchID: String
}
