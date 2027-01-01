import SwiftUI

struct KreatorView: View {
    @EnvironmentObject private var store: AppStore
    @State private var recipe: DoughRecipe?

    var body: some View {
        NavigationStack {
            if let recipe {
                RecipeEditorView(recipe: recipe, presentation: .tab)
            } else {
                ScreenBackground()
            }
        }
        .kitchenKeyboard()
        .onAppear {
            if recipe == nil {
                recipe = KreatorMath.seededRecipe(oven: store.activeOven)
            }
        }
    }
}
