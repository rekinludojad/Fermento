import Foundation

enum PizzaStyle: String, Codable, CaseIterable, Identifiable, Hashable {
    case neapolitan
    case roman
    case teglia
    case allaPala
    case sfincione
    case sicilian

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .neapolitan: return "Neapolitańska"
        case .roman: return "Rzymska"
        case .teglia: return "Teglia"
        case .allaPala: return "Alla Pala"
        case .sfincione: return "Sfincione"
        case .sicilian: return "Sycylijska"
        }
    }

    var symbolName: String {
        switch self {
        case .neapolitan: return "flame.fill"
        case .roman: return "circle.dashed"
        case .teglia: return "rectangle.split.3x1.fill"
        case .allaPala: return "oval.fill"
        case .sfincione: return "square.grid.2x2.fill"
        case .sicilian: return "square.fill"
        }
    }
}

enum LeaveningKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case freshYeast
    case instantYeast
    case levain100
    case lievitoMadre

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .freshYeast: return "Drożdże świeże"
        case .instantYeast: return "Drożdże instant"
        case .levain100: return "Zakwas 100% hydracji"
        case .lievitoMadre: return "Lievito Madre (Molino Grassi)"
        }
    }

    var shortName: String {
        switch self {
        case .freshYeast: return "świeże"
        case .instantYeast: return "instant"
        case .levain100: return "zakwas"
        case .lievitoMadre: return "LM"
        }
    }

    /// Typical baker's percentage used as a starting dose for a ~48 h cold ferment.
    var defaultPercent: Double {
        switch self {
        case .freshYeast: return 0.12
        case .instantYeast: return 0.04
        case .levain100: return 18
        case .lievitoMadre: return 12
        }
    }

    var isPreferment: Bool {
        self == .levain100 || self == .lievitoMadre
    }

    /// Hydration of the preferment itself. Commercial yeast contributes no flour or water.
    var prefermentHydration: Double? {
        switch self {
        case .levain100: return 1.0
        case .lievitoMadre: return 0.5
        default: return nil
        }
    }
}

enum FermentWorkflow: String, Codable, CaseIterable, Identifiable, Hashable {
    case ballThenCold
    case bulkThenCold
    case roomTemperature

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .ballThenCold: return "Kulkowanie, potem lodówka"
        case .bulkThenCold: return "Bulk, lodówka, potem kulkowanie"
        case .roomTemperature: return "Fermentacja w temperaturze pokojowej"
        }
    }
}

enum GuideStepKind: String, Codable, CaseIterable, Hashable {
    case autolyse
    case addLeaven
    case addSalt
    case addOil
    case fold
    case bulkRest
    case fridgeIn
    case balling
    case temper
    case bake

    var polishTitle: String {
        switch self {
        case .autolyse: return "Autoliza — mąka i woda"
        case .addLeaven: return "Dodaj drożdże lub zakwas"
        case .addSalt: return "Dosyp sól"
        case .addOil: return "Wlej oliwę"
        case .fold: return "Składanie ciasta"
        case .bulkRest: return "Odpoczynek w masie"
        case .fridgeIn: return "Wstaw ciasto do lodówki"
        case .balling: return "Skulkuj ciasto (staglio)"
        case .temper: return "Wyjmij i ogrzej przed wypiekiem"
        case .bake: return "Wypiek"
        }
    }

    var polishInstruction: String {
        switch self {
        case .autolyse:
            return "Wymieszaj mąkę z wodą do pełnego nawilżenia. Przykryj i zostaw w spokoju."
        case .addLeaven:
            return "Rozprowadź drożdże lub zakwas w cieście. Wyrabiaj, aż masa będzie jednolita."
        case .addSalt:
            return "Dodaj sól i wyrabiaj, aż ciasto znów będzie gładkie i sprężyste."
        case .addOil:
            return "Wlewaj oliwę cienkim strumieniem i wmasuj, aż całkowicie się wchłonie."
        case .fold:
            return "Wykonaj serię składań albo slap-and-fold. Ciasto ma nabrać siły, nie ciepła."
        case .bulkRest:
            return "Zostaw ciasto w masie. Pilnuj temperatury — to ona ustawia tempo fermentacji."
        case .fridgeIn:
            return "Wstaw pojemnik do lodówki. Zanotuj temperaturę ciasta i lodówki."
        case .balling:
            return "Podziel ciasto na kule o zadanej wadze. Napnij powierzchnię, nie odgazowuj na siłę."
        case .temper:
            return "Wyjmij kule z lodówki i ogrzej w temperaturze pokojowej do wypieku."
        case .bake:
            return "Ciasto powinno być napowietrzone, elastyczne i gotowe do formowania."
        }
    }

