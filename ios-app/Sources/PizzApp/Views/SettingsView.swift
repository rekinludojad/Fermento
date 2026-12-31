import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @AppStorage("pizzapp.didFinishOnboarding") private var didFinishOnboarding = false
    @State private var exportURL: URL?
    @State private var showImporter = false
    @State private var message: String?
    @State private var showHistory = false
    @StateObject private var advisor = LiveDoughAdvisor()
    var embedsNavigation: Bool = true

    var body: some View {
        if embedsNavigation {
            NavigationStack { settingsBody }
        } else {
            settingsBody
        }
    }

    private var settingsBody: some View {
            ZStack {
                ScreenBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("PizzApp")
                                    .font(.largeTitle.weight(.semibold))
                                    .fontDesign(.serif)
                                    .foregroundStyle(theme.text)
                                Text("Narzędzie pizzaiolo: ciasta od 4 godzin do 7 dni fermentacji, kilka partii naraz. Wszystko zostaje na iPhonie.")
                                    .foregroundStyle(theme.secondary)
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 8) {
                                    Image(systemName: "sparkles")
                                        .foregroundStyle(theme.accent)
                                    SectionLabel(text: "PIZZAPP AI")
                                    Spacer()
                                    Text(advisor.availability.polishLabel)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(theme.accent)
                                        .multilineTextAlignment(.trailing)
                                }
                                Text("Chat i podpowiedzi Kreatora korzystają z Apple Foundation Models na iPhonie, jeśli model jest dostępny. Wtedy odpowiedzi powstają lokalnie i mogą działać bez internetu. Gdy model jest niedostępny, aplikacja przełącza się na lokalnego Doradcę regułowego.")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                                Text("Ważne: Apple nie wymienia obecnie języka polskiego na liście języków obsługiwanych przez Apple Intelligence. Model może próbować odpowiadać po polsku, ale jakość nie jest gwarantowana. Sprawdzamy dostępność modelu na urządzeniu, nie zakładamy, że polski jest oficjalnie obsługiwany.")
                                    .font(.caption)
                                    .foregroundStyle(theme.secondary)
                                Button {
                                    advisor.refreshAvailability()
                                    store.selectedTab = .advisor
                                } label: {
                                    Label("Otwórz pełny chat AI", systemImage: "bubble.left.and.bubble.right")
                                        .font(.headline)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 12)
                                        .background(theme.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .foregroundStyle(theme.text)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionLabel(text: "Kopia JSON")
                                Text("Eksport zapisuje receptury i partie. Przywracanie nadpisuje lokalne dane.")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                                PrimaryButton(title: "Eksportuj kopię", systemImage: "square.and.arrow.up") {
                                    exportBackup()
                                }
                                Button {
                                    showImporter = true
                                } label: {
                                    Text("Przywróć z pliku JSON")
                                        .font(.headline)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 14)
                                        .background(theme.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                        .foregroundStyle(theme.text)
                                }
                                .buttonStyle(.plain)
                                if let message {
                                    Text(message)
                                        .font(.caption)
                                        .foregroundStyle(theme.olive)
                                }
                            }
                        }

                        if embedsNavigation {
                            ArtisanCard {
                                VStack(alignment: .leading, spacing: 12) {
                                    SectionLabel(text: "Archiwum")
                                    Text("Zarchiwizowane partie: \(store.archivedBatches.count)")
                                        .foregroundStyle(theme.text)
                                    NavigationLink("Otwórz archiwum") {
                                        HistoryView()
                                    }
                                }
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionLabel(text: "Presety kuchni")
                                KitchenPresetBar()
                                Text("Aktywny preset uzupełnia DDT, temperatury i kalkulator wyjęcia kuwet.")
                                    .font(.caption)
                                    .foregroundStyle(theme.secondary)
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionLabel(text: "Koszt kulki")
                                Toggle("Pokazuj koszt kulki", isOn: Binding(
                                    get: { store.showFoodCost },
                                    set: { store.setFoodCostVisible($0) }
                                ))
                                EditableSliderRow(
                                    title: "Mąka",
                                    value: Binding(
                                        get: { store.flourPricePLN },
                                        set: { store.setFlourPrice($0) }
                                    ),
                                    range: 1...30,
                                    step: 0.5,
                                    unit: "zł/kg",
                                    digits: 2
                                )
                                NavigationLink("Porównaj 2 partie") { BatchCompareView() }
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionLabel(text: "Mikser i piec")
                                Text("Maxima MSM 50 · misa 50 l")
                                    .font(.headline)
                                    .foregroundStyle(theme.text)
                                Text("Wsad minimalny: 15 kg ciasta. Maksymalnie: 32 kg ciasta lub 20 kg mąki. Szczegóły i kalkulator wsadów znajdziesz w Menu → Mikser.")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                                NavigationLink("Otwórz kartę miksera") {
                                    MixerHubView()
                                }
                                .font(.headline)
                                .foregroundStyle(theme.accent)
                                ForEach(store.ovenProfiles) { oven in
                                    Button {
                                        store.selectOven(oven)
                                    } label: {
                                        HStack {
                                            PizzAppIcon(kind: .oven, size: 22, tint: theme.accent)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(oven.name)
                                                    .foregroundStyle(theme.text)
                                                Text("\(oven.kind.polishName) · \(Int(oven.topC))°C góra / \(Int(oven.bottomC))°C dół · \(oven.bakeSeconds) s")
                                                    .font(.caption)
                                                    .foregroundStyle(theme.secondary)
                                            }
                                            Spacer()
                                            if store.activeOven?.id == oven.id {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .foregroundStyle(theme.accent)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionLabel(text: "Wprowadzenie")
                                Text("Trzy karty startowe pokazują Kreator, prowadzenie partii i atlas mąk.")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                                Button("Pokaż wprowadzenie ponownie") {
                                    didFinishOnboarding = false
                                    Haptics.tap()
                                }
                                .font(.headline)
                                .foregroundStyle(theme.accent)
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionLabel(text: "Doradca na żywo")
                                Text("PizzApp nie wysyła pytań do zewnętrznego API. Na zgodnym urządzeniu i przy dostępności Apple Intelligence chat i opis AI w Kreatorze korzystają z Foundation Models uruchamianego na iPhonie. Do odpowiedzi dołączamy wybraną recepturę, mąkę, harmonogram, aktualny etap, dziennik i pomiary temperatury. Gdy model jest wyłączony, niedostępny albo niegotowy, działa lokalny Doradca regułowy. Obliczenia receptury, DDT i krzywej fermentacji wykonują osobne algorytmy matematyczne, a nie model językowy.")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionLabel(text: "Alarmy")
                                Toggle("Powiadomienia o krokach", isOn: Binding(
                                    get: { store.notificationsEnabled },
                                    set: { store.setNotificationsEnabled($0) }
                                ))
                                Toggle("Głośne alarmy etapów", isOn: Binding(
                                    get: { store.alarmsEnabled },
                                    set: { store.setAlarmsEnabled($0) }
                                ))
                                Text("Przypomnienia obejmują kluczowe etapy: autolizę, dodanie zakwasu lub drożdży, lodówkę, kulkowanie, ogrzewanie i wypiek. Pozostałe drobne kroki mieszania nie wysyłają osobnych powiadomień. AlarmKit używa tych samych etapów.")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 128)
                }
                .dismissesKeyboardInteractively()
            }
            .modifier(SettingsTitleModifier(enabled: embedsNavigation))
            .kitchenKeyboard()
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                switch result {
                case .success(let url):
                    restore(from: url)
                case .failure:
                    message = "Nie udało się otworzyć pliku."
                }
            }
            .sheet(isPresented: Binding(
                get: { exportURL != nil },
                set: { if !$0 { exportURL = nil } }
            )) {
                if let exportURL {
                    ShareSheet(url: exportURL)
                }
            }
        }

    private func exportBackup() {
        do {
            let data = try store.exportBackup()
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("PizzApp-kopia.json")
            try data.write(to: url, options: .atomic)
            exportURL = url
            message = "Kopia gotowa do udostępnienia."
        } catch {
            message = "Eksport nie powiódł się."
        }
    }

    private func restore(from url: URL) {
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            try store.restoreBackup(data)
            message = "Przywrócono kopię."
        } catch {
            message = "Plik kopii jest nieczytelny."
        }
    }
}

