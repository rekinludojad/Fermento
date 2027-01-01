import SwiftUI

private enum HomeDestination {
    case productionPlanner
    case fermentation
    case mixer
    case emergencyDough
    case flourAtlas
    case flourBlend
    case academy
    case traySizing
    case kitchenTraining
    case leftovers
    case kitchenTools
    case pullList
    case batchCompare
    case history
    case knowledge
}

private struct HomeTool: Identifiable {
    let title: String
    let subtitle: String
    let icon: String
    let destination: HomeDestination

    var id: String { title }
}

private struct HomeToolSection: Identifiable {
    let title: String
    let subtitle: String
    let tools: [HomeTool]

    var id: String { title }
}

struct MenuHubView: View {
    @Environment(\.pizzTheme) private var theme
    @EnvironmentObject private var store: AppStore
    @State private var search = ""
    @State private var showStart = false

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    private static let sections: [HomeToolSection] = [
        HomeToolSection(title: "Produkcja", subtitle: "Zaplanuj zmianę i pilnuj fermentacji", tools: [
            HomeTool(title: "Planer produkcji", subtitle: "Partie i godziny pracy", icon: "calendar", destination: .productionPlanner),
            HomeTool(title: "Fermentacja", subtitle: "Krzywa i okno wypieku", icon: "chart.xyaxis.line", destination: .fermentation),
            HomeTool(title: "Mikser", subtitle: "Wsady i limity Maxima", icon: "arrow.triangle.2.circlepath", destination: .mixer),
            HomeTool(title: "Dokrętka awaryjna", subtitle: "Ciasto na dzisiejszy serwis", icon: "bolt.fill", destination: .emergencyDough)
        ]),
        HomeToolSection(title: "Receptury i mąki", subtitle: "Składniki, technika i proporcje", tools: [
            HomeTool(title: "Biblioteka mąk", subtitle: "Atlas i parametry W", icon: "leaf", destination: .flourAtlas),
            HomeTool(title: "Mieszanka mąk", subtitle: "Dobierz docelowe W", icon: "slider.horizontal.3", destination: .flourBlend),
            HomeTool(title: "Akademia ciasta", subtitle: "Od DDT do wypieku", icon: "graduationcap", destination: .academy),
            HomeTool(title: "Porady i słownik", subtitle: "Wiedza pizzaiolo", icon: "book.closed", destination: .knowledge)
        ]),
        HomeToolSection(title: "Serwis i piec", subtitle: "Narzędzia pod ręką podczas pracy", tools: [
            HomeTool(title: "Kule i kuwety", subtitle: "Waga, średnica, układ 60×40", icon: "circle.grid.3x3", destination: .traySizing),
            HomeTool(title: "Ściągawka zmiany", subtitle: "Kroki dla całej ekipy", icon: "text.book.closed", destination: .kitchenTraining),
            HomeTool(title: "Wykorzystaj resztki", subtitle: "Focaccia, panuozzo, grissini", icon: "arrow.triangle.2.circlepath.circle", destination: .leftovers),
            HomeTool(title: "Więcej narzędzi", subtitle: "DDT, piec i kalkulatory", icon: "wrench.and.screwdriver", destination: .kitchenTools)
        ]),
        HomeToolSection(title: "Historia i kontrola", subtitle: "Wydania, porównania i wypieki", tools: [
            HomeTool(title: "Wydanie składników", subtitle: "Zbiorcza lista na zmianę", icon: "shippingbox", destination: .pullList),
            HomeTool(title: "Porównaj partie", subtitle: "Zobacz różnice receptur", icon: "arrow.left.arrow.right", destination: .batchCompare),
            HomeTool(title: "Archiwum", subtitle: "Zamknięte partie i oceny", icon: "archivebox", destination: .history)
        ])
    ]

