import SwiftUI

struct MenuHubView: View {
    @Environment(\.pizzTheme) private var theme
    @EnvironmentObject private var store: AppStore
    @State private var search = ""

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        header

                        menuSection("PRODUKCJA I PLANOWANIE", subtitle: "Od receptury do gotowej zmiany") {
                            item("Planer produkcji", "Rozpisz partie i godziny pracy", "calendar", ProductionPlannerView())
                            item("Fermentacja", "Krzywa, temperatura i okno wypieku", "chart.xyaxis.line", FermentationHubView(embedsNavigation: false))
                            item("Mikser Maxima MSM 50", "Wsady, limity mąki i ciasta", "arrow.triangle.2.circlepath", MixerHubView())
                            item("Dokrętka awaryjna", "Policz ciasto, gdy brakuje kul", "bolt.fill", EmergencyDoughView())
                        }

                        menuSection("CIASTO I RECEPTURY", subtitle: "Precyzyjne gramatury i praca z mąką") {
                            item("Biblioteka mąk", "Parametry W, białko i fermentacja", "leaf", FlourAtlasView())
                            item("Mieszanka mąk", "Oblicz proporcje pod docelowe W", "slider.horizontal.3", WBlenderView())
                            item("Akademia ciasta", "Techniki od DDT po wypiek", "graduationcap", DoughAcademyView())
                            item("Porady i słownik", "Techniki, pojęcia i szybkie odpowiedzi", "book.closed", KnowledgeListView())
                        }

                        menuSection("PRZYGOTOWANIE I KUCHNIA", subtitle: "Narzędzia na codzienną zmianę") {
                            item("Kule i kuwety", "Gramatura, średnica i układ 60×40", "circle.grid.3x3", TraySizingView())
                            item("Ściągawka zmiany", "Instrukcja dla pomocnika i pizzaiolo", "text.book.closed", KitchenTrainingView())
                            item("Wykorzystanie resztek", "Focaccia, panuozzo i grissini", "arrow.triangle.2.circlepath.circle", LeftoverConverterView())
                            item("Narzędzia kuchenne", "Zbiór kalkulatorów i pomocy", "wrench.and.screwdriver", KitchenToolsHub())
                        }

                        menuSection("PARTIE I MAGAZYN", subtitle: "Kontrola produkcji i historii") {
                            item("Wydanie składników", "Zbiorcza lista do pobrania", "shippingbox", PullListView())
                            item("Porównaj partie", "Zestaw parametry dwóch wypieków", "arrow.left.arrow.right", BatchCompareView())
                            item("Archiwum", "Zamknięte partie i historia", "archivebox", HistoryView(showsNavigationTitle: false))
                        }

                        menuSection("APLIKACJA", subtitle: "Personalizacja i konfiguracja") {
                            item("Ustawienia", "Wygląd, dane, powiadomienia i AI", "gearshape", SettingsView(embedsNavigation: false))
                        }

                        Text("PizzApp · warsztat pizzaiolo")
                            .font(.caption)
                            .foregroundStyle(theme.secondary)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 12)
                    .padding(.bottom, 120)
                }
                .dismissesKeyboardInteractively()
            }
            .navigationTitle("Centrum narzędzi")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(theme.background, for: .navigationBar)
            .navigationDestination(for: UUID.self) { id in
                BatchDetailView(batchID: id)
            }
            .kitchenKeyboard()
        }
    }

    private var header: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Warsztat PizzApp")
                        .font(.title2.weight(.semibold))
                        .fontDesign(.serif)
                        .foregroundStyle(theme.text)
                    Spacer()
                    Image(systemName: "square.grid.2x2")
                        .font(.title3)
                        .foregroundStyle(theme.accent)
                }
                Text("Całe zaplecze pizzerii w jednym miejscu. Wybierz narzędzie według etapu pracy.")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                HStack(spacing: 18) {
                    Label("\(store.recipes.count) receptur", systemImage: "book.closed")
                    Label("\(store.activeBatches.count) aktywne partie", systemImage: "circle.grid.3x3.fill")
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.accent)
            }
        }
    }

    @ViewBuilder
    private func menuSection<Content: View>(_ title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .tracking(1.0)
                    .foregroundStyle(theme.accent)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
            }
            content()
        }
    }

    private func item<Destination: View>(_ title: String, _ detail: String, _ icon: String, _ destination: Destination) -> some View {
        NavigationLink {
            destination
        } label: {
            ArtisanCard {
                HStack(spacing: 13) {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(theme.accent)
                        .frame(width: 34, height: 34)
                        .background(theme.accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.text)
                        Text(detail)
                            .font(.caption)
                            .foregroundStyle(theme.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 4)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.secondary.opacity(0.8))
                }
            }
        }
        .buttonStyle(.plain)
    }
}
