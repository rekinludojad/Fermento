import SwiftUI

struct DoughAcademyView: View {
    @Environment(\.pizzTheme) private var theme
    var recipe: DoughRecipe? = nil
    var mixer: MixerKind = .spiral

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionLabel(text: "Akademia ciasta")
                            Text("Od amatora do pizzaiolo")
                                .font(.title2.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                            Text("Dziewięć etapów po ludzku. Przy każdej recepturze dostajesz też instrukcję z dokładnymi gramami.")
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    if let recipe {
                        ForEach(DoughAcademy.tailored(for: recipe, mixer: mixer)) { stage in
                            stageCard(stage)
                        }
                    }
                    ForEach(DoughAcademy.stages) { stage in
                        stageCard(stage)
                    }
                }
                .padding(20)
                .padding(.bottom, 40)
            }
            .safeAreaPadding(.bottom, 100)
        }
        .navigationTitle("Instrukcja robienia ciasta")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func stageCard(_ stage: AcademyStage) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("\(stage.id). \(stage.title)")
                    .font(.headline)
                    .foregroundStyle(theme.text)
                Text(stage.body)
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(stage.steps, id: \.self) { step in
                    Text("• \(step)")
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}

struct DoughGuideLink: View {
    @Environment(\.pizzTheme) private var theme
    var recipe: DoughRecipe?
    var mixer: MixerKind = .spiral

    var body: some View {
        NavigationLink {
            DoughAcademyView(recipe: recipe, mixer: mixer)
        } label: {
            ArtisanCard {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Instrukcja robienia ciasta krok po kroku")
                            .font(.headline)
                            .foregroundStyle(theme.text)
                        Text("Od mąki i zaczynu aż po wypiek, z naprawą typowych błędów.")
                            .font(.subheadline)
                            .foregroundStyle(theme.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(theme.secondary)
                }
            }
        }
        .buttonStyle(.plain)
    }
}
