import SwiftUI

enum IngredientArtworkKind {
    case flour
    case freshYeast
    case instantYeast
    case liquidStarter
    case pastaMadre
    case dryStarter
    case biga
    case water
    case salt
    case oliveOil

    var assetName: String {
        switch self {
        case .flour: return "FlourIngredient"
        case .freshYeast: return "FreshYeastIngredient"
        case .instantYeast: return "InstantYeastIngredient"
        case .liquidStarter: return "LiquidStarterIngredient"
        case .pastaMadre: return "PastaMadreIngredient"
        case .dryStarter: return "DryStarterIngredient"
        case .biga: return "BigaIngredient"
        case .water: return "WaterIngredient"
        case .salt: return "SaltIngredient"
        case .oliveOil: return "OliveOilIngredient"
        }
    }
}

struct IngredientArtwork: View {
    var kind: IngredientArtworkKind
    var size: CGFloat = 48

    var body: some View {
        Image(kind.assetName)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
