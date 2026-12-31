import SwiftUI

struct KnowledgeHubView: View {
    @Environment(\.pizzTheme) private var theme
    @State private var section = 0
    var embedsNavigation: Bool = true

    var body: some View {
        if embedsNavigation {
            NavigationStack { knowledgeBody }
        } else {
            knowledgeBody
        }
    }

    private var knowledgeBody: some View {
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
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .onChange(of: section) { _, _ in Haptics.tap() }

            if section == 0 {
                FlourAtlasView()
            } else {
                KnowledgeListView()
            }
        }
        .background(ScreenBackground())
        .navigationTitle("Wiedza")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.background, for: .navigationBar)
        .kitchenKeyboard()
        .onChange(of: section) { _, _ in KeyboardDismiss.resign() }
    }
}