struct HistoryView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    var showsNavigationTitle: Bool = true

    var body: some View {
        historyBody
            .modifier(HistoryTitleModifier(enabled: showsNavigationTitle))
            .modifier(HistoryDestinationModifier(enabled: showsNavigationTitle))
    }

    private var historyBody: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 12) {
                    if store.archivedBatches.isEmpty {
                        EmptyKitchen(title: "Brak archiwum", subtitle: "Zarchiwizowane partie z oceną wypieku i zdjęciem pojawią się tutaj.")
                    }
                    ForEach(store.archivedBatches) { batch in
                        NavigationLink(value: batch.id) {
                            ArtisanCard {
                                HStack(alignment: .top, spacing: 14) {
                                    if let name = batch.bakeReview?.photoFileName, let image = PhotoStore.image(named: name) {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 64, height: 64)
                                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    }
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(batch.name)
                                            .font(.headline)
                                            .foregroundStyle(theme.text)
                                        Text(batch.recipe.style.polishName)
                                            .foregroundStyle(theme.secondary)
                                        if let review = batch.bakeReview {
                                            Text("Rant \(review.cornicione)/5 · fermentacja \(review.fermentationAccuracy)/5")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(theme.accent)
                                        }
                                        if let archived = batch.archivedAt {
                                            Text(TimeFormat.full.string(from: archived))
                                                .font(.caption)
                                                .foregroundStyle(theme.secondary)
                                        }
                                    }
                                    Spacer(minLength: 0)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .dismissesKeyboardInteractively()
        }
    }
}

private struct SettingsTitleModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.navigationTitle("Ustawienia")
        } else {
            content
        }
    }
}

private struct HistoryTitleModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.navigationTitle("Archiwum")
        } else {
            content
        }
    }
}

private struct HistoryDestinationModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content.navigationDestination(for: UUID.self) { id in
                BatchDetailView(batchID: id)
            }
        } else {
            content
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
