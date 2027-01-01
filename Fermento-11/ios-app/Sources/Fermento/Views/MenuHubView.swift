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
        HomeToolSection(title: "Na co dzień", subtitle: "", tools: [
            HomeTool(title: "Planer produkcji", subtitle: "Partie i godziny pracy", icon: "calendar", destination: .productionPlanner),
            HomeTool(title: "Fermentacja", subtitle: "Krzywa i okno wypieku", icon: "chart.xyaxis.line", destination: .fermentation),
            HomeTool(title: "Mikser", subtitle: "Wsady i limity", icon: "arrow.triangle.2.circlepath", destination: .mixer),
            HomeTool(title: "Kule i kuwety", subtitle: "Waga, średnica, układ", icon: "circle.grid.3x3", destination: .traySizing)
        ]),
        HomeToolSection(title: "Mąka i ciasto", subtitle: "", tools: [
            HomeTool(title: "Biblioteka mąk", subtitle: "Atlas i parametry W", icon: "leaf", destination: .flourAtlas),
            HomeTool(title: "Mieszanka mąk", subtitle: "Dobierz docelowe W", icon: "chart.pie", destination: .flourBlend),
            HomeTool(title: "Dokrętka awaryjna", subtitle: "Ciasto na dzisiaj", icon: "bolt.fill", destination: .emergencyDough),
            HomeTool(title: "Kalkulatory pomocnicze", subtitle: "DDT, piec i inne", icon: "wrench.and.screwdriver", destination: .kitchenTools)
        ]),
        HomeToolSection(title: "Raporty i wiedza", subtitle: "", tools: [
            HomeTool(title: "Wydanie składników", subtitle: "Lista na zmianę", icon: "shippingbox", destination: .pullList),
            HomeTool(title: "Archiwum", subtitle: "Zamknięte partie", icon: "archivebox", destination: .history),
            HomeTool(title: "Porównaj partie", subtitle: "Różnice receptur", icon: "arrow.left.arrow.right", destination: .batchCompare),
            HomeTool(title: "Ściągawka zmiany", subtitle: "Kroki dla ekipy", icon: "text.book.closed", destination: .kitchenTraining),
            HomeTool(title: "Akademia ciasta", subtitle: "Od DDT do wypieku", icon: "graduationcap", destination: .academy),
            HomeTool(title: "Porady i słownik", subtitle: "Wiedza pizzaiolo", icon: "book.closed", destination: .knowledge),
            HomeTool(title: "Wykorzystaj resztki", subtitle: "Focaccia, grissini", icon: "arrow.triangle.2.circlepath.circle", destination: .leftovers)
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
                    VStack(alignment: .leading, spacing: 16) {
                        Button { store.selectedTab = .kreator } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Image(systemName: "scalemass.fill").font(.system(size: 40))
                                    .symbolEffect(.bounce, options: .repeat(2), value: store.selectedTab)
                                Text("Policz ciasto").font(.system(size: 34, weight: .bold, design: .serif))
                                Text("Kulki, mąka, woda, drożdże i gotowy przepis").font(.subheadline)
                            }
                            .foregroundStyle(.white).padding(22)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(LinearGradient(colors: [.orange, theme.accent, .purple], startPoint: .topLeading, endPoint: .bottomTrailing),
                                        in: .rect(cornerRadius: 30))
                        }
                        .buttonStyle(PressStyle())

                        if let batch = store.urgentBatch, let step = batch.currentStep {
                            Button {
                                store.openedBatchID = batch.id
                                store.selectedTab = .kitchen
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("Następny krok").font(.subheadline).foregroundStyle(theme.ember)
                                    Text(step.title).font(.title2.bold())
                                    Text("\(batch.name), \(TimeFormat.dayClock.string(from: step.scheduledAt))").font(.subheadline)
                                }
                                .foregroundStyle(theme.text).padding(18)
                                .frame(maxWidth: .infinity, alignment: .leading).fermentoGlass()
                            }
                            .buttonStyle(PressStyle())
                        }

                        if !store.activeBatches.isEmpty {
                            NavigationLink {
                                FermentationHubView(embedsNavigation: false)
                            } label: {
                                Label("Fermentacja na żywo", systemImage: "waveform.path.ecg")
                                    .symbolEffect(.pulse)
                                    .font(.title3.bold()).foregroundStyle(theme.text)
                                    .frame(maxWidth: .infinity, minHeight: 60).fermentoGlass()
                            }
                            .buttonStyle(PressStyle())
                        }

                        if !store.recipes.isEmpty {
                            SectionLabel(text: "Twoje receptury")
                            ScrollView(.horizontal) {
                                HStack(spacing: 10) {
                                    ForEach(store.recipes.prefix(8)) { recipe in
                                        Button {
                                            store.calculatorRecipe = recipe
                                            store.selectedTab = .kreator
                                        } label: {
                                            VStack(alignment: .leading, spacing: 6) {
                                                Text(recipe.name).font(.headline).lineLimit(2)
                                                Spacer()
                                                Text("\(recipe.ballCount) × \(Int(recipe.ballWeightGrams)) g").foregroundStyle(theme.ember)
                                            }
                                            .foregroundStyle(theme.text).padding(14)
                                            .frame(width: 160, height: 120, alignment: .leading).fermentoGlass()
                                        }
                                        .buttonStyle(PressStyle())
                                    }
                                }
                            }
                            .scrollIndicators(.hidden)
                        }

                        SectionLabel(text: "Narzędzia")
                        ForEach(Self.sections) { section in
                            NavigationLink {
                                ZStack {
                                    ScreenBackground()
                                    ScrollView { toolSection(section).padding(16) }
                                }
                                .navigationTitle(section.title)
                            } label: {
                                HStack(spacing: 16) {
                                    Image(systemName: sectionIcon(for: section))
                                        .font(.title2)
                                        .foregroundStyle(.black)
                                        .frame(width: 52, height: 52)
                                        .background(sectionColor(for: section).gradient, in: .rect(cornerRadius: 16))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(section.title).font(.title3.bold())
                                        Text(toolPreview(for: section))
                                            .font(.footnote).foregroundStyle(theme.secondary).lineLimit(1)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                }
                                .foregroundStyle(theme.text).padding(14).fermentoGlass()
                            }
                            .buttonStyle(PressStyle())
                        }
                    }
                    .padding(16).padding(.bottom, 100)
                }
            }
            .navigationTitle("Fermento")
            .toolbar {
                NavigationLink {
                    SettingsView(embedsNavigation: false)
                } label: {
                    Label("Ustawienia", systemImage: "gearshape.fill")
                }
            }
            .kitchenKeyboard()
        }
    }

    private func toolSection(_ section: HomeToolSection) -> some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(section.tools) { tool in
                NavigationLink {
                    destination(for: tool.destination)
                } label: {
                    HomeToolCard(tool: tool)
                }
                .buttonStyle(PressStyle())
            }
        }
    }

    private func toolPreview(for section: HomeToolSection) -> String {
        section.tools.prefix(3).map { $0.title }.joined(separator: ", ")
    }

    private func sectionIcon(for section: HomeToolSection) -> String {
        switch section.title {
        case "Na co dzień": return "calendar"
        case "Mąka i ciasto": return "leaf.fill"
        default: return "book.fill"
        }
    }

    private func sectionColor(for section: HomeToolSection) -> Color {
        switch section.title {
        case "Na co dzień": return .cyan
        case "Mąka i ciasto": return .green
        default: return .orange
        }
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
