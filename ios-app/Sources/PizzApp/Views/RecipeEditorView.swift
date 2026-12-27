import SwiftUI

struct RecipeEditorView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var customFlours: CustomFlourStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.pizzTheme) private var theme
    @State var recipe: DoughRecipe
    @State private var selectedFlourID: String = FlourAtlas.all.first?.id ?? "caputo-pizzeria"
    @State private var locks = FieldLocks()
    @State private var ddtTarget: Double = 24
    @State private var ddtRoom: Double = 22
    @State private var ddtFlour: Double = 20
    @State private var ddtFridge: Double = 4
    @State private var ddtMixer: MixerKind = .spiral
    @State private var ddtColdWater: Double = 8
    @State private var applyingAuto = false

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        identityCard
                        scaleCard
                        adaptationCard
                        prefermentCard
                        flourCard
                        ddtCard
                        liveMathCard
                        scheduleCard
                    }
                    .padding(20)
                    .padding(.bottom, 40)
                }
            }
            .onAppear {
                if let preset = store.activePreset {
                    ddtRoom = preset.ambientC
                    ddtFlour = preset.flourC
                    ddtFridge = preset.fridgeC
                }
                refreshAuto()
            }
            .navigationTitle("Kalkulator ciasta")
            .navigationBarTitleDisplayMode(.inline)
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

    private var recommendation: AdaptationResult {
        DoughAdaptation.recommend(adaptationInput, extras: customFlours.flours)
    }

    private var adaptationInput: AdaptationInput {
        AdaptationInput(
            style: recipe.style,
            flourBlend: recipe.flourBlend,
            hours: recipe.targetFermentationHours,
            roomC: ddtRoom,
            fridgeC: ddtFridge,
            flourC: ddtFlour,
            leavening: recipe.leaveningKind,
            method: recipe.prefermentStyle,
            mixer: ddtMixer,
            coldWaterC: ddtColdWater
        )
    }

    private var identityCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    PizzAppIcon(kind: recipe.style.pizzIcon, size: 26, tint: theme.accent)
                    SectionLabel(text: "Kalkulator ciasta")
                }
                TextField("Nazwa", text: $recipe.name)
                    .foregroundStyle(theme.text)
                Picker("Styl", selection: $recipe.style) {
                    ForEach(PizzaStyle.allCases) { style in
                        Text(style.polishName).tag(style)
                    }
                }
                .onChange(of: recipe.style) { _, _ in
                    Haptics.tap()
                    refreshAuto()
                }
                TextField("Notatki", text: $recipe.notes, axis: .vertical)
                Toggle("Ulubione", isOn: $recipe.isFavorite)
                Button("Resetuj wszystko do Auto") {
                    locks.unlockAll()
                    refreshAuto()
                    Haptics.confirm()
                }
                .font(.headline)
                .foregroundStyle(theme.accent)
            }
        }
    }

    private var scaleCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Skala")
                Stepper("Kule: \(recipe.ballCount)", value: $recipe.ballCount, in: 1...40)
                Stepper("Waga kuli: \(Int(recipe.ballWeightGrams)) g", value: $recipe.ballWeightGrams, in: 80...1200, step: 10)
            }
        }
    }

    private var adaptationCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 14) {
                SectionLabel(text: "Auto / Ręcznie")
                adaptedSlider("Hydracja", field: .hydration, value: $recipe.hydrationPercent, range: 50...90)
                Text("Bezpieczny zakres mąki: \(TimeFormat.percent(recommendation.hydrationMin))–\(TimeFormat.percent(recommendation.hydrationMax))")
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                adaptedSlider("Sól", field: .salt, value: $recipe.saltPercent, range: 1.5...3.5)
                adaptedSlider("Oliwa", field: .oil, value: $recipe.oilPercent, range: 0...8)
                adaptedSlider("Cukier / słód", field: .sugar, value: $recipe.sugarPercent, range: 0...4)
                Picker("Zaczyn", selection: $recipe.leaveningKind) {
                    ForEach(LeaveningKind.allCases) { kind in
                        Text(kind.polishName).tag(kind)
                    }
                }
                .onChange(of: recipe.leaveningKind) { _, _ in
                    locks.unlock(.leavening)
                    refreshAuto()
                    Haptics.tap()
                }
                adaptedSlider(
                    "Dawka zaczynu",
                    field: .leavening,
                    value: $recipe.leaveningPercent,
                    range: recipe.leaveningKind.isPreferment ? 5...40 : 0.02...1.2
                )
                Stepper("Fermentacja: \(Int(recipe.targetFermentationHours)) h", value: $recipe.targetFermentationHours, in: 4...168, step: 1)
                    .onChange(of: recipe.targetFermentationHours) { _, _ in refreshAuto() }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(FermentationDuration.presets, id: \.self) { hours in
                            Button(FermentationDuration.presetLabel(hours)) {
                                recipe.targetFermentationHours = hours
                                refreshAuto()
                                Haptics.tap()
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
                adaptedWorkflow
                adaptedW
            }
        }
    }

    private var adaptedWorkflow: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldHeader("Prowadzenie", field: .workflow)
            Picker("Prowadzenie", selection: $recipe.workflow) {
                ForEach(FermentWorkflow.allCases) { workflow in
                    Text(workflow.polishName).tag(workflow)
                }
            }
            .onChange(of: recipe.workflow) { _, _ in
                guard !applyingAuto else { return }
                locks.lock(.workflow)
            }
        }
    }

    private var adaptedW: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldHeader("Siła mąki W", field: .flourW)
            Stepper("W \(Int(recipe.flourW.rounded()))", value: $recipe.flourW, in: 160...420, step: 5)
                .onChange(of: recipe.flourW) { _, _ in
                    guard !applyingAuto else { return }
                    locks.lock(.flourW)
                    refreshAuto()
                }
        }
    }

    private var prefermentCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    PizzAppIcon(kind: .levainJar, size: 18, tint: theme.accent)
                    SectionLabel(text: "Metoda")
                }
                Picker("Metoda", selection: $recipe.prefermentStyle) {
                    ForEach(PrefermentStyle.allCases) { style in
                        Text(style.polishName).tag(style)
                    }
                }
                .disabled(recipe.leaveningKind.isPreferment)
                .onChange(of: recipe.prefermentStyle) { _, style in
                    recipe.prefermentFlourPercent = style.defaultFlourPercent
                    recipe.prefermentHours = style.defaultMaturationHours
                    refreshAuto()
                    Haptics.tap()
                }
                if recipe.usesBuiltPreferment {
                    Slider(value: $recipe.prefermentFlourPercent, in: 10...70)
                    Text("Mąka w prefermencie \(TimeFormat.percent(recipe.prefermentFlourPercent))")
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
            }
        }
    }

    private var flourCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    PizzAppIcon(kind: .flour, size: 18, tint: theme.accent)
                    SectionLabel(text: "Mieszanka mąk")
                }
                Text("Efektywne W \(Int(recommendation.effectiveW.rounded()))")
                    .font(.headline)
                    .foregroundStyle(theme.text)
                ForEach(recipe.flourBlend) { item in
                    VStack(alignment: .leading) {
                        HStack {
                            Text(item.name).foregroundStyle(theme.text)
                            Spacer()
                            Text(TimeFormat.percent(item.percent)).monospacedDigit().foregroundStyle(theme.secondary)
                        }
                        Slider(
                            value: Binding(
                                get: { item.percent },
                                set: {
                                    recipe.flourBlend = FlourBlend.setting(recipe.flourBlend, id: item.id, percent: $0)
                                    refreshAuto()
                                }
                            ),
                            in: 0...100
                        )
                    }
                }
                Button("Szybka mieszanka Saccorosso + Pizzeria") {
                    recipe.flourBlend = [
                        FlourBlendItem(flourID: "caputo-saccorosso", name: "Saccorosso", percent: 50),
                        FlourBlendItem(flourID: "caputo-pizzeria", name: "Pizzeria", percent: 50)
                    ]
                    refreshAuto()
                    Haptics.tap()
                }
                .foregroundStyle(theme.accent)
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
                    refreshAuto()
                }
            }
        }
    }

    private var ddtCard: some View {
        let scaled = DoughMath.scale(recipe)
        let water = recipe.usesBuiltPreferment ? scaled.waterToAddGrams : scaled.totalWaterGrams
        let result = DDTMath.calculate(
            DDTInput(
                targetDoughC: ddtTarget,
                roomC: ddtRoom,
                flourC: ddtFlour,
                mixer: ddtMixer,
                prefermentC: recipe.usesBuiltPreferment ? 20 : nil,
                waterGrams: water,
                coldWaterC: ddtColdWater
            )
        )
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                fieldHeader("DDT / temperatura wody", field: .ddtTarget)
                Stepper("Ciasto \(DDTMath.format(ddtTarget))", value: $ddtTarget, in: 18...28, step: 0.5)
                    .onChange(of: ddtTarget) { _, _ in
                        guard !applyingAuto else { return }
                        locks.lock(.ddtTarget)
                    }
                Stepper("Kuchnia \(DDTMath.format(ddtRoom))", value: $ddtRoom, in: 10...34, step: 0.5)
                    .onChange(of: ddtRoom) { _, _ in refreshAuto() }
                Stepper("Lodówka \(DDTMath.format(ddtFridge))", value: $ddtFridge, in: 2...8, step: 0.5)
                    .onChange(of: ddtFridge) { _, _ in refreshAuto() }
                Stepper("Mąka \(DDTMath.format(ddtFlour))", value: $ddtFlour, in: 8...30, step: 0.5)
                Picker("Wyrabianie", selection: $ddtMixer) {
                    ForEach(MixerKind.allCases) { mixer in
                        Text(mixer.polishName).tag(mixer)
                    }
                }
                Text("Woda \(DDTMath.format(result.requiredWaterC))")
                    .font(.headline)
                    .foregroundStyle(theme.text)
                if result.needsIce {
                    Text("Lód \(BakerPrecision.grams(result.iceGrams, fine: false)) · zimna woda \(BakerPrecision.grams(result.coldWaterGrams, fine: false))")
                        .foregroundStyle(theme.secondary)
                }
                Text(result.note)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
            }
        }
    }

    private var liveMathCard: some View {
        let scaled = DoughMath.scale(recipe)
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: "Gramatura na żywo")
                metric("Ciasto", BakerPrecision.grams(scaled.totalDoughGrams, fine: false))
                metric("Kula", BakerPrecision.grams(recipe.ballWeightGrams, fine: false))
                metric("W mieszanki", "\(Int(recipe.flourW.rounded()))")
                ForEach(scaled.stages) { stage in
                    Text(stage.title)
                        .font(.headline)
                        .foregroundStyle(theme.text)
                        .padding(.top, 4)
                    ForEach(stage.ingredients) { item in
                        HStack {
                            Text(item.name).foregroundStyle(theme.text)
                            Spacer()
                            Text(TimeFormat.percent(item.bakerPercent))
                                .foregroundStyle(theme.secondary)
                                .monospacedDigit()
                            Text(preciseGrams(item))
                                .foregroundStyle(theme.text)
                                .monospacedDigit()
                                .frame(width: 78, alignment: .trailing)
                        }
                        .font(.subheadline)
                    }
                }
            }
        }
    }

    private var scheduleCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: "Podział fermentacji")
                Text(recommendation.scheduleNote)
                    .foregroundStyle(theme.text)
                metric("Bulk / kuchnia", String(format: "%.1f h", recommendation.bulkHours))
                metric("Lodówka", String(format: "%.1f h", recommendation.fridgeHours))
                metric("Ogrzewanie", String(format: "%.1f h", recommendation.temperHours))
            }
        }
    }

    private func adaptedSlider(_ title: String, field: AdaptedField, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldHeader(title, field: field)
            HStack {
                Text(TimeFormat.percent(value.wrappedValue))
                    .monospacedDigit()
                    .foregroundStyle(theme.text)
                Spacer()
            }
            Slider(value: value, in: range)
                .onChange(of: value.wrappedValue) { _, _ in
                    guard !applyingAuto else { return }
                    locks.lock(field)
                }
        }
    }

    private func fieldHeader(_ title: String, field: AdaptedField) -> some View {
        HStack {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.text)
            Spacer()
            Text(locks.isManual(field) ? "Ręcznie" : "Auto")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background((locks.isManual(field) ? theme.ember : theme.olive).opacity(0.2), in: Capsule())
                .foregroundStyle(locks.isManual(field) ? theme.ember : theme.olive)
            if locks.isManual(field) {
                Button("Wróć do Auto") {
                    locks.unlock(field)
                    refreshAuto()
                    Haptics.tap()
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.accent)
            }
        }
    }

    private func metric(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(theme.secondary)
            Spacer()
            Text(value).monospacedDigit().foregroundStyle(theme.text)
        }
        .font(.subheadline)
    }

    private func preciseGrams(_ item: ScaledIngredient) -> String {
        let fine = item.id.contains("salt") || item.id.contains("yeast") || item.name.lowercased().contains("sól") || item.name.lowercased().contains("drożdż")
        return BakerPrecision.grams(item.grams, fine: fine)
    }

    private func refreshAuto() {
        applyingAuto = true
        let rec = recommendation
        recipe = DoughAdaptation.apply(recommendation: rec, to: recipe, locks: locks)
        if !locks.isManual(.ddtTarget) {
            ddtTarget = rec.ddtTarget
        }
        applyingAuto = false
    }
}
