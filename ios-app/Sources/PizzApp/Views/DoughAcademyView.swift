import SwiftUI

struct DoughAcademyView: View {
    @Environment(\.pizzTheme) private var theme
    var recipe: DoughRecipe? = nil
    var mixer: MixerKind = .spiral
    @State private var completed: Set<Int> = AcademyProgressStore.completed()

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
                            Text("Ukończono \(completed.count)/9 etapów")
                                .font(.headline)
                                .foregroundStyle(theme.text)
                            ProgressView(value: Double(completed.count), total: 9)
                                .tint(theme.accent)
                            Text("Dziewięć etapów po ludzku. Przy każdej recepturze dostajesz też instrukcję z dokładnymi gramami.")
                                .foregroundStyle(theme.secondary)
                        }
                    }
                    if let recipe {
                        ForEach(DoughAcademy.tailored(for: recipe, mixer: mixer)) { stage in
                            stageCard(stage, trackable: false)
                        }
                    }
                    ForEach(DoughAcademy.stages) { stage in
                        stageCard(stage, trackable: true)
                    }
                }
                .padding(20)
                .padding(.bottom, 40)
            }
            .safeAreaPadding(.bottom, 100)
        }
        .navigationTitle("Instrukcja robienia ciasta")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { completed = AcademyProgressStore.completed() }
    }

    private func stageCard(_ stage: AcademyStage, trackable: Bool) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("\(stage.id). \(stage.title)")
                        .font(.headline)
                        .foregroundStyle(theme.text)
                    Spacer()
                    if trackable && completed.contains(stage.id) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(theme.accent)
                    }
                }
                Text(stage.body)
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(stage.steps, id: \.self) { step in
                    Text("• \(step)")
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if trackable {
                    Button(completed.contains(stage.id) ? "Opanowane" : "Oznacz jako opanowane") {
                        completed = AcademyProgressStore.toggle(stage.id)
                        Haptics.tap()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.accent)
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
