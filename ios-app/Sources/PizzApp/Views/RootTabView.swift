import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @AppStorage("pizzapp.didFinishOnboarding") private var didFinishOnboarding = false

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $store.selectedTab) {
                DashboardView()
                    .tabItem { Label("Kuchnia", systemImage: "flame.fill") }
                    .tag(KitchenTab.kitchen)
                KreatorView()
                    .tabItem { Label("Kreator", systemImage: "slider.horizontal.3") }
                    .tag(KitchenTab.kreator)
                FermentationHubView()
                    .tabItem { Label("Fermentacja", systemImage: "chart.xyaxis.line") }
                    .tag(KitchenTab.fermentation)
                AdvisorTabView()
                    .tabItem { Label("Doradca", systemImage: "sparkles") }
                    .tag(KitchenTab.advisor)
                KnowledgeHubView()
                    .tabItem { Label("Wiedza", systemImage: "leaf.fill") }
                    .tag(KitchenTab.knowledge)
            }
            .toolbarBackground(theme.card, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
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
