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

    var pizzIcon: FermentoIconKind {
        switch self {
        case .neapolitan: return .cornicione
        case .roman, .allaPala: return .peel
        case .teglia, .sfincione, .sicilian: return .oven
        }
    }
}

enum OvenKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case electric
    case wood
    case gas
    case home

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .electric: return "Piec elektryczny"
        case .wood: return "Piec opalany drewnem"
        case .gas: return "Piec gazowy"
        case .home: return "Piekarnik domowy"
        }
    }

    var defaultTopC: Double {
        switch self {
        case .electric: return 450
        case .wood: return 450
        case .gas: return 400
        case .home: return 250
        }
    }

    var defaultBottomC: Double {
        switch self {
        case .electric: return 350
        case .wood: return 430
        case .gas: return 380
        case .home: return 240
        }
    }

    var defaultBakeSeconds: Int {
        switch self {
        case .electric: return 75
        case .wood: return 70
        case .gas: return 90
        case .home: return 420
        }
    }
}

enum CrustGoal: String, Codable, CaseIterable, Identifiable, Hashable {
    case canotto
    case stg
    case tonda
    case tegliaPala

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .canotto: return "Duże, napowietrzone ranty"
        case .stg: return "Klasyczny rant neapolitański"
        case .tonda: return "Cienki i chrupiący"
        case .tegliaPala: return "Puszysta i chrupiąca blacha"
        }
    }

    var polishDetail: String {
        switch self {
        case .canotto: return "Canotto / Contemporanea"
        case .stg: return "STG"
        case .tonda: return "Rzymska / Tonda"
        case .tegliaPala: return "Teglia / Pala"
        }
    }

    var pizzaStyle: PizzaStyle {
        switch self {
        case .canotto, .stg: return .neapolitan
        case .tonda: return .roman
        case .tegliaPala: return .teglia
        }
    }

    var pizzIcon: FermentoIconKind {
        switch self {
        case .canotto, .stg: return .cornicione
        case .tonda: return .peel
        case .tegliaPala: return .oven
        }
    }

    static func from(style: PizzaStyle) -> CrustGoal {
        switch style {
        case .neapolitan: return .stg
        case .roman: return .tonda
        case .allaPala, .teglia, .sfincione, .sicilian: return .tegliaPala
        }
    }
}

enum LeaveningKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case freshYeast
    case instantYeast
    case levain100
    case lievitoMadre
    /// Molino Grassi active dry sourdough powder with dry baker's yeast.
    case molinoGrassi

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .freshYeast: return "Drożdże świeże"
        case .instantYeast: return "Drożdże instant"
        case .levain100: return "Zakwas 100% hydracji"
        case .lievitoMadre: return "Lievito Madre (żywa pasta)"
        case .molinoGrassi: return "Molino Grassi Lievito Madre (suchy)"
        }
    }

    var shortName: String {
        switch self {
        case .freshYeast: return "świeże"
        case .instantYeast: return "instant"
        case .levain100: return "zakwas"
        case .lievitoMadre: return "LM"
        case .molinoGrassi: return "MG 0,7%"
        }
    }

    /// Typical baker's percentage used as a starting dose for a ~48 h cold ferment.
    var defaultPercent: Double {
        switch self {
        case .freshYeast: return 0.12
        case .instantYeast: return 0.04
        case .levain100: return 18
        case .lievitoMadre: return 12
        case .molinoGrassi: return 0.7 // dawka właściciela (opakowanie: 1–2%)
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

enum LievitoMadreStyle: String, Codable, CaseIterable, Identifiable, Hashable {
    case pastaMadre
    case licoli

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .pastaMadre: return "Pasta Madre stały"
        case .licoli: return "LiCoLi płynny"
        }
    }

    var defaultHydrationPercent: Double {
        switch self {
        case .pastaMadre: return 50
        case .licoli: return 100
        }
    }

    var refreshRatioLabel: String {
        switch self {
        case .pastaMadre: return "1 : 1 : 0,45"
        case .licoli: return "1 : 1 : 1"
        }
    }
}

