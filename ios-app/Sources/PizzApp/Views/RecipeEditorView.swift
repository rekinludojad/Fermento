import SwiftUI

struct RecipeEditorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.pizzTheme) private var theme
    @State var recipe: DoughRecipe
    @State private var selectedFlourID: String = FlourAtlas.all.first?.id ?? "caputo-pizzeria"

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                Form {
                    Section("Tożsamość") {
                        TextField("Nazwa", text: $recipe.name)
                        Picker("Styl", selection: $recipe.style) {
                            ForEach(PizzaStyle.allCases) { style in
                                Text(style.polishName).tag(style)
                            }
                        }
                        .onChange(of: recipe.style) { _, newStyle in
                            applyPresetKeepingIdentity(newStyle)
                        }
                        TextField("Notatki", text: $recipe.notes, axis: .vertical)
                        Toggle("Ulubione", isOn: $recipe.isFavorite)
                    }

                    Section("Skala") {
                        Stepper("Kule: \(recipe.ballCount)", value: $recipe.ballCount, in: 1...40)
                        stepperRow("Waga kuli", value: $recipe.ballWeightGrams, range: 80...1200, step: 10, suffix: "g")
                    }

                    Section("Receptura") {
                        percentSlider("Hydracja", value: $recipe.hydrationPercent, range: 50...90)
                        percentSlider("Sól", value: $recipe.saltPercent, range: 1.5...3.5)
                        percentSlider("Oliwa", value: $recipe.oilPercent, range: 0...8)
                        percentSlider("Cukier", value: $recipe.sugarPercent, range: 0...4)
                        Picker("Zaczyn", selection: $recipe.leaveningKind) {
                            ForEach(LeaveningKind.allCases) { kind in
                                Text(kind.polishName).tag(kind)
                            }
                        }
                        .onChange(of: recipe.leaveningKind) { _, kind in
                            recipe.leaveningPercent = kind.defaultPercent
                        }
                        percentSlider("Dawka zaczynu", value: $recipe.leaveningPercent, range: recipe.leaveningKind.isPreferment ? 5...40 : 0.02...1.2)
                        stepperRow("Fermentacja", value: $recipe.targetFermentationHours, range: 4...96, step: 1, suffix: "h")
                        Picker("Prowadzenie", selection: $recipe.workflow) {
                            ForEach(FermentWorkflow.allCases) { workflow in
                                Text(workflow.polishName).tag(workflow)
                            }
                        }
                        stepperRow("Siła mąki W", value: $recipe.flourW, range: 160...420, step: 10, suffix: "")
                    }

                    Section("Mieszanka mąk") {
                        ForEach(recipe.flourBlend) { item in
                            VStack(alignment: .leading) {
                                HStack {
                                    Text(item.name)
                                    Spacer()
                                    Text(TimeFormat.percent(item.percent))
                                        .monospacedDigit()
                                }
                                Slider(
                                    value: Binding(
                                        get: { item.percent },
                                        set: { recipe.flourBlend = FlourBlend.setting(recipe.flourBlend, id: item.id, percent: $0) }
                                    ),
                                    in: 0...100
                                )
                            }
                        }
                        .onDelete { offsets in
                            recipe.flourBlend.remove(atOffsets: offsets)
                            recipe.flourBlend = FlourBlend.normalized(recipe.flourBlend)
                        }
                        Picker("Dodaj mąkę", selection: $selectedFlourID) {
                            ForEach(FlourAtlas.all) { flour in
                                Text(flour.name).tag(flour.id)
                            }
                        }
                        Button("Dodaj do mieszanki") {
                            guard let flour = FlourAtlas.flour(id: selectedFlourID) else { return }
                            if recipe.flourBlend.contains(where: { $0.flourID == flour.id }) { return }
                            recipe.flourBlend.append(FlourBlendItem(flourID: flour.id, name: flour.name, percent: 10))
                            recipe.flourBlend = FlourBlend.normalized(recipe.flourBlend)
                        }
                    }

                    Section("Podgląd gramatury") {
                        let scaled = DoughMath.scale(recipe)
                        ForEach(scaled.ingredients) { item in
                            HStack {
                                Text(item.name)
                                Spacer()
                                Text(TimeFormat.grams(item.grams)).monospacedDigit()
                            }
                        }
                        if let preferment = scaled.preferment {
                            Text("Zaczyn: \(TimeFormat.grams(preferment.flourGrams)) mąki + \(TimeFormat.grams(preferment.waterGrams)) wody.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .navigationTitle("Receptura")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") {
                        store.saveRecipe(recipe)
                        dismiss()
                    }
                }
            }
        }
    }

    private func applyPresetKeepingIdentity(_ style: PizzaStyle) {
        let preset = StylePresets.recipe(for: style)
        let id = recipe.id
        let name = recipe.name
        let favorite = recipe.isFavorite
        let notes = recipe.notes
        recipe = preset
        recipe.id = id
        recipe.name = name.isEmpty ? preset.name : name
        recipe.isFavorite = favorite
        if !notes.isEmpty { recipe.notes = notes }
    }

    private func percentSlider(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            HStack {
                Text(title)
                Spacer()
                Text(TimeFormat.percent(value.wrappedValue)).monospacedDigit()
            }
            Slider(value: value, in: range)
        }
    }

    private func stepperRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, step: Double, suffix: String) -> some View {
        Stepper(value: value, in: range, step: step) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(value.wrappedValue.rounded())) \(suffix)")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
    }
}
