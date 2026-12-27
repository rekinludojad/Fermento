import SwiftUI

struct RecipeEditorView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var customFlours: CustomFlourStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.pizzTheme) private var theme
    @State var recipe: DoughRecipe
    @State private var selectedFlourID: String = FlourAtlas.all.first?.id ?? "caputo-pizzeria"
    @State private var ddtTarget: Double = 24
    @State private var ddtRoom: Double = 22
    @State private var ddtFlour: Double = 20
    @State private var ddtMixer: MixerKind = .hand
    @State private var ddtColdWater: Double = 8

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
                        Button("Dobierz wagę pod 32 cm klasyk") {
                            let plan = TraySizingMath.plan(diameterCm: 32, crust: .classic, ballCount: recipe.ballCount)
                            recipe.ballWeightGrams = plan.ballWeightGrams
                        }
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
                        stepperRow("Fermentacja", value: $recipe.targetFermentationHours, range: 4...168, step: 1, suffix: "h")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(FermentationDuration.presets, id: \.self) { hours in
                                    Button(FermentationDuration.presetLabel(hours)) {
                                        recipe.targetFermentationHours = hours
                                        recipe.leaveningPercent = FermentationModel.suggestedLeaveningPercent(
                                            kind: recipe.leaveningKind,
                                            hours: hours,
                                            fridgeC: store.activePreset?.fridgeC ?? 4
                                        )
                                    }
                                    .buttonStyle(.bordered)
                                }
                            }
                        }
                        Text("Sugerowana dawka na \(Int(recipe.targetFermentationHours)) h: \(TimeFormat.percent(FermentationModel.suggestedLeaveningPercent(kind: recipe.leaveningKind, hours: recipe.targetFermentationHours, fridgeC: store.activePreset?.fridgeC ?? 4))). Przy 120 h użyj mocnej mąki i niskiej dawki.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Picker("Prowadzenie", selection: $recipe.workflow) {
                            ForEach(FermentWorkflow.allCases) { workflow in
                                Text(workflow.polishName).tag(workflow)
                            }
                        }
                        stepperRow("Siła mąki W", value: $recipe.flourW, range: 160...420, step: 10, suffix: "")
                    }

                    Section("Preferment") {
                        Picker("Metoda", selection: $recipe.prefermentStyle) {
                            ForEach(PrefermentStyle.allCases) { style in
                                Text(style.polishName).tag(style)
                            }
                        }
                        .disabled(recipe.leaveningKind.isPreferment)
                        .onChange(of: recipe.prefermentStyle) { _, style in
                            recipe.prefermentFlourPercent = style.defaultFlourPercent
                            recipe.prefermentHours = style.defaultMaturationHours
                        }
                        if recipe.usesBuiltPreferment {
                            percentSlider("Mąka w prefermencie", value: $recipe.prefermentFlourPercent, range: 10...70)
                            if recipe.prefermentStyle == .biga {
                                percentSlider("Hydracja bigy", value: $recipe.bigaHydrationPercent, range: 44...50)
                            }
                            stepperRow("Dojrzewanie", value: $recipe.prefermentHours, range: 8...24, step: 1, suffix: "h")
                        } else if recipe.leaveningKind.isPreferment {
                            Text("Zakwas i Lievito Madre są już prefermentem. Poolish i biga są dostępne przy drożdżach.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Section("Temperatura wody (DDT)") {
                        if let preset = store.activePreset {
                            Text("Preset: \(preset.name)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        ddtRow("Ciasto docelowe", value: $ddtTarget, range: 18...28)
                        ddtRow("Kuchnia", value: $ddtRoom, range: 10...34)
                        ddtRow("Mąka", value: $ddtFlour, range: 8...30)
                        Picker("Wyrabianie", selection: $ddtMixer) {
                            ForEach(MixerKind.allCases) { mixer in
                                Text(mixer.polishName).tag(mixer)
                            }
                        }
                        ddtRow("Zimna woda", value: $ddtColdWater, range: 2...18)
                        let scaled = DoughMath.scale(recipe)
                        let waterForDDT = recipe.usesBuiltPreferment ? scaled.waterToAddGrams : scaled.totalWaterGrams
                        let result = DDTMath.calculate(
                            DDTInput(
                                targetDoughC: ddtTarget,
                                roomC: ddtRoom,
                                flourC: ddtFlour,
                                mixer: ddtMixer,
                                prefermentC: recipe.usesBuiltPreferment ? 20 : nil,
                                waterGrams: waterForDDT,
                                coldWaterC: ddtColdWater
                            )
                        )
                        HStack {
                            Text("Woda")
                            Spacer()
                            Text(DDTMath.format(result.requiredWaterC)).monospacedDigit()
                        }
                        if result.needsIce {
                            HStack {
                                Text("Lód")
                                Spacer()
                                Text(TimeFormat.grams(result.iceGrams)).monospacedDigit()
                            }
                            HStack {
                                Text("Zimna woda")
                                Spacer()
                                Text(TimeFormat.grams(result.coldWaterGrams)).monospacedDigit()
                            }
                        }
                        Text(result.note)
                            .font(.caption)
                            .foregroundStyle(.secondary)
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
                        Button("Szybka mieszanka Saccorosso + Pizzeria") {
                            recipe.flourBlend = [
                                FlourBlendItem(flourID: "caputo-saccorosso", name: "Saccorosso", percent: 50),
                                FlourBlendItem(flourID: "caputo-pizzeria", name: "Pizzeria", percent: 50)
                            ]
                            recipe.flourW = 290
                        }
                        Picker("Dodaj mąkę", selection: $selectedFlourID) {
                            ForEach(FlourAtlas.catalog(custom: customFlours.flours)) { flour in
                                Text(flour.name).tag(flour.id)
                            }
                        }
                        Button("Dodaj do mieszanki") {
                            guard let flour = FlourAtlas.flour(id: selectedFlourID, extras: customFlours.flours) else { return }
                            if recipe.flourBlend.contains(where: { $0.flourID == flour.id }) { return }
                            recipe.flourBlend.append(FlourBlendItem(flourID: flour.id, name: flour.name, percent: 10))
                            recipe.flourBlend = FlourBlend.normalized(recipe.flourBlend)
                        }
                    }

                    Section("Podgląd gramatury") {
                        let scaled = DoughMath.scale(recipe)
                        ForEach(scaled.stages) { stage in
                            Text(stage.title)
                                .font(.headline)
                            ForEach(stage.ingredients) { item in
                                HStack {
                                    Text(item.name)
                                    Spacer()
                                    Text(TimeFormat.grams(item.grams)).monospacedDigit()
                                }
                            }
                        }
                        if let preferment = scaled.preferment {
                            Text("Preferment: \(TimeFormat.grams(preferment.flourGrams)) mąki + \(TimeFormat.grams(preferment.waterGrams)) wody.")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .scrollContentBackground(.hidden)
            }
            .onAppear {
                if let preset = store.activePreset {
                    ddtRoom = preset.ambientC
                    ddtFlour = preset.flourC
                }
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

    private func ddtRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        Stepper(value: value, in: range, step: 0.5) {
            HStack {
                Text(title)
                Spacer()
                Text(DDTMath.format(value.wrappedValue))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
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