    private var filteredSections: [HomeToolSection] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return Self.sections }
        return Self.sections.compactMap { section in
            let tools = section.tools.filter {
                $0.title.localizedCaseInsensitiveContains(query)
                    || $0.subtitle.localizedCaseInsensitiveContains(query)
                    || section.title.localizedCaseInsensitiveContains(query)
            }
            return tools.isEmpty ? nil : HomeToolSection(title: section.title, subtitle: section.subtitle, tools: tools)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 22) {
                        hero
                        quickActions
                        searchField

                        if filteredSections.isEmpty {
                            ArtisanCard {
                                EmptyKitchen(title: "Nic tu nie ma", subtitle: "Spróbuj krótszej nazwy albo szukaj po kategorii.")
                            }
                        } else {
                            ForEach(filteredSections) { section in
                                toolSection(section)
                            }
                        }

                        Text("PIZZAPP · warsztat ciasta")
                            .font(.caption.weight(.medium))
                            .tracking(1.6)
                            .foregroundStyle(theme.secondary.opacity(0.7))
                            .frame(maxWidth: .infinity)
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 120)
                }
                .scrollIndicators(.hidden)
                .dismissesKeyboardInteractively()
            }
            .sheet(isPresented: $showStart) {
                StartBatchSheet()
            }
            .navigationDestination(for: UUID.self) { id in
                if let batch = store.batch(id: id) {
                    BatchDetailView(batchID: batch.id)
                }
            }
            .kitchenKeyboard()
        }
    }

    private var hero: some View {
        ZStack(alignment: .bottomLeading) {
            GeometryReader { proxy in
                Image("HomeHero")
                    .resizable()
                    .scaledToFill()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
            }

            LinearGradient(
                stops: [
                    .init(color: .black.opacity(0.10), location: 0),
                    .init(color: .black.opacity(0.05), location: 0.34),
                    .init(color: .black.opacity(0.60), location: 0.68),
                    .init(color: .black.opacity(0.94), location: 1)
                ],
                startPoint: .top,
                endPoint: .bottom
            )

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 8) {
                    PizzAppIcon(kind: .doughBall, size: 19, tint: theme.text)
                    Text("PIZZAPP")
                        .font(.caption.weight(.bold))
                        .tracking(2.4)
                        .foregroundStyle(theme.text)
                    Spacer()
                    NavigationLink {
                        SettingsView(embedsNavigation: false)
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 42, height: 42)
                            .modifier(HomeGlassControl())
                    }
                    .accessibilityLabel("Ustawienia")
                }

                Spacer(minLength: 52)

                Text("PRACOWNIA FERMENTACJI")
                    .font(.caption2.weight(.bold))
                    .tracking(1.8)
                    .foregroundStyle(theme.ember)
                Text("Ciasto ma\nswój rytm.")
                    .font(.system(size: 38, weight: .medium, design: .serif))
                    .tracking(-0.7)
                    .lineSpacing(-1)
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 7)
                Text("Ty trzymaj rękę na procesie.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.78))
                    .padding(.top, 7)

                HStack(spacing: 14) {
                    HomeStatusPill(icon: "circle.grid.3x3.fill", value: "\(store.activeBatches.count)", label: "aktywne partie")
                    Rectangle()
                        .fill(.white.opacity(0.24))
                        .frame(width: 1, height: 20)
                    HomeStatusPill(icon: "book.closed.fill", value: "\(store.recipes.count)", label: "receptur")
                }
                .padding(.top, 19)
            }
            .padding(22)
        }
        .frame(height: 386)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(.white.opacity(0.12), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .shadow(color: theme.ember.opacity(0.10), radius: 25, y: 12)
    }

    private var quickActions: some View {
        HStack(spacing: 9) {
            quickAction("Kuchnia", icon: "flame.fill", accent: false) {
                store.selectedTab = .kitchen
            }
            quickAction("Kreator", icon: "sparkles", accent: false) {
                store.selectedTab = .kreator
            }
            quickAction("Nowa partia", icon: "plus", accent: true) {
                showStart = true
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(theme.secondary)
            TextField("Szukaj narzędzi", text: $search)
                .font(.subheadline)
                .foregroundStyle(theme.text)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(theme.secondary)
                }
                .accessibilityLabel("Wyczyść wyszukiwanie")
            }
        }
        .padding(.horizontal, 15)
        .frame(height: 48)
        .background {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(theme.card.opacity(0.58))
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(theme.cardStroke, lineWidth: 1)
        }
    }

    private func toolSection(_ section: HomeToolSection) -> some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(section.title)
                        .font(.title3.weight(.semibold))
                        .fontDesign(.serif)
                        .foregroundStyle(theme.text)
                    Text(section.subtitle)
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
                Text("\(section.tools.count)")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(theme.secondary.opacity(0.75))
            }

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(section.tools) { tool in
                    NavigationLink {
                        destination(for: tool.destination)
                    } label: {
                        HomeToolCard(tool: tool)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func quickAction(_ title: String, icon: String, accent: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .frame(width: 31, height: 31)
                    .background(
                        accent ? Color.black.opacity(0.10) : theme.ember.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                    )
                Text(title)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(accent ? Color.black : theme.text)
            .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
            .padding(.horizontal, 13)
            .background(
                accent ? theme.ember : theme.card.opacity(0.72),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
        .background {
            if !accent {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(theme.card.opacity(0.58))
                    }
            }
        }
            .overlay {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(accent ? .white.opacity(0.18) : theme.cardStroke, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func destination(for destination: HomeDestination) -> some View {
        switch destination {
        case .productionPlanner: ProductionPlannerView()
        case .fermentation: FermentationHubView(embedsNavigation: false)
        case .mixer: MixerHubView()
        case .emergencyDough: EmergencyDoughView()
        case .flourAtlas: FlourAtlasView()
        case .flourBlend: WBlenderView()
        case .academy: DoughAcademyView()
        case .traySizing: TraySizingView()
        case .kitchenTraining: KitchenTrainingView()
        case .leftovers: LeftoverConverterView()
        case .kitchenTools: KitchenToolsHub()
        case .pullList: PullListView()
        case .batchCompare: BatchCompareView()
        case .history: HistoryView(showsNavigationTitle: false)
        case .knowledge: KnowledgeListView()
        }
    }
}

private struct HomeToolCard: View {
    @Environment(\.pizzTheme) private var theme
    let tool: HomeTool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: tool.icon)
                .font(.system(size: 17, weight: .medium))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(theme.ember)
                .frame(width: 36, height: 36)
                .background(theme.ember.opacity(0.11), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(tool.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.text)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Text(tool.subtitle)
                    .font(.caption2)
                    .foregroundStyle(theme.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, minHeight: 112, alignment: .leading)
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(theme.card.opacity(0.68))
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(theme.cardStroke, lineWidth: 1)
        }
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct HomeStatusPill: View {
    @Environment(\.pizzTheme) private var theme
    let icon: String
    let value: String
    let label: String

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(theme.ember)
            Text(value)
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(theme.text)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.72))
        }
    }
}

private struct HomeGlassControl: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content.glassEffect(.clear, in: Circle())
        } else {
            content
                .background(.ultraThinMaterial, in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.18), lineWidth: 1))
        }
    }
}
