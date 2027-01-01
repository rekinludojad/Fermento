import Foundation

enum CrustStyle: String, CaseIterable, Identifiable, Hashable {
    case canotto
    case classic
    case thin

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .canotto: return "Canotto"
        case .classic: return "Klasyk"
        case .thin: return "Cienki"
        }
    }

    /// Grams per square centimetre of pizza surface, tuned to real pizzaiolo ball weights.
    var gramsPerSquareCm: Double {
        switch self {
        case .canotto: return 0.38
        case .classic: return 0.335
        case .thin: return 0.24
        }
    }
}

struct EmergencyDoughPlan: Equatable {
    var recipe: DoughRecipe
    var hours: Double
    var targetDoughC: Double
    var waterC: Double
    var iceGrams: Double
    var coldWaterGrams: Double
    var yeastGrams: Double
    var note: String
}

enum EmergencyDoughMath {
    static let hourChoices: [Double] = [4, 5, 6, 7, 8]

    /// Same-day dough for a busy night: more yeast, warmer DDT, optional malt and oil, no cold ferment.
    static func plan(
        hours: Double,
        ballCount: Int = 12,
        ballWeightGrams: Double = 270,
        leavening: LeaveningKind = .freshYeast,
        includeMaltAndOil: Bool = true,
        roomC: Double = 24,
        flourC: Double = 22,
        mixer: MixerKind = .spiral,
        coldWaterC: Double = 12
    ) -> EmergencyDoughPlan {
        let clampedHours = min(max(hours, 4), 8)
        let t = (clampedHours - 4) / 4
        let yeast: Double
        switch leavening {
        case .freshYeast:
            yeast = 1.2 - t * 0.7
        case .instantYeast:
            yeast = 0.40 - t * 0.20
        case .levain100:
            yeast = 28 - t * 8
        case .lievitoMadre:
            yeast = 20 - t * 6
        case .molinoGrassi:
            yeast = LeaveningKind.molinoGrassi.defaultPercent
        }

        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.name = "Dokrętka awaryjna \(Int(clampedHours)) h"
        recipe.notes = "Ciasto na dziś: wyższa dawka drożdży, cieplejsza woda, fermentacja w temperaturze pokojowej bez lodówki."
        recipe.ballCount = BallCountMath.clamp(ballCount)
        recipe.ballWeightGrams = ballWeightGrams
        recipe.hydrationPercent = includeMaltAndOil ? 63 : 62
        recipe.saltPercent = 2.6
        recipe.oilPercent = includeMaltAndOil ? 1.5 : 0
        recipe.sugarPercent = includeMaltAndOil ? 0.5 : 0
        recipe.leaveningKind = leavening.isPreferment ? .freshYeast : leavening
        recipe.leaveningPercent = leavening.isPreferment ? (1.2 - t * 0.7) : yeast
        recipe.targetFermentationHours = clampedHours
        recipe.workflow = .roomTemperature
        recipe.prefermentStyle = .direct
        recipe.prefermentFlourPercent = 0
        recipe.prefermentHours = 0
        recipe.isGolden = false
        recipe.isFavorite = false

        let targetDoughC = 28 - t * 2
        let scaled = DoughMath.scale(recipe)
        let ddt = DDTMath.calculate(
            DDTInput(
                targetDoughC: targetDoughC,
                roomC: roomC,
                flourC: flourC,
                mixer: mixer,
                waterGrams: scaled.totalWaterGrams,
                coldWaterC: coldWaterC
            )
        )
        let note: String
        if includeMaltAndOil {
            note = "Słód i oliwa trzymają miękisz i kolor przy krótkiej fermentacji. Nie wkładaj ciasta do lodówki."
        } else {
            note = "Bez dodatków: pilnuj temperatury ciasta po wyrobieniu i nie schładzaj partii."
        }
        return EmergencyDoughPlan(
            recipe: recipe,
            hours: clampedHours,
            targetDoughC: targetDoughC,
            waterC: ddt.requiredWaterC,
            iceGrams: ddt.iceGrams,
            coldWaterGrams: ddt.coldWaterGrams,
            yeastGrams: scaled.yeastGrams,
            note: note
        )
    }
}

struct TraySizingPlan: Equatable {
    var diameterCm: Double
    var crust: CrustStyle
    var ballWeightGrams: Double
    var ballsPerTray: Int
    var columns: Int
    var rows: Int
    var traysNeeded: Int
    var proofedDiameterCm: Double
}

enum TraySizingMath {
    static let trayWidthCm = 60.0
    static let trayDepthCm = 40.0
    static let diameterChoices: [Double] = [30, 32, 34]

    static func plan(diameterCm: Double, crust: CrustStyle, ballCount: Int) -> TraySizingPlan {
        let diameter = min(max(diameterCm, 24), 40)
        let area = Double.pi * pow(diameter / 2, 2)
        let weight = (area * crust.gramsPerSquareCm).rounded()
        let proofed = proofedDiameterCm(ballWeightGrams: weight, crust: crust)
        let spacing = proofed + 1.2
        let columns = max(Int(floor(trayWidthCm / spacing)), 1)
        let rows = max(Int(floor(trayDepthCm / spacing)), 1)
        let perTray = columns * rows
        let trays = Int(ceil(Double(max(ballCount, 1)) / Double(perTray)))
        return TraySizingPlan(
            diameterCm: diameter,
            crust: crust,
            ballWeightGrams: weight,
            ballsPerTray: perTray,
            columns: columns,
            rows: rows,
            traysNeeded: trays,
            proofedDiameterCm: proofed
        )
    }

