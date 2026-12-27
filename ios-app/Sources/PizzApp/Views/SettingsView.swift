import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var exportURL: URL?
    @State private var showImporter = false
    @State private var message: String?
    @State private var showHistory = false

    var body: some View {
        NavigationStack {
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
                                Text("Narzędzie pizzaiolo: receptury od 4 h do 7 dni fermentacji, kilka partii naraz. Wszystko zostaje na iPhonie.")
                                    .foregroundStyle(theme.secondary)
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

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionLabel(text: "Historia")
                                Text("Zarchiwizowane partie: \(store.archivedBatches.count)")
                                    .foregroundStyle(theme.text)
                                NavigationLink("Otwórz historię") {
                                    HistoryView()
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
                                Toggle("Pokazuj food cost", isOn: Binding(
                                    get: { store.showFoodCost },
                                    set: { store.setFoodCostVisible($0) }
                                ))
                                Stepper("Mąka \(String(format: "%.2f", store.flourPricePLN)) zł/kg", value: Binding(
                                    get: { store.flourPricePLN },
                                    set: { store.setFlourPrice($0) }
                                ), in: 1...30, step: 0.5)
                                NavigationLink("Porównaj 2 partie") { BatchCompareView() }
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionLabel(text: "Mikser i piec")
                                Stepper("Dzieża \(String(format: "%.0f", store.mixerCapacityKg)) kg", value: Binding(
                                    get: { store.mixerCapacityKg },
                                    set: { store.setMixerCapacity($0) }
                                ), in: 5...40, step: 1)
                                ForEach(store.ovenProfiles) { oven in
                                    Button {
                                        store.selectOven(oven)
                                    } label: {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(oven.name)
                                                    .foregroundStyle(theme.text)
                                                Text("\(Int(oven.topC))/\(Int(oven.bottomC))°C · \(oven.bakeSeconds) s")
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
                            VStack(alignment: .leading, spacing: 8) {
                                SectionLabel(text: "Doradca na żywo")
                                Text("Doradca działa lokalnie. Gdy Apple Intelligence jest dostępne, odpowiada modelem na urządzeniu. W przeciwnym razie korzysta z reguł fermentacji i bazy wiedzy — bez sieci.")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                            }
                        }

                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionLabel(text: "Alarmy")
                                Text("PizzApp planuje powiadomienia lokalne dla każdego kroku. Na iOS 26 dodatkowo korzysta z AlarmKit, jeśli wyrazisz zgodę.")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 96)
                }
            }
            .navigationTitle("Więcej")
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

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 12) {
                    if store.archivedBatches.isEmpty {
                        EmptyKitchen(title: "Brak historii", subtitle: "Zarchiwizowane partie pojawią się tutaj.")
                    }
                    ForEach(store.archivedBatches) { batch in
                        NavigationLink(value: batch.id) {
                            ArtisanCard {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(batch.name)
                                        .font(.headline)
                                        .foregroundStyle(theme.text)
                                    Text(batch.recipe.style.polishName)
                                        .foregroundStyle(theme.secondary)
                                    if let archived = batch.archivedAt {
                                        Text(TimeFormat.full.string(from: archived))
                                            .font(.caption)
                                            .foregroundStyle(theme.secondary)
                                    }
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
        }
        .navigationTitle("Historia")
        .navigationDestination(for: UUID.self) { id in
            BatchDetailView(batchID: id)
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
