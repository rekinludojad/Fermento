import SwiftUI

struct RootTabView: View {
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Pulpit", systemImage: "square.grid.2x2.fill") }
            LibraryView()
                .tabItem { Label("Moje ciasta", systemImage: "books.vertical.fill") }
            AtlasHubView()
                .tabItem { Label("Atlas", systemImage: "leaf.fill") }
            AdvisorView()
                .tabItem { Label("Doradca", systemImage: "bubble.left.and.text.bubble.right.fill") }
            SettingsView()
                .tabItem { Label("Więcej", systemImage: "slider.horizontal.3") }
        }
        .toolbarBackground(theme.card, for: .tabBar)
    }
}