    static func proofedDiameterCm(ballWeightGrams: Double, crust: CrustStyle) -> Double {
        let density = 1.05
        let volume = max(ballWeightGrams, 40) / density
        let radius = pow((3 * volume) / (4 * Double.pi), 1.0 / 3.0)
        let fresh = radius * 2
        let rise: Double
        switch crust {
        case .canotto: rise = 1.58
        case .classic: rise = 1.50
        case .thin: rise = 1.40
        }
        return fresh * rise
    }
}

enum LeftoverProduct: String, CaseIterable, Identifiable, Hashable {
    case focaccia
    case panuozzo
    case grissini

    var id: String { rawValue }

    var polishName: String {
        switch self {
        case .focaccia: return "Focaccia"
        case .panuozzo: return "Panuozzo"
        case .grissini: return "Grissini"
        }
    }
}

struct LeftoverConversion: Equatable, Identifiable {
    var id: String { product.rawValue }
    var product: LeftoverProduct
    var rank: Int
    var doughGrams: Double
    var pieces: Int
    var proofMinutes: Int
    var topC: Double
    var bottomC: Double
    var bakeMinutes: Int
    var note: String
}

enum LeftoverConverterMath {
    static func convert(balls: Int, ballWeightGrams: Double, ageHours: Double) -> [LeftoverConversion] {
        let count = max(balls, 1)
        let weight = max(ballWeightGrams, 80)
        let total = Double(count) * weight
        let age = max(ageHours, 4)

        let focacciaProof = age >= 90 ? 35 : (age >= 48 ? 50 : 80)
        let panuozzoProof = age >= 90 ? 25 : (age >= 48 ? 40 : 70)
        let grissiniProof = age >= 90 ? 15 : (age >= 48 ? 25 : 40)

        var items: [LeftoverConversion] = [
            LeftoverConversion(
                product: .focaccia,
                rank: age >= 72 ? 1 : 2,
                doughGrams: total,
                pieces: max(Int(ceil(total / 800)), 1),
                proofMinutes: focacciaProof,
                topC: 230,
                bottomC: 220,
                bakeMinutes: 20,
                note: age >= 90
                    ? "Stare ciasto ładnie wypełnia blaszkę. Rozciągnij delikatnie, nie wyrabiaj od nowa."
                    : "Rozłóż na oliwie, zrób dołki i daj ciastu wrócić do życia przed wypiekiem."
            ),
            LeftoverConversion(
                product: .panuozzo,
                rank: age >= 90 ? 3 : 1,
                doughGrams: total,
                pieces: count,
                proofMinutes: panuozzoProof,
                topC: 280,
                bottomC: 260,
                bakeMinutes: 6,
                note: age >= 90
                    ? "Przy 96 h rant bywa słabszy: piecz krótko i nie rozciągaj na siłę."
                    : "Każda kulka daje jedną kanapkę. Rozciągnij owal, zostaw rant i piecz na kamieniu."
            ),
            LeftoverConversion(
                product: .grissini,
                rank: age >= 90 ? 2 : 3,
                doughGrams: total,
                pieces: max(Int((total / 25).rounded()), count),
                proofMinutes: grissiniProof,
                topC: 190,
                bottomC: 180,
                bakeMinutes: 14,
                note: "Najpewniejsze wykorzystanie zmęczonego ciasta. Cienkie paluchy, oliwa i sól na wierzch."
            )
        ]
        items.sort { $0.rank < $1.rank }
        return items
    }
}

struct TrainingCheckpoint: Identifiable, Equatable {
    var id: String
    var title: String
    var value: String
    var detail: String
}

enum KitchenTrainingMath {
    static func checkpoints(recipe: DoughRecipe?) -> [TrainingCheckpoint] {
        let hydration = recipe.map { TimeFormat.percent($0.hydrationPercent) } ?? "62%"
        let balls = recipe.map { "\($0.ballCount) × \(TimeFormat.grams($0.ballWeightGrams))" } ?? "kule według receptury"
        return [
            TrainingCheckpoint(
                id: "windowpane",
                title: "Test szyby",
                value: "OKNO",
                detail: "Rozciągnij kawałek ciasta. Jeśli widać światło i błona się nie rwie, gluten jest gotowy."
            ),
            TrainingCheckpoint(
                id: "temp",
                title: "Temperatura po wyrobieniu",
                value: "23–25°C",
                detail: "Zmierz ciasto zaraz po dzieży. Powyżej 26°C gluten się przegrzewa i ciasto słabnie."
            ),
            TrainingCheckpoint(
                id: "mixer",
                title: "Kiedy zatrzymać spiralę",
                value: "STOP",
                detail: "Zatrzymaj mikser, gdy ciasto odchodzi od ścianek, jest gładkie i sprężyste. Nie dokręcaj na sucho."
            ),
            TrainingCheckpoint(
                id: "salt",
                title: "Sól po autolizie",
                value: recipe.map { TimeFormat.percent($0.saltPercent) } ?? "2,8%",
                detail: "Sól wchodzi po odpoczynku mąki. Wyrób do wchłonięcia, potem dopiero oliwa jeśli jest w recepturze."
            ),
            TrainingCheckpoint(
                id: "hydration",
                title: "Hydracja tej partii",
                value: hydration,
                detail: "Woda jest w gramach na karcie. Nie dolewaj „na oko”, jeśli ciasto klei się tylko na początku."
            ),
            TrainingCheckpoint(
                id: "balls",
                title: "Kulkowanie",
                value: balls,
                detail: "Kula ma być napięta z wierzchu i zamknięta od spodu. Luźna kula rozlewa się w kuwecie."
            )
        ]
    }
}