    var logStage: FermentationStage {
        switch self {
        case .autolyse, .addLeaven, .addSalt, .addOil, .fold:
            return .mixing
        case .bulkRest:
            return .rest
        case .balling:
            return .balling
        case .fridgeIn:
            return .cooling
        case .temper, .bake:
            return .tempering
        }
    }
}

enum FermentationStage: String, Codable, CaseIterable, Identifiable, Hashable {
    case mixing
    case rest
    case balling
    case cooling
    case tempering

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .mixing: return "Wyrabianie"
        case .rest: return "Odpoczynek"
        case .balling: return "Kulkowanie"
        case .cooling: return "Chłodzenie"
        case .tempering: return "Ogrzewanie przed wypiekiem"
        }
    }
}

enum BatchStatus: String, Codable, Hashable {
    case active
    case archived
}

struct FlourBlendItem: Codable, Hashable, Identifiable {
    var id: UUID
    var flourID: String
    var name: String
    var percent: Double

    init(id: UUID = UUID(), flourID: String, name: String, percent: Double) {
        self.id = id
        self.flourID = flourID
        self.name = name
        self.percent = percent
    }
}

struct DoughRecipe: Codable, Hashable, Identifiable {
    var id: UUID
    var name: String
    var style: PizzaStyle
    var notes: String
    var isFavorite: Bool
    var ballCount: Int
    var ballWeightGrams: Double
    var hydrationPercent: Double
    var saltPercent: Double
    var oilPercent: Double
    var sugarPercent: Double
    var leaveningKind: LeaveningKind
    var leaveningPercent: Double
    var targetFermentationHours: Double
    var workflow: FermentWorkflow
    var flourBlend: [FlourBlendItem]
    var flourW: Double
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        style: PizzaStyle,
        notes: String = "",
        isFavorite: Bool = false,
        ballCount: Int = 6,
        ballWeightGrams: Double = 270,
        hydrationPercent: Double = 65,
        saltPercent: Double = 2.8,
        oilPercent: Double = 0,
        sugarPercent: Double = 0,
        leaveningKind: LeaveningKind = .freshYeast,
        leaveningPercent: Double? = nil,
        targetFermentationHours: Double = 48,
        workflow: FermentWorkflow = .ballThenCold,
        flourBlend: [FlourBlendItem] = [FlourBlendItem(flourID: "caputo-pizzeria", name: "Caputo Pizzeria", percent: 100)],
        flourW: Double = 270,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.style = style
        self.notes = notes
        self.isFavorite = isFavorite
        self.ballCount = ballCount
        self.ballWeightGrams = ballWeightGrams
        self.hydrationPercent = hydrationPercent
        self.saltPercent = saltPercent
        self.oilPercent = oilPercent
        self.sugarPercent = sugarPercent
        self.leaveningKind = leaveningKind
        self.leaveningPercent = leaveningPercent ?? leaveningKind.defaultPercent
        self.targetFermentationHours = targetFermentationHours
        self.workflow = workflow
        self.flourBlend = flourBlend
        self.flourW = flourW
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var totalDoughGrams: Double {
        Double(ballCount) * ballWeightGrams
    }
}

struct GuideStep: Codable, Hashable, Identifiable {
    var id: UUID
    var kind: GuideStepKind
    var title: String
    var instruction: String
    var scheduledAt: Date
    var completedAt: Date?
    var foldIndex: Int?

    var isComplete: Bool { completedAt != nil }

    init(
        id: UUID = UUID(),
        kind: GuideStepKind,
        title: String? = nil,
        instruction: String? = nil,
        scheduledAt: Date,
        completedAt: Date? = nil,
        foldIndex: Int? = nil
    ) {
        self.id = id
        self.kind = kind
        self.title = title ?? kind.polishTitle
        self.instruction = instruction ?? kind.polishInstruction
        self.scheduledAt = scheduledAt
        self.completedAt = completedAt
        self.foldIndex = foldIndex
    }
}

