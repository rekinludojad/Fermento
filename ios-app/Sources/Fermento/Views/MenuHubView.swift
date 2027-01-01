import SwiftUI

struct MenuHubView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var showStart = false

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
                        toolsSection
                        footer
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 120)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showStart) { StartBatchSheet() }
        }
        .kitchenKeyboard()
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            AnimatedPizzLogo(size: 42)
            VStack(alignment: .leading, spacing: 2) {
                Text("FERMENTO")
                    .font(.system(size: 13, weight: .black, design: .rounded))
                    .tracking(2.6)
                    .foregroundStyle(theme.text)
                Text("PRACOWNIA CIASTA")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.7)
                    .foregroundStyle(theme.secondary)
            }
            Spacer()
            NavigationLink { SettingsView(embedsNavigation: false) } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundStyle(theme.text)
                    .frame(width: 44, height: 44)
                    .background(theme.card, in: Circle())
                    .overlay(Circle().stroke(theme.cardStroke, lineWidth: 1))
            }
            .accessibilityLabel("Ustawienia")
        }
        .padding(.top, 8)
    }

    private var productionSummary: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(greeting)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(theme.secondary)
                    Text("Twoja produkcja.")
                        .font(.system(size: 32, weight: .semibold, design: .rounded))
                        .tracking(-1.1)
                        .foregroundStyle(theme.text)
                }
                Spacer(minLength: 0)
                Image(systemName: "circle.hexagongrid.fill")
                    .font(.system(size: 27, weight: .light))
                    .foregroundStyle(theme.ember)
            }
            HStack(spacing: 0) {
                summaryMetric(value: "\(store.activeBatches.count)", label: "AKTYWNE PARTIE")
                Rectangle().fill(theme.cardStroke).frame(width: 1, height: 36)
                summaryMetric(value: "\(store.recipes.count)", label: "RECEPTURY")
                Rectangle().fill(theme.cardStroke).frame(width: 1, height: 36)
                summaryMetric(value: "\(store.remainingBallsAcrossTrays)", label: "KULKI W KUWETACH")
            }
            .padding(.vertical, 15)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(theme.cardStroke, lineWidth: 1))
        }
    }

    private var primaryActions: some View {
        VStack(spacing: 10) {
            Button { store.selectedTab = .kreator } label: {
                HStack(spacing: 13) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 18, weight: .bold))
                        .frame(width: 42, height: 42)
                        .background(.black.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Otwórz kalkulator")
                            .font(.headline.weight(.bold))
                        Text("Zbuduj recepturę i przelicz partię")
                            .font(.caption.weight(.medium))
                            .opacity(0.78)
                    }
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.subheadline.weight(.bold))
                }
                .foregroundStyle(Color.black)
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.ember, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .buttonStyle(.plain)

            Button { showStart = true } label: {
                Label("Uruchom nową partię", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.text)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(theme.card, in: RoundedRectangle(cornerRadius: 17, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 17).stroke(theme.cardStroke, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
    }

    @ViewBuilder
    private var nextStep: some View {
        if let batch = store.urgentBatch, let step = batch.currentStep {
            VStack(alignment: .leading, spacing: 10) {
                sectionHeading("NAJBLIŻSZE ZADANIE", trailing: "PRODUKCJA")
                NavigationLink {
                    BatchDetailView(batchID: batch.id)
                } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text(batch.name)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(theme.secondary)
                            Spacer()
                            Image(systemName: "arrow.up.right").font(.caption.weight(.bold)).foregroundStyle(theme.secondary)
                        }
                        Text(step.title)
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(theme.text)
                        HStack(alignment: .firstTextBaseline) {
                            Text(TimeFormat.clock.string(from: step.scheduledAt))
                                .font(.system(size: 34, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(theme.ember)
                            Spacer()
                            Text(step.instruction)
                                .font(.caption)
                                .foregroundStyle(theme.secondary)
                                .lineLimit(2)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    .padding(17)
                    .background(theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(theme.cardStroke, lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var toolsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeading("STREFA ROBOCZA", trailing: "NARZĘDZIA")
            VStack(spacing: 0) {
                toolLink("Planer produkcji", detail: "Rozpisz partie i godziny pracy", icon: "calendar", destination: AnyView(ProductionPlannerView()))
                toolDivider
                toolLink("Fermentacja", detail: "Krzywa, temperatura i okno wypieku", icon: "chart.xyaxis.line", destination: AnyView(FermentationHubView(embedsNavigation: false)))
                toolDivider
                toolLink("Mieszanki mąk", detail: "Atlas mąk i własne blendy", icon: "leaf", destination: AnyView(WBlenderView()))
                toolDivider
                toolLink("Mikser i narzędzia", detail: "Wsady, DDT, kuwety i kalkulatory", icon: "wrench.and.screwdriver", destination: AnyView(KitchenToolsHub()))
                toolDivider
                toolLink("Archiwum wypieków", detail: "Historia partii i oceny", icon: "archivebox", destination: AnyView(HistoryView(showsNavigationTitle: false)))
            }
            .padding(.horizontal, 14)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(theme.cardStroke, lineWidth: 1))
        }
    }

    private var toolDivider: some View {
        Rectangle().fill(theme.cardStroke).frame(height: 1).padding(.leading, 48)
    }

    private var footer: some View {
        Text("FERMENTO  /  PRECYZJA • PROCES • POWTARZALNOŚĆ")
            .font(.system(size: 9, weight: .semibold))
            .tracking(1.2)
            .foregroundStyle(theme.secondary.opacity(0.7))
            .frame(maxWidth: .infinity)
            .padding(.top, 5)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 11 { return "Dzień dobry. Czas na przygotowanie." }
        if hour < 17 { return "Dobra zmiana zaczyna się od planu." }
        return "Wieczorny serwis. Trzymaj proces."
    }

    private func summaryMetric(value: String, label: String) -> some View {
        VStack(spacing: 5) {
            Text(value).font(.system(size: 21, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(theme.text)
            Text(label).font(.system(size: 8, weight: .bold)).tracking(0.6).foregroundStyle(theme.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func sectionHeading(_ title: String, trailing: String) -> some View {
        HStack {
            Text(title).font(.system(size: 10, weight: .bold)).tracking(1.2).foregroundStyle(theme.secondary)
            Spacer()
            Text(trailing).font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(theme.ember)
        }
    }

    private func toolLink(_ title: String, detail: String, icon: String, destination: AnyView) -> some View {
        NavigationLink { destination } label: {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(theme.ember)
                    .frame(width: 36, height: 36)
                    .background(theme.ember.opacity(0.10), in: RoundedRectangle(cornerRadius: 11))
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(theme.text)
                    Text(detail).font(.caption).foregroundStyle(theme.secondary)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right").font(.caption.weight(.bold)).foregroundStyle(theme.secondary.opacity(0.7))
            }
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
