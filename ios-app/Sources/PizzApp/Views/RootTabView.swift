import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @AppStorage("pizzapp.didFinishOnboarding") private var didFinishOnboarding = false

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $store.selectedTab) {
                MenuHubView()
                    .tabItem { Label("Start", systemImage: "house.fill") }
                    .tag(KitchenTab.home)
                DashboardView()
                    .tabItem { Label("Kuchnia", systemImage: "flame.fill") }
                    .tag(KitchenTab.kitchen)
                LibraryView()
                    .tabItem { Label("Ciasta", systemImage: "square.grid.2x2.fill") }
                    .tag(KitchenTab.recipes)
                KreatorView()
                    .tabItem { Label("Kreator", systemImage: "slider.horizontal.3") }
                    .tag(KitchenTab.kreator)
                AdvisorTabView()
                    .tabItem { Label("Doradca", systemImage: "sparkles") }
                    .tag(KitchenTab.advisor)
            }
            .toolbarBackground(.ultraThinMaterial, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(.dark, for: .tabBar)
            .kitchenKeyboard()
            .onChange(of: store.selectedTab) { _, _ in
                KeyboardDismiss.resign()
            }

            if let banner = store.kitchenBanner {
                Text(banner)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.text)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(theme.card, in: Capsule())
                    .overlay(Capsule().stroke(theme.cardStroke, lineWidth: 1))
                    .padding(.top, 54)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onAppear {
                        let current = banner
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                            if store.kitchenBanner == current {
                                store.kitchenBanner = nil
                            }
                        }
                    }
            }

            if !didFinishOnboarding {
                OnboardingView {
                    didFinishOnboarding = true
                    Haptics.confirm()
                }
                .transition(.opacity)
            }
        }
        .animation(.snappy, value: store.kitchenBanner)
        .preferredColorScheme(.dark)
    }
}

struct AdvisorTabView: View {
    @EnvironmentObject private var store: AppStore

    var body: some View {
        AdvisorView(
            initialBatchID: store.advisorBatchID ?? store.urgentBatch?.id,
            embedsNavigation: true,
            ownsNavigationTitle: true,
            initialQuestion: store.advisorPrompt
        )
        .id(store.advisorPromptToken)
        .kitchenKeyboard()
    }
}
