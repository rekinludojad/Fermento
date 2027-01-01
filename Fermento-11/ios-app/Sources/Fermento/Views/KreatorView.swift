import SwiftUI

struct KreatorView: View {
    @EnvironmentObject private var store: AppStore
    @State private var recipe: DoughRecipe?

    var body: some View {
        NavigationStack {
            if let recipe {
                CalculatorView(recipe: recipe)
            } else {
                ScreenBackground()
            }
        }
        .kitchenKeyboard()
        .onAppear {
            if recipe == nil {
                var seeded = KreatorMath.seededRecipe(oven: store.activeOven)
                seeded.prefermentStyle = .direct
                seeded.leaveningKind = .molinoGrassi
                seeded.leaveningPercent = LeaveningKind.molinoGrassi.defaultPercent
                recipe = seeded
            }
        }
    }
}
