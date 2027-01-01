import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("fermento.didFinishOnboarding") private var didFinishOnboarding = false
    @State private var showLaunchBrand = true

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $store.selectedTab) {
                TabPageMotion(isActive: store.selectedTab == .home) {
                    MenuHubView()
                }
                    .tabItem { Label("Start", systemImage: "house.fill").symbolEffect(.bounce, value: store.selectedTab == .home) }
                    .tag(KitchenTab.home)
                TabPageMotion(isActive: store.selectedTab == .kitchen) {
                    DashboardView()
                }
                    .tabItem { Label("Kuchnia", systemImage: "flame.fill").symbolEffect(.bounce, value: store.selectedTab == .kitchen) }
                    .tag(KitchenTab.kitchen)
                TabPageMotion(isActive: store.selectedTab == .recipes) {
                    LibraryView()
                }
                    .tabItem { Label("Ciasta", systemImage: "square.grid.2x2.fill").symbolEffect(.bounce, value: store.selectedTab == .recipes) }
                    .tag(KitchenTab.recipes)
                TabPageMotion(isActive: store.selectedTab == .kreator) {
                    KreatorView()
                }
                    .tabItem { Label("Kreator", systemImage: "slider.horizontal.3").symbolEffect(.bounce, value: store.selectedTab == .kreator) }
                    .tag(KitchenTab.kreator)
                TabPageMotion(isActive: store.selectedTab == .advisor) {
                    AdvisorTabView()
                }
                    .tabItem { Label("Doradca", systemImage: "sparkles").symbolEffect(.bounce, value: store.selectedTab == .advisor) }
                    .tag(KitchenTab.advisor)
            }
            .toolbarBackground(.ultraThinMaterial, for: .tabBar)
            .toolbarBackground(.visible, for: .tabBar)
            .toolbarColorScheme(.dark, for: .tabBar)
            .kitchenKeyboard()
            .onChange(of: store.selectedTab) { _, _ in
                KeyboardDismiss.resign()
                Haptics.tap()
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
                    Haptics.confirm()
                    withAnimation(.easeOut(duration: 0.24)) {
                        didFinishOnboarding = true
                    }
                }
                .transition(.opacity)
                .zIndex(10)
            }

            if showLaunchBrand {
                LaunchBrandScreen {
                    withAnimation(.easeOut(duration: 0.28)) {
                        showLaunchBrand = false
                    }
                }
                .transition(reduceMotion ? .identity : .opacity)
                // The launch logo is decorative and must never intercept onboarding taps.
                .allowsHitTesting(false)
                .accessibilityHidden(true)
                .zIndex(20)
            }
        }
        .animation(reduceMotion ? nil : .snappy, value: store.kitchenBanner)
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
