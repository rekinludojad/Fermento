import Foundation

struct KreatorBrief: Equatable {
    var ballCount: Int?
    var ballWeightGrams: Double?
    var crustGoal: CrustGoal?
    var ovenKind: OvenKind?
    var ovenTopC: Double?
    var ovenBottomC: Double?
    var hours: Double?
    var flours: [FlourRecord]
    var leavening: LeaveningKind?
    var method: PrefermentStyle?

    var isEmpty: Bool {
        ballCount == nil
            && ballWeightGrams == nil
            && crustGoal == nil
            && ovenKind == nil
            && ovenTopC == nil
            && ovenBottomC == nil
            && hours == nil
            && flours.isEmpty
            && leavening == nil
            && method == nil
    }
}

enum KreatorBriefParser {
    static func parse(_ text: String, extras: [FlourRecord] = []) -> KreatorBrief {
        let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let folded = fold(raw)
        var brief = KreatorBrief(
            ballCount: nil,
            ballWeightGrams: nil,
            crustGoal: nil,
            ovenKind: nil,
            ovenTopC: nil,
            ovenBottomC: nil,
            hours: nil,
            flours: [],
            leavening: nil,
            method: nil
        )
        guard !folded.isEmpty else { return brief }

        if let match = firstMatch(#"(\d+)\s*kul"#, in: folded) {
            brief.ballCount = Int(match)
        }
        if let match = firstMatch(#"(\d+(?:[.,]\d+)?)\s*g\b"#, in: folded) {
            brief.ballWeightGrams = Double(match.replacingOccurrences(of: ",", with: "."))
        }
        brief.hours = fermentationHours(in: folded)

        if let pair = ovenPair(in: folded) {
            brief.ovenTopC = pair.top
            brief.ovenBottomC = pair.bottom
        }

        if folded.contains("drewn") {
            brief.ovenKind = .wood
        } else if folded.contains("gaz") {
            brief.ovenKind = .gas
        } else if folded.contains("domow") || folded.contains("piekarnik") {
            brief.ovenKind = .home
        } else if folded.contains("elektr") || brief.ovenTopC != nil {
            brief.ovenKind = .electric
        }

        if folded.contains("duze rant") || folded.contains("canotto") || folded.contains("contempor") || folded.contains("napowietrz") {
            brief.crustGoal = .canotto
        } else if folded.contains("stg") || folded.contains("klasyczn") {
            brief.crustGoal = .stg
        } else if folded.contains("tonda") || folded.contains("rzymsk") || folded.contains("cienk") || folded.contains("chrupi") {
            brief.crustGoal = .tonda
        } else if folded.contains("teglia") || folded.contains("pala") || folded.contains("blach") || folded.contains("puszyst") {
            brief.crustGoal = .tegliaPala
        }

        if folded.contains("molino grassi") {
            brief.leavening = .molinoGrassi
        } else if folded.contains("zakwas") || folded.contains("levain") {
            brief.leavening = .levain100
        } else if folded.contains("lievito") || folded.contains("madre") {
            brief.leavening = .lievitoMadre
        } else if folded.contains("instant") {
            brief.leavening = .instantYeast
        } else if folded.contains("drozd") || folded.contains("swiez") {
            brief.leavening = .freshYeast
        }

        if folded.contains("biga") {
            brief.method = .biga
        } else if folded.contains("poolish") {
            brief.method = .poolish
        } else if folded.contains("bezposred") {
            brief.method = .direct
        }

        brief.flours = matchedFlours(in: folded, extras: extras)
        return brief
    }

