import SwiftUI

struct RootTabView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("fermento.didFinishOnboarding") private var didFinishOnboarding = false
    @State private var showLaunchBrand = true

    var body: some View {
        ZStack(alignment: .top) {
            TabView(selection: $store.selectedTab) {
                MenuHubView()
                    .tabItem { Label("Start", systemImage: "square.grid.2x2.fill") }
                    .tag(KitchenTab.home)
                KreatorView()
                    .tabItem { Label("Kalkulator", systemImage: "function") }
                    .tag(KitchenTab.kreator)
                DashboardView()
                    .tabItem { Label("Produkcja", systemImage: "flame.fill") }
                    .tag(KitchenTab.kitchen)
                LibraryView()
                    .tabItem { Label("Receptury", systemImage: "book.closed") }
                    .tag(KitchenTab.recipes)
                AdvisorTabView()
                    .tabItem { Label("Asystent", systemImage: "sparkles") }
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
                    .foregroundStyle(AppTheme.dark.text)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(AppTheme.dark.card, in: Capsule())
                    .overlay(Capsule().stroke(AppTheme.dark.cardStroke, lineWidth: 1))
                    .padding(.top, 54)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .onAppear {
                        let current = banner
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
                            if store.kitchenBanner == current { store.kitchenBanner = nil }
                        }
                    }
            }

            if !didFinishOnboarding {
                OnboardingView {
                    Haptics.confirm()
                    withAnimation(.easeOut(duration: 0.24)) { didFinishOnboarding = true }
                }
                .transition(.opacity)
                .zIndex(10)
            }

            if showLaunchBrand {
                LaunchBrandScreen {
                    withAnimation(.easeOut(duration: 0.28)) { showLaunchBrand = false }
                }
                .transition(reduceMotion ? .identity : .opacity)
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