enum PrefermentStyle: String, Codable, CaseIterable, Identifiable, Hashable {
    case direct
    case poolish
    case biga

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .direct: return "Ciasto bezpośrednie"
        case .poolish: return "Poolish"
        case .biga: return "Biga"
        }
    }

    var defaultHydrationPercent: Double {
        switch self {
        case .direct: return 0
        case .poolish: return 100
        case .biga: return 50
        }
    }

    var defaultFlourPercent: Double {
        switch self {
        case .direct: return 0
        case .poolish: return 30
        case .biga: return 40
        }
    }

    var defaultMaturationHours: Double {
        switch self {
        case .direct: return 0
        case .poolish: return 16
        case .biga: return 18
        }
    }
}

enum MixerKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case hand
    case planetary
    case spiral
    case fork

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .hand: return "Ręczne wyrabianie"
        case .planetary: return "Mikser planetarny"
        case .spiral: return "Mikser spiralny"
        case .fork: return "Mikser widłowy"
        }
    }

    /// Typical dough temperature rise from friction, in °C.
    var frictionC: Double {
        switch self {
        case .hand: return 2
        case .planetary: return 6
        case .spiral: return 8
        case .fork: return 7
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
    case mixPreferment
    case prefermentRest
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
        case .mixPreferment: return "Zrób preferment"
        case .prefermentRest: return "Dojrzewanie prefermentu"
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

    var pizzIcon: FermentoIconKind {
        switch self {
        case .mixPreferment, .prefermentRest, .addLeaven: return .levainJar
        case .autolyse, .addSalt, .addOil: return .flour
        case .fold, .bulkRest, .balling: return .doughBall
        case .fridgeIn, .temper: return .fermentation
        case .bake: return .peel
        }
    }

    var polishInstruction: String {
        switch self {
        case .mixPreferment:
            return "Odważ składniki prefermentu, wymieszaj według metody i przykryj do dojrzewania."
        case .prefermentRest:
            return "Nie ruszaj prefermentu. Sprawdź objętość, bąbelki i zapach przed ciastem właściwym."
        case .autolyse:
            return "Połącz mąkę z wodą bez soli i drożdży. Przykryj na 30–60 minut."
        case .addLeaven:
            return "Dodaj drożdże, zakwas albo dojrzały preferment i wyrabiaj do jednolitej masy."
        case .addSalt:
            return "Dodaj sól i wyrabiaj, aż ciasto znów będzie gładkie i sprężyste."
        case .addOil:
            return "Wlewaj oliwę cienkim strumieniem i wmasuj, aż całkowicie się wchłonie."
        case .fold:
            return "Wykonaj serię składań na blacie. Ciasto ma nabrać siły, nie ciepła."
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
        case .mixPreferment, .prefermentRest, .autolyse, .addLeaven, .addSalt, .addOil, .fold:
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
    var prefermentStyle: PrefermentStyle
    var prefermentFlourPercent: Double
    var bigaHydrationPercent: Double
    var prefermentHours: Double
    var isGolden: Bool
    var ovenKind: OvenKind
    var ovenTopC: Double
    var ovenBottomC: Double
    var crustGoal: CrustGoal
    var lievitoMadreStyle: LievitoMadreStyle
    var lievitoMadreHydrationPercent: Double
    var usesHybridYeast: Bool
    var hybridYeastPercent: Double
    var rinfrescoReserveGrams: Double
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
        prefermentStyle: PrefermentStyle = .direct,
        prefermentFlourPercent: Double? = nil,
        bigaHydrationPercent: Double = 50,
        prefermentHours: Double? = nil,
        isGolden: Bool = false,
        ovenKind: OvenKind = .electric,
        ovenTopC: Double = 450,
        ovenBottomC: Double = 350,
        crustGoal: CrustGoal? = nil,
        lievitoMadreStyle: LievitoMadreStyle = .pastaMadre,
        lievitoMadreHydrationPercent: Double? = nil,
        usesHybridYeast: Bool = false,
        hybridYeastPercent: Double = 0.03,
        rinfrescoReserveGrams: Double = 100,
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
        self.prefermentStyle = prefermentStyle
        self.prefermentFlourPercent = prefermentFlourPercent ?? prefermentStyle.defaultFlourPercent
        self.bigaHydrationPercent = min(max(bigaHydrationPercent, 44), 50)
        self.prefermentHours = prefermentHours ?? prefermentStyle.defaultMaturationHours
        self.isGolden = isGolden
        self.ovenKind = ovenKind
        self.ovenTopC = ovenTopC
        self.ovenBottomC = ovenBottomC
        self.crustGoal = crustGoal ?? CrustGoal.from(style: style)
        self.lievitoMadreStyle = lievitoMadreStyle
        self.lievitoMadreHydrationPercent = lievitoMadreHydrationPercent ?? lievitoMadreStyle.defaultHydrationPercent
        self.usesHybridYeast = usesHybridYeast
        self.hybridYeastPercent = hybridYeastPercent
        self.rinfrescoReserveGrams = rinfrescoReserveGrams
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var totalDoughGrams: Double {
        Double(ballCount) * ballWeightGrams
    }

    var usesBuiltPreferment: Bool {
        prefermentStyle != .direct && !leaveningKind.isPreferment
    }

    var prefermentHydrationPercent: Double {
        switch prefermentStyle {
        case .direct: return 0
        case .poolish: return 100
        case .biga: return min(max(bigaHydrationPercent, 44), 50)
        }
    }

    var usesLievitoMadre: Bool { leaveningKind == .lievitoMadre }

    /// Molino Grassi is an active dry powder, not a live starter that needs rinfresco.
    var usesMolinoGrassi: Bool { leaveningKind == .molinoGrassi }

    var effectiveLeavenHydration: Double? {
        if leaveningKind == .lievitoMadre {
            let raw = lievitoMadreStyle == .licoli ? 100 : min(max(lievitoMadreHydrationPercent, 45), 50)
            return raw / 100
        }
        return leaveningKind.prefermentHydration
    }
}

extension DoughRecipe {
    enum CodingKeys: String, CodingKey {
        case id, name, style, notes, isFavorite, ballCount, ballWeightGrams
        case hydrationPercent, saltPercent, oilPercent, sugarPercent
        case leaveningKind, leaveningPercent, targetFermentationHours, workflow
        case flourBlend, flourW, prefermentStyle, prefermentFlourPercent
        case bigaHydrationPercent, prefermentHours, isGolden, createdAt, updatedAt
        case ovenKind, ovenTopC, ovenBottomC, crustGoal
        case lievitoMadreStyle, lievitoMadreHydrationPercent, usesHybridYeast, hybridYeastPercent, rinfrescoReserveGrams
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        style = try c.decode(PizzaStyle.self, forKey: .style)
        notes = try c.decodeIfPresent(String.self, forKey: .notes) ?? ""
        isFavorite = try c.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
        ballCount = try c.decode(Int.self, forKey: .ballCount)
        ballWeightGrams = try c.decode(Double.self, forKey: .ballWeightGrams)
        hydrationPercent = try c.decode(Double.self, forKey: .hydrationPercent)
        saltPercent = try c.decode(Double.self, forKey: .saltPercent)
        oilPercent = try c.decodeIfPresent(Double.self, forKey: .oilPercent) ?? 0
        sugarPercent = try c.decodeIfPresent(Double.self, forKey: .sugarPercent) ?? 0
        leaveningKind = try c.decode(LeaveningKind.self, forKey: .leaveningKind)
        leaveningPercent = try c.decode(Double.self, forKey: .leaveningPercent)
        targetFermentationHours = try c.decode(Double.self, forKey: .targetFermentationHours)
        workflow = try c.decode(FermentWorkflow.self, forKey: .workflow)
        flourBlend = try c.decode([FlourBlendItem].self, forKey: .flourBlend)
        flourW = try c.decodeIfPresent(Double.self, forKey: .flourW) ?? 270
        prefermentStyle = try c.decodeIfPresent(PrefermentStyle.self, forKey: .prefermentStyle) ?? .direct
        prefermentFlourPercent = try c.decodeIfPresent(Double.self, forKey: .prefermentFlourPercent) ?? prefermentStyle.defaultFlourPercent
        bigaHydrationPercent = try c.decodeIfPresent(Double.self, forKey: .bigaHydrationPercent) ?? 50
        prefermentHours = try c.decodeIfPresent(Double.self, forKey: .prefermentHours) ?? prefermentStyle.defaultMaturationHours
        isGolden = try c.decodeIfPresent(Bool.self, forKey: .isGolden) ?? false
        ovenKind = try c.decodeIfPresent(OvenKind.self, forKey: .ovenKind) ?? .electric
        ovenTopC = try c.decodeIfPresent(Double.self, forKey: .ovenTopC) ?? 450
        ovenBottomC = try c.decodeIfPresent(Double.self, forKey: .ovenBottomC) ?? 350
        crustGoal = try c.decodeIfPresent(CrustGoal.self, forKey: .crustGoal) ?? CrustGoal.from(style: style)
        lievitoMadreStyle = try c.decodeIfPresent(LievitoMadreStyle.self, forKey: .lievitoMadreStyle) ?? .pastaMadre
        lievitoMadreHydrationPercent = try c.decodeIfPresent(Double.self, forKey: .lievitoMadreHydrationPercent) ?? lievitoMadreStyle.defaultHydrationPercent
        usesHybridYeast = try c.decodeIfPresent(Bool.self, forKey: .usesHybridYeast) ?? false
        hybridYeastPercent = try c.decodeIfPresent(Double.self, forKey: .hybridYeastPercent) ?? 0.03
        rinfrescoReserveGrams = try c.decodeIfPresent(Double.self, forKey: .rinfrescoReserveGrams) ?? 100
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? Date()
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

struct DoughBox: Codable, Hashable, Identifiable {
    var id: UUID
    var number: Int
    var flourLabel: String
    var hours: Double
    var ballCount: Int
    var usedBalls: Int

    init(id: UUID = UUID(), number: Int, flourLabel: String, hours: Double, ballCount: Int, usedBalls: Int = 0) {
        self.id = id
        self.number = number
        self.flourLabel = flourLabel
        self.hours = hours
        self.ballCount = ballCount
        self.usedBalls = min(max(usedBalls, 0), ballCount)
    }

    var remainingBalls: Int { max(ballCount - usedBalls, 0) }
    var isEmpty: Bool { remainingBalls == 0 }

    var title: String {
        "Kuweta #\(number) · \(flourLabel) · \(Int(hours.rounded()))h · \(ballCount) kulek"
    }
}

enum ShiftOutcome: String, Codable, CaseIterable, Identifiable, Hashable {
    case hardRim
    case slightlyOver
    case underproofed
    case perfect

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .hardRim: return "Za twardy rant"
        case .slightlyOver: return "Lekko przerośnięte"
        case .underproofed: return "Za mało wyrosły"
        case .perfect: return "Petarda"
        }
    }
}

struct KitchenPreset: Codable, Hashable, Identifiable {
    var id: UUID
    var name: String
    var ambientC: Double
    var flourC: Double
    var fridgeC: Double

    init(id: UUID = UUID(), name: String, ambientC: Double, flourC: Double, fridgeC: Double) {
        self.id = id
        self.name = name
        self.ambientC = ambientC
        self.flourC = flourC
        self.fridgeC = fridgeC
    }

    static let builtIn: [KitchenPreset] = [
        KitchenPreset(name: "Standard 22°C", ambientC: 22, flourC: 20, fridgeC: 4),
        KitchenPreset(name: "Zima 19°C", ambientC: 19, flourC: 17, fridgeC: 4),
        KitchenPreset(name: "Lato 28°C", ambientC: 28, flourC: 26, fridgeC: 5),
        KitchenPreset(name: "Przy piecu 32°C", ambientC: 32, flourC: 28, fridgeC: 5)
    ]
}

struct BakeReview: Codable, Hashable {
    var photoFileName: String?
    var cornicione: Int
    var extensibility: Int
    var crispness: Int
    var fermentationAccuracy: Int
    var notes: String
    var reviewedAt: Date

    init(
        photoFileName: String? = nil,
        cornicione: Int = 3,
        extensibility: Int = 3,
        crispness: Int = 3,
        fermentationAccuracy: Int = 3,
        notes: String = "",
        reviewedAt: Date = Date()
    ) {
        self.photoFileName = photoFileName
        self.cornicione = min(max(cornicione, 1), 5)
        self.extensibility = min(max(extensibility, 1), 5)
        self.crispness = min(max(crispness, 1), 5)
        self.fermentationAccuracy = min(max(fermentationAccuracy, 1), 5)
        self.notes = notes
        self.reviewedAt = reviewedAt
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
    var bakeReview: BakeReview?
    var boxes: [DoughBox]
    var shiftOutcome: ShiftOutcome?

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
        alarmIDs: [String] = [],
        bakeReview: BakeReview? = nil,
        boxes: [DoughBox] = [],
        shiftOutcome: ShiftOutcome? = nil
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
        self.bakeReview = bakeReview
        self.boxes = boxes
        self.shiftOutcome = shiftOutcome
    }

    var remainingBalls: Int {
        boxes.reduce(0) { $0 + $1.remainingBalls }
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

extension DoughBatch {
    enum CodingKeys: String, CodingKey {
        case id, recipeID, name, recipe, startedAt, steps, log, status, archivedAt, alarmIDs, bakeReview, boxes, shiftOutcome
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        recipeID = try c.decodeIfPresent(UUID.self, forKey: .recipeID)
        name = try c.decode(String.self, forKey: .name)
        recipe = try c.decode(DoughRecipe.self, forKey: .recipe)
        startedAt = try c.decode(Date.self, forKey: .startedAt)
        steps = try c.decode([GuideStep].self, forKey: .steps)
        log = try c.decodeIfPresent([FermentationLogEntry].self, forKey: .log) ?? []
        status = try c.decodeIfPresent(BatchStatus.self, forKey: .status) ?? .active
        archivedAt = try c.decodeIfPresent(Date.self, forKey: .archivedAt)
        alarmIDs = try c.decodeIfPresent([String].self, forKey: .alarmIDs) ?? []
        bakeReview = try c.decodeIfPresent(BakeReview.self, forKey: .bakeReview)
        boxes = try c.decodeIfPresent([DoughBox].self, forKey: .boxes) ?? []
        shiftOutcome = try c.decodeIfPresent(ShiftOutcome.self, forKey: .shiftOutcome)
    }
}

struct FlourRecord: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var mill: String
    var country: String
    var typeLabel: String
    var strengthW: Double
    var wRange: String
    var wIsEstimated: Bool
    var proteinPercent: Double?
    var hydrationMin: Double
    var hydrationMax: Double
    var fermentHoursMin: Double
    var fermentHoursMax: Double
    var tips: String
    var pricePerKgPLN: Double?
    var isCustom: Bool
    var plRatio: Double?

    init(
        id: String,
        name: String,
        mill: String,
        country: String,
        typeLabel: String,
        strengthW: Double,
        wRange: String? = nil,
        wIsEstimated: Bool = false,
        proteinPercent: Double?,
        hydrationMin: Double,
        hydrationMax: Double,
        fermentHoursMin: Double,
        fermentHoursMax: Double,
        tips: String,
        pricePerKgPLN: Double? = nil,
        isCustom: Bool = false,
        plRatio: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.mill = mill
        self.country = country
        self.typeLabel = typeLabel
        self.strengthW = strengthW
        self.wRange = wRange ?? "\(Int(strengthW.rounded()))"
        self.wIsEstimated = wIsEstimated
        self.proteinPercent = proteinPercent
        self.hydrationMin = hydrationMin
        self.hydrationMax = hydrationMax
        self.fermentHoursMin = fermentHoursMin
        self.fermentHoursMax = fermentHoursMax
        self.tips = tips
        self.pricePerKgPLN = pricePerKgPLN
        self.isCustom = isCustom
        self.plRatio = plRatio
    }

    var proteinLabel: String {
        guard let proteinPercent else { return "—" }
        return TimeFormat.percent(proteinPercent)
    }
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
    var plans: [ProductionPlan]?
    var kitchenPresets: [KitchenPreset]?
    var activePresetID: UUID?
    var ovenProfiles: [OvenProfile]?
    var activeOvenID: UUID?
    var mixerCapacityKg: Double?
}

struct OvenProfile: Codable, Hashable, Identifiable {
    var id: UUID
    var name: String
    var kind: OvenKind
    var topC: Double
    var bottomC: Double
    var bakeSeconds: Int

    init(id: UUID = UUID(), name: String, kind: OvenKind = .electric, topC: Double, bottomC: Double, bakeSeconds: Int) {
        self.id = id
        self.name = name
        self.kind = kind
        self.topC = topC
        self.bottomC = bottomC
        self.bakeSeconds = bakeSeconds
    }

    enum CodingKeys: String, CodingKey {
        case id, name, kind, topC, bottomC, bakeSeconds
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        kind = try c.decodeIfPresent(OvenKind.self, forKey: .kind) ?? .electric
        topC = try c.decode(Double.self, forKey: .topC)
        bottomC = try c.decode(Double.self, forKey: .bottomC)
        bakeSeconds = try c.decode(Int.self, forKey: .bakeSeconds)
    }

    static let builtIn: [OvenProfile] = [
        OvenProfile(name: "Piec elektryczny 450/350", kind: .electric, topC: 450, bottomC: 350, bakeSeconds: 75),
        OvenProfile(name: "Elektryczny 320/300", kind: .electric, topC: 320, bottomC: 300, bakeSeconds: 240),
        OvenProfile(name: "Piec opalany drewnem", kind: .wood, topC: 450, bottomC: 430, bakeSeconds: 70),
        OvenProfile(name: "Piec gazowy", kind: .gas, topC: 400, bottomC: 380, bakeSeconds: 90),
        OvenProfile(name: "Piekarnik domowy", kind: .home, topC: 250, bottomC: 240, bakeSeconds: 420)
    ]
}

enum PolishFormat {
    static let locale = Locale(identifier: "pl_PL")

    static func decimal(_ value: Double, digits: Int) -> String {
        String(format: "%.\(digits)f", locale: locale, value)
    }

    static func signed(_ value: Double, digits: Int) -> String {
        String(format: "%+.\(digits)f", locale: locale, value)
    }

    static func celsius(_ value: Double, digits: Int = 1) -> String {
        decimal(value, digits: digits) + "°C"
    }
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
            return "Teraz"
        }
        if interval < 0 {
            return "Spóźnione o \(duration(abs(interval)))"
        }
        return "Za \(duration(interval))"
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
        if value >= 10_000 {
            return PolishFormat.decimal(value / 1000, digits: 2) + " kg"
        }
        if value >= 100 {
            return String(format: "%.0f g", value.rounded())
        }
        if value >= 10 {
            return PolishFormat.decimal(value, digits: 1) + " g"
        }
        return PolishFormat.decimal(value, digits: 2) + " g"
    }

    static func percent(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "%.0f%%", value)
        }
        return PolishFormat.decimal(value, digits: 1) + "%"
    }
}