    static func apply(_ brief: KreatorBrief, to recipe: DoughRecipe) -> DoughRecipe {
        var next = recipe
        if let ballCount = brief.ballCount {
            next.ballCount = BallCountMath.clamp(ballCount)
        }
        if let weight = brief.ballWeightGrams {
            next.ballWeightGrams = min(max(weight, 80), 1200)
        }
        if let goal = brief.crustGoal {
            next.crustGoal = goal
            next.style = goal.pizzaStyle
        }
        if let kind = brief.ovenKind {
            next.ovenKind = kind
            if brief.ovenTopC == nil { next.ovenTopC = kind.defaultTopC }
            if brief.ovenBottomC == nil { next.ovenBottomC = kind.defaultBottomC }
        }
        if let top = brief.ovenTopC { next.ovenTopC = top }
        if let bottom = brief.ovenBottomC { next.ovenBottomC = bottom }
        if let hours = brief.hours {
            next.targetFermentationHours = FermentationDuration.clamp(hours)
        }
        if let leavening = brief.leavening {
            let changedLeavening = next.leaveningKind != leavening
            next.leaveningKind = leavening
            if changedLeavening {
                next.leaveningPercent = leavening.defaultPercent
            }
            // Live LM and the Molino Grassi dry powder are not built biga/poolish preferments.
            // A method can still be selected explicitly in the same brief below.
            if leavening == .lievitoMadre || leavening == .molinoGrassi {
                next.prefermentStyle = .direct
            }
        }
        if let method = brief.method, brief.leavening?.isPreferment != true {
            next.prefermentStyle = method
            next.prefermentFlourPercent = method.defaultFlourPercent
            next.prefermentHours = method.defaultMaturationHours
        }
        if !brief.flours.isEmpty {
            let limited = Array(brief.flours.prefix(4))
            let even = 100 / Double(limited.count)
            next.flourBlend = limited.map {
                FlourBlendItem(flourID: $0.id, name: $0.name, percent: even)
            }
        }
        next.name = KreatorMath.generatedName(for: next)
        return next
    }


    private static func fermentationHours(in folded: String) -> Double? {
        let pattern = #"(\d+(?:[.,]\d+)?)\s*(dni|doby|dobe|godzin|godziny|godzina|godz|h)\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: folded, range: NSRange(folded.startIndex..., in: folded)),
              let valueRange = Range(match.range(at: 1), in: folded),
              let unitRange = Range(match.range(at: 2), in: folded),
              let value = Double(folded[valueRange].replacingOccurrences(of: ",", with: ".")) else {
            return nil
        }
        let unit = String(folded[unitRange])
        return FermentationDuration.clamp(value * (["dni", "doby", "dobe"].contains(unit) ? 24 : 1))
    }

    private static func matchedFlours(in folded: String, extras: [FlourRecord]) -> [FlourRecord] {
        let catalog = FlourAtlas.catalog(custom: extras)
        var hits: [(Int, FlourRecord)] = []
        var usedTokens = Set<String>()
        for flour in catalog {
            let name = fold(flour.name)
            let tokens = name.split(separator: " ").map(String.init).filter { $0.count >= 4 && $0 != "worek" && $0 != "farina" }
            if containsWord(name, in: folded), !usedTokens.contains(name) {
                hits.append((indexOf(name, in: folded), flour))
                usedTokens.insert(name)
                tokens.forEach { usedTokens.insert($0) }
                continue
            }
            guard let token = tokens.first(where: { containsWord($0, in: folded) && !usedTokens.contains($0) }) else { continue }
            usedTokens.insert(token)
            hits.append((indexOf(token, in: folded), flour))
        }
        var seen = Set<String>()
        return hits.sorted { $0.0 < $1.0 }.compactMap { _, flour in
            guard seen.insert(flour.id).inserted else { return nil }
            return flour
        }
    }

    private static func ovenPair(in folded: String) -> (top: Double, bottom: Double)? {
        let patterns = [
            #"(\d{3})\s*/\s*(\d{3})"#,
            #"(\d{3})\s*(?:°|c)?\s*gora.*?(\d{3})\s*(?:°|c)?\s*dol"#
        ]
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern) else { continue }
            let range = NSRange(folded.startIndex..., in: folded)
            if let match = regex.firstMatch(in: folded, range: range), match.numberOfRanges == 3,
               let topRange = Range(match.range(at: 1), in: folded),
               let bottomRange = Range(match.range(at: 2), in: folded),
               let top = Double(folded[topRange]),
               let bottom = Double(folded[bottomRange]) {
                return (top, bottom)
            }
        }
        return nil
    }

    private static func firstMatch(_ pattern: String, in folded: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return nil }
        let range = NSRange(folded.startIndex..., in: folded)
        guard let match = regex.firstMatch(in: folded, range: range),
              let valueRange = Range(match.range(at: 1), in: folded) else { return nil }
        return String(folded[valueRange])
    }

    private static func containsWord(_ word: String, in folded: String) -> Bool {
        let pattern = #"\b\#(NSRegularExpression.escapedPattern(for: word))\b"#
        return folded.range(of: pattern, options: .regularExpression) != nil
    }

    private static func indexOf(_ word: String, in folded: String) -> Int {
        guard let range = folded.range(of: word) else { return folded.count }
        return folded.distance(from: folded.startIndex, to: range.lowerBound)
    }

    private static func fold(_ text: String) -> String {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "pl_PL"))
            .lowercased()
    }
}
