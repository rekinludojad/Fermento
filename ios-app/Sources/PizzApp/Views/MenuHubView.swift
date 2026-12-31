import SwiftUI

struct MenuHubView: View {
    @Environment(\.pizzTheme) private var theme
    @EnvironmentObject private var store: AppStore
    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Centrum PizzApp")
                                    .font(.title2.weight(.semibold))
                                    .fontDesign(.serif)
                                    .foregroundStyle(theme.text)
                                Text("Wszystkie narzędzia w jednym miejscu. Główne zakładki zostają lekkie, a ustawienia i dodatki są tutaj.")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                                HStack(spacing: 16) {
                                    Label("\(store.activeBatches.count) aktywne", systemImage: "circle.grid.3x3.fill")
                                    Label("\(store.recipes.count) ciast", systemImage: "book.closed")
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(theme.accent)
                            }
                        }

                        SectionLabel(text: "PRODUKCJA")
                        LazyVGrid(columns: columns, spacing: 10) {
                            menuLink("Fermentacja", subtitle: "Krzywa i okno wypieku", icon: "chart.xyaxis.line") {
                                FermentationHubView(embedsNavigation: false)
                            }
                            menuLink("Planer produkcji", subtitle: "Zaplanowane zmiany", icon: "calendar") {
                                ProductionPlannerView()
                            }
                            menuLink("Mikser", subtitle: "Maxima MSM 50 · wsady", icon: "arrow.triangle.2.circlepath") {
                                MixerHubView()
                            }
                            menuLink("Narzędzia zmiany", subtitle: "Dokrętka, kuwety, resztki", icon: "wrench.and.screwdriver") {
                                KitchenToolsScreen()
                            }
                        }

                        SectionLabel(text: "WIEDZA I HISTORIA")
                        LazyVGrid(columns: columns, spacing: 10) {
                            menuLink("Atlas i porady", subtitle: "Mąki, techniki, akademia", icon: "books.vertical") {
                                KnowledgeHubView(embedsNavigation: false)
                            }
                            menuLink("Archiwum", subtitle: "Zamknięte partie i wypieki", icon: "archivebox") {
                                HistoryView(showsNavigationTitle: false)
                                    .navigationTitle("Archiwum")
                            }
                            menuLink("Porównaj partie", subtitle: "Dwa wypieki obok siebie", icon: "arrow.left.arrow.right") {
                                BatchCompareView()
                            }
                            menuLink("Wydanie z magazynu", subtitle: "Zbiorcza lista składników", icon: "shippingbox") {
                                PullListView()
                            }
                        }

                        SectionLabel(text: "USTAWIENIA")
                        menuLink("Ustawienia aplikacji", subtitle: "Powiadomienia, kopia, piec i AI", icon: "gearshape") {
                            SettingsView(embedsNavigation: false)
                                .navigationTitle("Ustawienia")
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, 120)
                }
                .dismissesKeyboardInteractively()
            }
            .navigationTitle("Menu")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(theme.background, for: .navigationBar)
            .navigationDestination(for: UUID.self) { id in
                BatchDetailView(batchID: id)
            }
            .kitchenKeyboard()
        }
    }

    private func menuLink<Destination: View>(
        _ title: String,
        subtitle: String,
        icon: String,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            ArtisanCard {
                VStack(alignment: .leading, spacing: 8) {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundStyle(theme.accent)
                        .frame(height: 28)
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(theme.text)
                        .lineLimit(2)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                        .lineLimit(2)
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
    }
}
