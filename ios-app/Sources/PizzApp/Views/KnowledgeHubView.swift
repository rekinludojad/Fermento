import SwiftUI

struct KnowledgeHubView: View {
    @Environment(\.pizzTheme) private var theme
    @State private var section = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                NavigationLink {
                    DoughAcademyView()
                } label: {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("AKADEMIA CIASTA")
                                .font(.caption.weight(.semibold))
                                .tracking(1.1)
                                .foregroundStyle(theme.accent)
                            Text("Od amatora do pizzaiolo")
                                .font(.title3.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                            Text("Dziewięć etapów: mąka i zaczyn, DDT, miesienie, składanie, chłodnia, kulkowanie, temperowanie, wypiek i naprawy.")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.top, 10)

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
                    FlourAtlasView()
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
            .kitchenKeyboard()
            .onChange(of: section) { _, _ in
                KeyboardDismiss.resign()
            }
        }
    }
}
