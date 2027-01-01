import Foundation

private struct FlourJSON: Codable {
    var id: String
    var name: String
    var mill: String
    var country: String
    var type: String
    var wStrength: Double
    var wRange: String
    var wIsEstimated: Bool
    var proteinPercent: Double?
    var hydrationMin: Double
    var hydrationMax: Double
    var fermentationMinHours: Double
    var fermentationMaxHours: Double
    var notesPL: String
}

enum FlourAtlas {
    static let pinnedIDs = ["caputo-saccorosso", "caputo-pizzeria"]

    static let bundled: [FlourRecord] = loadBundled()

    static var all: [FlourRecord] { bundled }

    static func loadBundled() -> [FlourRecord] {
        let url = Bundle.main.url(forResource: "global-pizza-flours", withExtension: "json")
            ?? Bundle(for: BundleToken.self).url(forResource: "global-pizza-flours", withExtension: "json")
        guard let url, let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode([FlourJSON].self, from: data) else {
            return fallback
        }
        return decoded.map {
            FlourRecord(
                id: $0.id,
                name: $0.name,
                mill: $0.mill,
                country: $0.country,
                typeLabel: $0.type,
                strengthW: $0.wStrength,
                wRange: $0.wRange,
                wIsEstimated: $0.wIsEstimated,
                proteinPercent: $0.proteinPercent,
                hydrationMin: $0.hydrationMin,
                hydrationMax: $0.hydrationMax,
                fermentHoursMin: $0.fermentationMinHours,
                fermentHoursMax: $0.fermentationMaxHours,
                tips: $0.notesPL
            )
        }
    }

    static func flour(id: String, extras: [FlourRecord] = []) -> FlourRecord? {
        (extras + bundled).first { $0.id == id }
    }

    static func catalog(custom: [FlourRecord]) -> [FlourRecord] {
        let pinned = pinnedIDs.compactMap { id in bundled.first { $0.id == id } }
        let rest = bundled.filter { !pinnedIDs.contains($0.id) }
        return custom + pinned + rest
    }

    static func search(_ query: String, country: String?, minW: Double?, custom: [FlourRecord] = []) -> [FlourRecord] {
        catalog(custom: custom).filter { flour in
            let matchesQuery: Bool
            if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                matchesQuery = true
            } else {
                let q = query.lowercased()
                matchesQuery = flour.name.lowercased().contains(q)
                    || flour.mill.lowercased().contains(q)
                    || flour.typeLabel.lowercased().contains(q)
                    || flour.country.lowercased().contains(q)
            }
            let matchesCountry: Bool
            if country == nil || country == "Wszystkie" {
                matchesCountry = true
            } else if country == "Własne" {
                matchesCountry = flour.isCustom
            } else {
                matchesCountry = flour.country == country
            }
            let matchesW = minW == nil || flour.strengthW >= (minW ?? 0)
            return matchesQuery && matchesCountry && matchesW
        }
    }

    static var countries: [String] {
        ["Wszystkie", "Włochy", "Polska", "USA", "Własne"]
    }

    static let fallback: [FlourRecord] = [
        FlourRecord(id: "caputo-pizzeria", name: "Pizzeria (worek niebieski)", mill: "Mulino Caputo", country: "Włochy", typeLabel: "Tipo 00", strengthW: 270, wRange: "260–280", proteinPercent: 12.5, hydrationMin: 58, hydrationMax: 65, fermentHoursMin: 8, fermentHoursMax: 48, tips: "Niebieski worek Caputo."),
        FlourRecord(id: "caputo-saccorosso", name: "Saccorosso (worek czerwony)", mill: "Mulino Caputo", country: "Włochy", typeLabel: "Tipo 00", strengthW: 310, wRange: "300–320", proteinPercent: 13, hydrationMin: 60, hydrationMax: 70, fermentHoursMin: 24, fermentHoursMax: 96, tips: "Czerwony worek Caputo.")
    ]
}

private final class BundleToken {}

enum WBlender {
    struct Mix: Equatable {
        var percents: [Double]
        var grams: [Double]
        var achievedW: Double
    }

    static func blend(flours: [FlourRecord], targetW: Double, totalGrams: Double) -> Mix? {
        let usable = flours.filter { $0.strengthW > 0 }
        guard usable.count >= 2, usable.count <= 3 else { return nil }
        if usable.count == 2 {
            return blendTwo(usable[0], usable[1], targetW: targetW, totalGrams: totalGrams)
        }
        return blendThree(usable[0], usable[1], usable[2], targetW: targetW, totalGrams: totalGrams)
    }

    private static func blendTwo(_ a: FlourRecord, _ b: FlourRecord, targetW: Double, totalGrams: Double) -> Mix? {
        let denom = a.strengthW - b.strengthW
        guard abs(denom) > 0.1 else { return nil }
        let pA = (targetW - b.strengthW) / denom
        guard pA >= -0.001, pA <= 1.001 else { return nil }
        let p = min(max(pA, 0), 1)
        let percents = [p * 100, (1 - p) * 100]
        return Mix(
            percents: percents,
            grams: percents.map { totalGrams * $0 / 100 },
            achievedW: p * a.strengthW + (1 - p) * b.strengthW
        )
    }

    private static func blendThree(_ a: FlourRecord, _ b: FlourRecord, _ c: FlourRecord, targetW: Double, totalGrams: Double) -> Mix? {
        var best: Mix?
        var bestScore = Double.greatestFiniteMagnitude
        for i in 0...100 {
            let pC = Double(i) / 100
            let remain = 1 - pC
            if remain <= 0.001 { continue }
            let denom = a.strengthW - b.strengthW
            guard abs(denom) > 0.1 else { continue }
            let pA = (targetW - pC * c.strengthW - remain * b.strengthW) / denom
            let pB = remain - pA
            guard pA >= -0.001, pB >= -0.001 else { continue }
            let pa = max(pA, 0)
            let pb = max(pB, 0)
            let achieved = pa * a.strengthW + pb * b.strengthW + pC * c.strengthW
            let score = abs(achieved - targetW) + (pa < 0.02 || pb < 0.02 || pC < 0.02 ? 0.4 : 0)
            if score < bestScore {
                bestScore = score
                let percents = [pa * 100, pb * 100, pC * 100]
                best = Mix(percents: percents, grams: percents.map { totalGrams * $0 / 100 }, achievedW: achieved)
            }
        }
        return best
    }
}