struct FermentationLogEntry: Codable, Hashable, Identifiable {
    var id: UUID
    var stage: FermentationStage
    var startedAt: Date
    var endedAt: Date?
    var doughTemperatureC: Double?
    var ambientTemperatureC: Double?
    var notes: String

    init(
        id: UUID = UUID(),
        stage: FermentationStage,
        startedAt: Date,
        endedAt: Date? = nil,
        doughTemperatureC: Double? = nil,
        ambientTemperatureC: Double? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.stage = stage
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.doughTemperatureC = doughTemperatureC
        self.ambientTemperatureC = ambientTemperatureC
        self.notes = notes
    }
}

struct DoughBatch: Codable, Hashable, Identifiable {
    var id: UUID
    var recipeID: UUID?
    var name: String
    var recipe: DoughRecipe
    var startedAt: Date
    var steps: [GuideStep]
    var log: [FermentationLogEntry]
    var status: BatchStatus
    var archivedAt: Date?
    var alarmIDs: [String]

    init(
        id: UUID = UUID(),
        recipeID: UUID? = nil,
        name: String,
        recipe: DoughRecipe,
        startedAt: Date,
        steps: [GuideStep],
        log: [FermentationLogEntry] = [],
        status: BatchStatus = .active,
        archivedAt: Date? = nil,
        alarmIDs: [String] = []
    ) {
        self.id = id
        self.recipeID = recipeID
        self.name = name
        self.recipe = recipe
        self.startedAt = startedAt
        self.steps = steps
        self.log = log
        self.status = status
        self.archivedAt = archivedAt
        self.alarmIDs = alarmIDs
    }

    var currentStep: GuideStep? {
        steps.first(where: { !$0.isComplete })
    }

    var completedCount: Int {
        steps.filter(\.isComplete).count
    }

    var progress: Double {
        guard !steps.isEmpty else { return 0 }
        return Double(completedCount) / Double(steps.count)
    }

    var readyDate: Date {
        steps.last?.scheduledAt ?? startedAt.addingTimeInterval(recipe.targetFermentationHours * 3600)
    }

    var currentPhaseName: String {
        currentStep?.kind.logStage.polishName ?? "Gotowe"
    }
}

struct FlourRecord: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var mill: String
    var country: String
    var typeLabel: String
    var strengthW: Double
    var proteinPercent: Double
    var hydrationMin: Double
    var hydrationMax: Double
    var fermentHoursMin: Double
    var fermentHoursMax: Double
    var tips: String
}

struct KnowledgeArticle: Identifiable, Hashable {
    var id: String
    var title: String
    var category: String
    var body: String
}

struct AppBackup: Codable {
    var version: Int
    var exportedAt: Date
    var recipes: [DoughRecipe]
    var batches: [DoughBatch]
}

enum TimeFormat {
    static let clock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    static let dayClock: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.dateFormat = "EEE d MMM, HH:mm"
        return formatter
    }()

    static let full: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.dateFormat = "EEEE d MMMM, HH:mm"
        return formatter
    }()

    static func countdown(to date: Date, now: Date = Date()) -> String {
        let interval = date.timeIntervalSince(now)
        if abs(interval) < 60 {
            return "teraz"
        }
        if interval < 0 {
            return "spóźnione o \(duration(abs(interval)))"
        }
        return duration(interval)
    }

    static func duration(_ interval: TimeInterval) -> String {
        let total = max(Int(interval.rounded()), 0)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        if hours >= 24 {
            let days = hours / 24
            let remH = hours % 24
            return "\(days) d \(remH) h"
        }
        if hours > 0 {
            return String(format: "%d h %02d min", hours, minutes)
        }
        return "\(max(minutes, 1)) min"
    }

    static func grams(_ value: Double) -> String {
        if value >= 100 {
            return String(format: "%.0f g", value.rounded())
        }
        if value >= 10 {
            return String(format: "%.1f g", value)
        }
        return String(format: "%.2f g", value)
    }

    static func percent(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "%.0f%%", value)
        }
        return String(format: "%.1f%%", value)
    }
}
