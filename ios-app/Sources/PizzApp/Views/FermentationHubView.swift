import SwiftUI

struct FermentationHubView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var selectedBatchID: UUID?
    @State private var pane = 0

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                VStack(spacing: 0) {
                    Picker("Widok", selection: $pane) {
                        Text("Krzywa").tag(0)
                        Text("Doradca").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .onChange(of: pane) { _, _ in
                        Haptics.tap()
                    }

                    if pane == 0 {
                        curvePane
                    } else {
                        AdvisorView(
                            initialBatchID: selectedBatchID ?? store.urgentBatch?.id,
                            embedsNavigation: false,
                            ownsNavigationTitle: false
                        )
                    }
                }
            }
            .navigationTitle("Fermentacja")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(theme.background, for: .navigationBar)
            .onAppear {
                if selectedBatchID == nil {
                    selectedBatchID = store.urgentBatch?.id
                }
            }
            .onChange(of: store.activeBatches.map(\.id)) { _, ids in
                if let selectedBatchID, ids.contains(selectedBatchID) { return }
                selectedBatchID = store.urgentBatch?.id
            }
        }
    }

    private var curvePane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if store.activeBatches.isEmpty {
                    ArtisanCard {
                        EmptyKitchen(
                            title: "Brak aktywnej partii",
                            subtitle: "Uruchom ciasto w Recepturach. Tu pojawi się krzywa, okno wypieku i scenariusz Co jeśli?."
                        )
                    }
                } else {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                PizzAppIcon(kind: .fermentation, size: 18, tint: theme.accent)
                                SectionLabel(text: "Partia")
                            }
                            Picker("Partia", selection: Binding(
                                get: { selectedBatchID ?? store.urgentBatch?.id },
                                set: { selectedBatchID = $0 }
                            )) {
                                ForEach(store.activeBatches) { batch in
                                    Text(batch.name).tag(Optional(batch.id))
                                }
                            }
                            .pickerStyle(.menu)
                        }
                    }
                    if let batch = selectedBatch {
                        FermentationChartCard(batch: batch)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 128)
        }
    }

    private var selectedBatch: DoughBatch? {
        if let selectedBatchID {
            return store.batch(id: selectedBatchID)
        }
        return store.urgentBatch
    }
}
