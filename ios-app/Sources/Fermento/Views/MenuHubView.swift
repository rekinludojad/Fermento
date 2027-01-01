import SwiftUI

private enum HomeDestination {
    case productionPlanner, fermentation, mixer, emergencyDough
    case flourAtlas, flourBlend, academy, knowledge
    case traySizing, kitchenTraining, leftovers, kitchenTools
    case pullList, batchCompare, history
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
    let icon: String
    let tools: [HomeTool]
    var id: String { title }
}

struct MenuHubView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var showStart = false
    @State private var search = ""
    @State private var expandedSection: String? = nil

    private static let sections: [HomeToolSection] = [
        HomeToolSection(title: "Produkcja", subtitle: "Planowanie, fermentacja i mikser", icon: "flame", tools: [
            HomeTool(title: "Planer produkcji", subtitle: "Partie i godziny pracy", icon: "calendar", destination: .productionPlanner),
            HomeTool(title: "Fermentacja", subtitle: "Krzywa i okno wypieku", icon: "chart.xyaxis.line", destination: .fermentation),
            HomeTool(title: "Mikser", subtitle: "Wsady i limity", icon: "arrow.triangle.2.circlepath", destination: .mixer),
            HomeTool(title: "Dokrętka awaryjna", subtitle: "Ciasto na dzisiejszy serwis", icon: "bolt", destination: .emergencyDough)
        ]),
        HomeToolSection(title: "Receptury i mąki", subtitle: "Składniki, blendy i wiedza", icon: "leaf", tools: [
            HomeTool(title: "Biblioteka mąk", subtitle: "Atlas i parametry W", icon: "books.vertical", destination: .flourAtlas),
            HomeTool(title: "Mieszanka mąk", subtitle: "Dobór docelowego W", icon: "slider.horizontal.3", destination: .flourBlend),
            HomeTool(title: "Akademia ciasta", subtitle: "Technika od DDT do wypieku", icon: "graduationcap", destination: .academy),
            HomeTool(title: "Porady i słownik", subtitle: "Wiedza pizzaiolo", icon: "book.closed", destination: .knowledge)
        ]),
        HomeToolSection(title: "Serwis i piec", subtitle: "Praktyczne narzędzia na zmianę", icon: "oven", tools: [
            HomeTool(title: "Kule i kuwety", subtitle: "Waga, średnica i układ", icon: "circle.grid.3x3", destination: .traySizing),
            HomeTool(title: "Ściągawka zmiany", subtitle: "Instrukcje dla zespołu", icon: "text.book.closed", destination: .kitchenTraining),
            HomeTool(title: "Wykorzystaj resztki", subtitle: "Focaccia, panuozzo, grissini", icon: "arrow.triangle.2.circlepath.circle", destination: .leftovers),
            HomeTool(title: "Parametry i kalkulatory", subtitle: "DDT, piec i pozostałe narzędzia", icon: "wrench.and.screwdriver", destination: .kitchenTools)
        ]),
        HomeToolSection(title: "Kontrola i historia", subtitle: "Wydania, porównania i archiwum", icon: "archivebox", tools: [
            HomeTool(title: "Wydanie składników", subtitle: "Zbiorcza lista na zmianę", icon: "shippingbox", destination: .pullList),
            HomeTool(title: "Porównaj partie", subtitle: "Różnice receptur i procesu", icon: "arrow.left.arrow.right", destination: .batchCompare),
            HomeTool(title: "Archiwum", subtitle: "Zamknięte partie i oceny", icon: "archivebox", destination: .history)
        ])
    ]

    private var filteredSections: [HomeToolSection] {
        let q = search.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return Self.sections }
        return Self.sections.compactMap { section in
            let matches = section.tools.filter {
                $0.title.localizedCaseInsensitiveContains(q) ||
                $0.subtitle.localizedCaseInsensitiveContains(q) ||
                section.title.localizedCaseInsensitiveContains(q)
            }
            return matches.isEmpty ? nil : HomeToolSection(title: section.title, subtitle: section.subtitle, icon: section.icon, tools: matches)
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 22) {
                        header
                        productionSummary
                        primaryActions
                        nextStep
                        toolsLibrary
                        footer
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 120)
                }
                .dismissesKeyboardInteractively()
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showStart) { StartBatchSheet() }
            .navigationDestination(for: UUID.self) { id in
                if let batch = store.batch(id: id) { BatchDetailView(batchID: batch.id) }
            }
        }
        .kitchenKeyboard()
    }

    private var header: some View {
        HStack(spacing: 12) {
            AnimatedPizzLogo(size: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text("FERMENTO").font(.system(size: 13, weight: .black, design: .rounded)).tracking(2.4).foregroundStyle(theme.text)
                Text("PRACOWNIA CIASTA").font(.system(size: 9, weight: .semibold)).tracking(1.6).foregroundStyle(theme.secondary)
            }
            Spacer()
            NavigationLink { SettingsView(embedsNavigation: false) } label: {
                Image(systemName: "gearshape").font(.system(size: 17, weight: .medium))
                    .foregroundStyle(theme.text).frame(width: 42, height: 42)
                    .background(theme.card, in: Circle()).overlay(Circle().stroke(theme.cardStroke, lineWidth: 1))
            }
            .accessibilityLabel("Ustawienia")
        }
    }

    private var productionSummary: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("CENTRUM PRODUKCJI").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(theme.ember)
                Text("Wszystko pod kontrolą.").font(.system(size: 29, weight: .semibold, design: .rounded)).tracking(-0.8).foregroundStyle(theme.text)
                Text("Receptury, partie i proces w jednym miejscu.").font(.subheadline).foregroundStyle(theme.secondary)
            }
            HStack(spacing: 0) {
                metric("\(store.activeBatches.count)", "AKTYWNE PARTIE")
                Rectangle().fill(theme.cardStroke).frame(width: 1, height: 34)
                metric("\(store.recipes.count)", "RECEPTURY")
                Rectangle().fill(theme.cardStroke).frame(width: 1, height: 34)
                metric("\(store.remainingBallsAcrossTrays)", "KULKI")
            }
            .padding(.vertical, 14)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(theme.cardStroke, lineWidth: 1))
        }
    }

    private var primaryActions: some View {
        VStack(spacing: 9) {
            Button { store.selectedTab = .kreator } label: {
                HStack(spacing: 12) {
                    Image(systemName: "function").font(.system(size: 19, weight: .bold)).frame(width: 42, height: 42).background(.black.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Otwórz kalkulator").font(.headline.weight(.bold))
                        Text("Oblicz partię i przygotuj recepturę").font(.caption.weight(.medium)).opacity(0.78)
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right").font(.subheadline.weight(.bold))
                }
                .foregroundStyle(Color.black).padding(14).frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.ember, in: RoundedRectangle(cornerRadius: 19))
            }
            .buttonStyle(.plain)
            Button { showStart = true } label: {
                Label("Uruchom nową partię", systemImage: "plus")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(theme.text)
                    .frame(maxWidth: .infinity).padding(.vertical, 14)
                    .background(theme.card, in: RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(theme.cardStroke, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder private var nextStep: some View {
        if let batch = store.urgentBatch, let step = batch.currentStep {
            VStack(alignment: .leading, spacing: 9) {
                sectionTitle("NAJBLIŻSZE ZADANIE")
                NavigationLink { BatchDetailView(batchID: batch.id) } label: {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(batch.name).font(.caption.weight(.semibold)).foregroundStyle(theme.secondary)
                        Text(step.title).font(.title3.weight(.semibold)).foregroundStyle(theme.text)
                        HStack(alignment: .firstTextBaseline) {
                            Text(TimeFormat.clock.string(from: step.scheduledAt)).font(.system(size: 32, weight: .semibold, design: .rounded).monospacedDigit()).foregroundStyle(theme.ember)
                            Spacer()
                            Text(step.instruction).font(.caption).foregroundStyle(theme.secondary).lineLimit(2).multilineTextAlignment(.trailing)
                        }
                    }
                    .padding(16).background(theme.card, in: RoundedRectangle(cornerRadius: 18))
                    .overlay(RoundedRectangle(cornerRadius: 18).stroke(theme.cardStroke, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var toolsLibrary: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("WSZYSTKIE NARZĘDZIA").font(.system(size: 10, weight: .bold)).tracking(1.3).foregroundStyle(theme.secondary)
                    Text("Jedno miejsce, bez szukania po ekranach").font(.caption).foregroundStyle(theme.secondary)
                }
                Spacer()
                Text("\(Self.sections.reduce(0) { $0 + $1.tools.count })").font(.caption.weight(.bold).monospacedDigit()).foregroundStyle(theme.ember)
            }
            HStack(spacing: 9) {
                Image(systemName: "magnifyingglass").foregroundStyle(theme.secondary)
                TextField("Szukaj narzędzia lub funkcji", text: $search).font(.subheadline).foregroundStyle(theme.text).autocorrectionDisabled()
                if !search.isEmpty {
                    Button { search = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(theme.secondary) }
                }
            }
            .padding(.horizontal, 13).frame(height: 46)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(theme.cardStroke, lineWidth: 1))

            VStack(spacing: 0) {
                ForEach(filteredSections) { section in
                    sectionRow(section)
                    if section.id != filteredSections.last?.id {
                        Rectangle().fill(theme.cardStroke).frame(height: 1).padding(.leading, 52)
                    }
                }
                if filteredSections.isEmpty {
                    Text("Nie znaleziono narzędzia. Spróbuj innej nazwy.")
                        .font(.subheadline).foregroundStyle(theme.secondary).padding(18)
                }
            }
            .padding(.horizontal, 13)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 19))
            .overlay(RoundedRectangle(cornerRadius: 19).stroke(theme.cardStroke, lineWidth: 1))
        }
    }

    private func sectionRow(_ section: HomeToolSection) -> some View {
        let isOpen = expandedSection == section.id || !search.isEmpty
        return VStack(spacing: 0) {
            Button {
                withAnimation(.snappy(duration: 0.22)) { expandedSection = isOpen && search.isEmpty ? nil : section.id }
                Haptics.tap()
            } label: {
                HStack(spacing: 11) {
                    Image(systemName: section.icon).font(.system(size: 16, weight: .medium)).foregroundStyle(theme.ember)
                        .frame(width: 34, height: 34).background(theme.ember.opacity(0.10), in: RoundedRectangle(cornerRadius: 10))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(section.title).font(.subheadline.weight(.semibold)).foregroundStyle(theme.text)
                        Text(section.subtitle).font(.caption).foregroundStyle(theme.secondary)
                    }
                    Spacer()
                    Text("\(section.tools.count)").font(.caption2.weight(.bold).monospacedDigit()).foregroundStyle(theme.secondary)
                    Image(systemName: isOpen ? "chevron.up" : "chevron.down").font(.caption.weight(.bold)).foregroundStyle(theme.secondary)
                }
                .padding(.vertical, 12).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if isOpen {
                VStack(spacing: 0) {
                    ForEach(section.tools) { tool in
                        NavigationLink { destination(for: tool.destination) } label: {
                            HStack(spacing: 10) {
                                Image(systemName: tool.icon).font(.system(size: 13, weight: .medium)).foregroundStyle(theme.secondary).frame(width: 22)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tool.title).font(.subheadline.weight(.medium)).foregroundStyle(theme.text)
                                    Text(tool.subtitle).font(.caption2).foregroundStyle(theme.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right").font(.system(size: 10, weight: .bold)).foregroundStyle(theme.secondary.opacity(0.7))
                            }
                            .padding(.vertical, 10).padding(.leading, 9).contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 7)
            }
        }
    }

    private var footer: some View {
        Text("FERMENTO  /  PRECYZJA • PROCES • POWTARZALNOŚĆ")
            .font(.system(size: 9, weight: .semibold)).tracking(1.1)
            .foregroundStyle(theme.secondary.opacity(0.65)).frame(maxWidth: .infinity).padding(.top, 4)
    }

    private func metric(_ value: String, _ label: String) -> some View {
        VStack(spacing: 5) {
            Text(value).font(.system(size: 20, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(theme.text)
            Text(label).font(.system(size: 8, weight: .bold)).tracking(0.5).foregroundStyle(theme.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity)
    }

    private func sectionTitle(_ value: String) -> some View {
        Text(value).font(.system(size: 10, weight: .bold)).tracking(1.3).foregroundStyle(theme.secondary)
    }

    @ViewBuilder private func destination(for destination: HomeDestination) -> some View {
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
