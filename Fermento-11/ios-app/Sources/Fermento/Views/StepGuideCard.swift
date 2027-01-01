import SwiftUI

struct StepGuideCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    let batch: DoughBatch?
    let recipe: DoughRecipe
    let step: GuideStep
    var compact: Bool = false

    private var guide: StepGuide {
        StepGuideBuilder.guide(
            for: step,
            recipe: recipe,
            roomC: store.activePreset?.ambientC ?? 22,
            flourC: store.activePreset?.flourC ?? 20
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !guide.ingredients.isEmpty {
                SectionLabel(text: "Składniki tego kroku")
                ForEach(guide.ingredients) { item in
                    HStack {
                        Text(item.name)
                            .foregroundStyle(theme.text)
                        Spacer()
                        Text(ingredientValue(item))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(theme.text)
                    }
                }
            }

            SectionLabel(text: "Temperatura i naczynie")
            if let waterC = guide.waterC {
                Text("Woda \(PolishFormat.celsius(waterC))")
                    .font(.headline)
                    .foregroundStyle(theme.text)
            }
            Text(guide.vessel)
                .foregroundStyle(theme.secondary)
                .fixedSize(horizontal: false, vertical: true)

            SectionLabel(text: "Krok po kroku")
            ForEach(Array(guide.microSteps.enumerated()), id: \.offset) { index, line in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(theme.accent)
                        .frame(width: 22, alignment: .leading)
                    Text(line)
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !compact {
                SectionLabel(text: "Po czym poznać, że gotowe?")
                ForEach(guide.readySigns, id: \.self) { sign in
                    Text("• \(sign)")
                        .foregroundStyle(theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let warning = guide.warning {
                    Text(warning)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.ember)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Button("Zapytaj Doradcę o ten krok") {
                store.openAdvisor(batchID: batch?.id, prompt: guide.advisorPrompt)
                Haptics.tap()
            }
            .font(.headline)
            .foregroundStyle(theme.accent)
        }
    }

    private func ingredientValue(_ item: ScaledIngredient) -> String {
        if item.id == "balls" {
            return "\(Int(item.grams))"
        }
        return TimeFormat.grams(item.grams)
    }
}
