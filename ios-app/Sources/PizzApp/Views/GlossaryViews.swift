import SwiftUI

struct InfoHelpButton: View {
    @Environment(\.pizzTheme) private var theme
    let termID: String
    @State private var showSheet = false

    var body: some View {
        Button {
            showSheet = true
            Haptics.tap()
        } label: {
            Image(systemName: "info.circle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.accent)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Co to znaczy: \(GlossaryCatalog.entry(termID)?.title ?? termID)")
        .sheet(isPresented: $showSheet) {
            if let entry = GlossaryCatalog.entry(termID) {
                GlossarySheet(entry: entry)
            }
        }
    }
}

struct GlossarySheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.pizzTheme) private var theme
    let entry: GlossaryEntry

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        block("Po ludzku", entry.plain)
                        block("Co zmienia w cieście", entry.effect)
                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 8) {
                                SectionLabel(text: "Jak to zrobić krok po kroku")
                                ForEach(Array(entry.steps.enumerated()), id: \.offset) { index, step in
                                    Text("\(index + 1). \(step)")
                                        .foregroundStyle(theme.text)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        if let tip = entry.masterTip {
                            ArtisanCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    SectionLabel(text: "Wskazówka mistrza")
                                    Text(tip)
                                        .foregroundStyle(theme.text)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                        Button {
                            store.openAdvisor(batchID: store.urgentBatch?.id, prompt: entry.advisorPrompt)
                            dismiss()
                            Haptics.tap()
                        } label: {
                            HStack {
                                Image(systemName: "sparkles")
                                Text("Zapytaj Doradcę AI")
                                    .font(.headline)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(theme.accent, in: Capsule())
                            .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(20)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle(entry.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func block(_ title: String, _ text: String) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: title)
                Text(text)
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

struct HelpLabel: View {
    @Environment(\.pizzTheme) private var theme
    let title: String
    let termID: String

    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .foregroundStyle(theme.secondary)
            InfoHelpButton(termID: termID)
            Spacer()
        }
    }
}
