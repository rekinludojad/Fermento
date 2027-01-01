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
        let synced = recipe.flatMap(RinfrescoMath.syncedInputs(from:))
        _needed = State(initialValue: synced?.needed ?? 200)
        _reserve = State(initialValue: synced?.reserve ?? recipe?.rinfrescoReserveGrams ?? 100)
        _style = State(initialValue: synced?.style ?? recipe?.lievitoMadreStyle ?? .pastaMadre)
        _hydration = State(initialValue: synced?.hydration ?? recipe?.lievitoMadreHydrationPercent ?? 50)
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
                            CardHeader(
                                title: "Kalkulator odświeżania",
                                subtitle: "Rinfresco daje tyle dojrzałego Lievito Madre, ile potrzebuje partia, plus rezerwę do lodówki.",
                                systemImage: "drop.fill",
                                termID: "rinfresco"
                            )
                            SegmentedChoice(
                                title: "Typ Lievito Madre",
                                termID: style == .pastaMadre ? "pastaMadre" : "licoli",
                                selection: $style,
                                label: { $0.polishName }
                            )
                            .onChange(of: style) { _, newStyle in
                                hydration = newStyle.defaultHydrationPercent
                            }
                            EditableSliderRow(title: "LM do ciasta", value: $needed, range: 20...4000, step: 10, unit: "g", digits: 0, glossaryID: "lmDoCiasta")
                            EditableSliderRow(title: "Rezerwa", value: $reserve, range: 0...500, step: 25, unit: "g", digits: 0, glossaryID: "rezerwa")
                            if style == .pastaMadre {
                                EditableSliderRow(title: "Hydracja Pasta Madre", value: $hydration, range: 45...50, step: 1, unit: "%", digits: 0, glossaryID: "hydracjaPastaMadre")
                            }
                        }
                    }

                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 10) {
                            CardHeader(
                                title: "Odważ do rinfresco",
                                subtitle: "To są gramy matki, mąki i wody na jedno odświeżenie.",
                                systemImage: "scalemass.fill",
                                termID: "proporcjaLM"
                            )
                            helpRow("Proporcja", plan.ratioLabel, termID: "proporcjaLM")
                            helpRow("Matka z lodówki", TimeFormat.grams(plan.motherGrams), termID: "matkaZLodowki")
                            helpRow("Mąka", TimeFormat.grams(plan.flourGrams), termID: "silaW")
                            helpRow("Woda", TimeFormat.grams(plan.waterGrams), termID: "hydracja")
                            helpRow("Razem po odświeżeniu", TimeFormat.grams(plan.totalRefreshGrams), termID: "rinfresco")
                            Text(plan.temperatureNote)
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                        }
                    }

                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 8) {
                            CardHeader(
                                title: "Pielęgnacja",
                                subtitle: "Po chłodni matka jest zimna i kwaśna. Najpierw ją obudź, potem nakarm.",
                                systemImage: "heart.fill",
                                termID: "kapielWodna"
                            )
                            helpLine("Kąpiel wodna / bagno", "Woda około 38°C + łyżeczka cukru. Mocz 10–15 min, odciśnij i osusz, potem rinfresco.", termID: "kapielWodna")
                            Text("Gotowy zaczyn: 2,5–3× objętość, kopuła, plaster miodu, słodkawy mleczno-jogurtowy zapach.")
                            Text("Uwaga: ostry ocet i opadanie = za słaby albo przefermentowany. Odśwież ponownie, zanim dodasz do dzieży.")
                            Text("Przy 48–120 h chłodu trzymaj lodówkę na 3–4°C.")
                        }
                        .foregroundStyle(theme.text)
                    }
                }
                .padding(20)
                .padding(.bottom, 40)
            }
            .safeAreaPadding(.bottom, 100)
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Rinfresco")
        .navigationBarTitleDisplayMode(.inline)
        .kitchenKeyboard()
        .onAppear { syncFromRecipe() }
    }

    private func syncFromRecipe() {
        guard let recipe, let synced = RinfrescoMath.syncedInputs(from: recipe) else { return }
        needed = synced.needed
        reserve = synced.reserve
        style = synced.style
        hydration = synced.hydration
    }

    private func helpRow(_ title: String, _ value: String, termID: String) -> some View {
        HStack {
            Text(title).foregroundStyle(theme.secondary)
            InfoHelpButton(termID: termID)
            Spacer()
            Text(value).font(.headline.monospacedDigit()).foregroundStyle(theme.text)
        }
    }

    private func helpLine(_ title: String, _ text: String, termID: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Text(title).font(.subheadline.weight(.semibold))
                InfoHelpButton(termID: termID)
            }
            Text(text)
        }
    }
}
