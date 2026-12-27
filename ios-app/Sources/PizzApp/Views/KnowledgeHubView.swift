import SwiftUI

struct KnowledgeHubView: View {
    @Environment(\.pizzTheme) private var theme
    @State private var section = 0
    @State private var flourPane = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Sekcja", selection: $section) {
                    Text("Mąki").tag(0)
                    Text("Porady").tag(1)
                    Text("Archiwum").tag(2)
                    Text("Ustawienia").tag(3)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .onChange(of: section) { _, _ in
                    Haptics.tap()
                }

                switch section {
                case 0:
                    flourSection
                case 1:
                    KnowledgeListView()
                case 2:
                    HistoryView(showsNavigationTitle: false)
                default:
                    SettingsView(embedsNavigation: false)
                }
            }
            .background(ScreenBackground())
            .navigationTitle("Wiedza")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(theme.background, for: .navigationBar)
            .navigationDestination(for: UUID.self) { id in
                BatchDetailView(batchID: id)
            }
        }
    }

    private var flourSection: some View {
        VStack(spacing: 0) {
            Picker("Mąki", selection: $flourPane) {
                Text("Atlas").tag(0)
                Text("Mieszanka").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
            .onChange(of: flourPane) { _, _ in
                Haptics.tap()
            }
            if flourPane == 0 {
                FlourAtlasView()
            } else {
                WBlenderView()
            }
        }
    }
}
