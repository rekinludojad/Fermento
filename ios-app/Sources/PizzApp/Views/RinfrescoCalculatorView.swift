import SwiftUI

struct RinfrescoCalculatorView: View {
    @Environment(\.pizzTheme) private var theme
    var recipe: DoughRecipe?
    @State private var needed: Double
    @State private var reserve: Double
    @State private var style: LievitoMadreStyle
    @State private var hydration: Double

    init(recipe: DoughRecipe? = nil) {
        self.recipe = recipe
        let plan = recipe.flatMap(RinfrescoMath.plan(for:))
        _needed = State(initialValue: plan?.neededStarterGrams ?? 200)
        _reserve = State(initialValue: recipe?.rinfrescoReserveGrams ?? 100)
        _style = State(initialValue: recipe?.lievitoMadreStyle ?? .pastaMadre)
        _hydration = State(initialValue: recipe?.lievitoMadreHydrationPercent ?? 50)
    }

    private var plan: RinfrescoPlan {
        RinfrescoMath.plan(
            neededStarterGrams: needed,
            reserveGrams: reserve,
            style: style,
            hydrationPercent: hydration
        )
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionLabel(text: "Kalkulator odświeżania")
                            Text("Rinfresco daje dokładnie tyle dojrzałego Lievito Madre, ile potrzebuje partia, plus rezerwę do lodówki.")
                                .foregroundStyle(theme.secondary)
                            Picker("Rodzaj", selection: $style) {
                                ForEach(LievitoMadreStyle.allCases) { item in
                                    Text(item.polishName).tag(item)
                                }
                            }
                            .onChange(of: style) { _, newStyle in
                                hydration = newStyle.defaultHydrationPercent
                            }
                            EditableSliderRow(title: "LM do ciasta", value: $needed, range: 20...4000, step: 10, unit: "g", digits: 0)
                            EditableSliderRow(title: "Rezerwa", value: $reserve, range: 0...500, step: 25, unit: "g", digits: 0)
                            if style == .pastaMadre {
                                EditableSliderRow(title: "Hydracja", value: $hydration, range: 45...50, step: 1, unit: "%", digits: 0)
                            }
                        }
                    }

                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: "Odważ do rinfresco")
                            row("Proporcja", plan.ratioLabel)
                            row("Matka z lodówki", TimeFormat.grams(plan.motherGrams))
                            row("Mąka", TimeFormat.grams(plan.flourGrams))
                            row("Woda", TimeFormat.grams(plan.waterGrams))
                            row("Razem po odświeżeniu", TimeFormat.grams(plan.totalRefreshGrams))
                            Text(plan.temperatureNote)
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                        }
                    }

                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionLabel(text: "Pielęgnacja")
                            Text("Po chłodni: kąpiel wodna 10–15 min w letniej wodzie, osusz, potem rinfresco.")
                            Text("Gotowy zaczyn: 2,5–3× objętość, kopuła, plaster miodu, słodkawy mleczno-jogurtowy zapach.")
                            Text("Uwaga: ostry ocet i opadanie = za słaby albo przefermentowany. Odśwież ponownie, zanim dodasz do dzieży.")
                            Text("Przy 48–120 h chłodu trzymaj lodówkę na 3–4°C.")
                        }
                        .foregroundStyle(theme.text)
                    }
                }
                .padding(20)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Rinfresco")
        .navigationBarTitleDisplayMode(.inline)
        .kitchenKeyboard()
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(theme.secondary)
            Spacer()
            Text(value).font(.headline.monospacedDigit()).foregroundStyle(theme.text)
        }
    }
}
