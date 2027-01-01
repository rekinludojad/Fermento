import Foundation

struct CrustPreview: Equatable {
    var dome: Double
    var alveoli: Double
    var leopard: Double
    var bottomBake: Double
    var crumbOpenness: Double
    var caption: String
}

enum CrustPreviewMath {
    static func predict(
        hydration: Double,
        hours: Double,
        flourW: Double,
        ovenTopC: Double,
        ovenBottomC: Double,
        goal: CrustGoal
    ) -> CrustPreview {
        let hydrationFactor = clamp((hydration - 55) / 28, 0, 1.15)
        let timeFactor = clamp(hours / 120, 0.15, 1.35)
        let strength = clamp((flourW - 220) / 160, 0.2, 1.2)

        let baseDome: Double
        switch goal {
        case .canotto: baseDome = 0.86
        case .stg: baseDome = 0.56
        case .tonda: baseDome = 0.22
        case .tegliaPala: baseDome = 0.40
        }

        let dome = clamp(baseDome * (0.72 + 0.22 * hydrationFactor) * (0.78 + 0.18 * min(timeFactor, 1.1)) * (0.82 + 0.16 * strength), 0.12, 0.96)
        let alveoli = clamp(0.22 + hydrationFactor * 0.38 + min(timeFactor, 1.15) * 0.28 + (goal == .canotto || goal == .tegliaPala ? 0.08 : 0), 0.16, 0.96)
        let leopard = clamp((ovenTopC - 280) / 190, 0, 1)
        let bottomBake = clamp((ovenBottomC - 210) / 210, 0, 1)
        let crumbOpenness = clamp((alveoli * 0.7) + (dome * 0.3), 0.18, 0.98)

        let caption: String
        if goal == .canotto {
            caption = "Wysoki rant, otwarty miękisz i plamy od radiacji \(Int(ovenTopC.rounded()))°C."
        } else if goal == .tonda {
            caption = "Niski rant i chrupiący spód od kamienia \(Int(ovenBottomC.rounded()))°C."
        } else if hours >= 96 {
            caption = "Długa zimna maturacja otwiera miękisz, jeśli W \(Int(flourW.rounded())) utrzyma siatkę."
        } else {
            caption = "Przekrój liczy się z hydracji, W, czasu i temperatur pieca."
        }

        return CrustPreview(
            dome: dome,
            alveoli: alveoli,
            leopard: leopard,
            bottomBake: bottomBake,
            crumbOpenness: crumbOpenness,
            caption: caption
        )
    }

    private static func clamp(_ value: Double, _ minValue: Double, _ maxValue: Double) -> Double {
        min(max(value, minValue), maxValue)
    }
}
