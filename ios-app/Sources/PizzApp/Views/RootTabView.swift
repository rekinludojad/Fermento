import SwiftUI

struct RootTabView: View {
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Kuchnia", systemImage: "flame.fill") }
            LibraryView()
                .tabItem { Label("Receptury", systemImage: "book.closed.fill") }
            FermentationHubView()
                .tabItem { Label("Fermentacja", systemImage: "chart.xyaxis.line") }
            KnowledgeHubView()
                .tabItem { Label("Wiedza", systemImage: "leaf.fill") }
        }
        .toolbarBackground(theme.card, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}
