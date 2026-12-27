import SwiftUI

struct RootTabView: View {
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Kuchnia", systemImage: "flame.fill") }
            KreatorView()
                .tabItem { Label("Kreator", systemImage: "slider.horizontal.3") }
            FermentationHubView()
                .tabItem { Label("Fermentacja", systemImage: "chart.xyaxis.line") }
            KnowledgeHubView()
                .tabItem { Label("Wiedza", systemImage: "leaf.fill") }
        }
        .toolbarBackground(theme.card, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
