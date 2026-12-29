import SwiftUI

enum RecipeEditorPresentation {
    case sheet
    case tab
}

struct RecipeEditorView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var customFlours: CustomFlourStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.pizzTheme) private var theme
    @State var recipe: DoughRecipe
    var presentation: RecipeEditorPresentation = .sheet
    @State private var selectedFlourID: String = FlourAtlas.all.first?.id ?? "caputo-pizzeria"
    @State private var locks = FieldLocks()
    @State private var ddtTarget: Double = 24
    @State private var ddtRoom: Double = DDTMath.defaultRoomC
    @State private var ddtFlour: Double = DDTMath.defaultFlourC
    @State private var ddtFridge: Double = 4
    @State private var ddtMixer: MixerKind = .spiral
    @State private var ddtColdWater: Double = 8
    @State private var applyingAuto = false
    @State private var saveMessage: String?
    @State private var didSeedKitchen = false
    @State private var briefText = ""
    @State private var briefMessage: String?
    @State private var aiReview: KreatorAIReview?
    @State private var aiBusy = false
    @State private var aiApplyMessage: String?
    @State private var expertMode = false
    @State private var scheduleStart: Date
    @State private var scheduleSteps: [GuideStep]
    @StateObject private var chefAI = KreatorChefAI()

    private let quickFlourIDs = ["caputo-saccorosso", "caputo-pizzeria", "caputo-nuvola", "caputo-manitoba"]

    init(recipe: DoughRecipe, presentation: RecipeEditorPresentation = .sheet) {
        let start = Date()
        _recipe = State(initialValue: recipe)
        _scheduleStart = State(initialValue: start)
        _scheduleSteps = State(initialValue: GuidedSchedule.makeSteps(for: recipe, start: start))
        self.presentation = presentation
    }

    var body: some View {
        if presentation == .sheet {
            NavigationStack { editorChrome }
        } else {
            editorChrome
        }
    }

    private var editorChrome: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    compactHeaderCard
                    if expertMode {
                        briefCard
                        crustGoalCard
                    }
                    kitchenConditionsCard
                    generatedRecipeCard
                }
                .padding(20)
                .padding(.bottom, 40)
            }
            .contentMargins(.top, DDTMath.waterHint(liveDDT.requiredWaterC) == nil ? 128 : 168, for: .scrollContent)
            .overlay(alignment: .top) {
                LiveRecipeStrip(recipe: recipe, waterC: liveDDT.requiredWaterC)
            }
            .safeAreaPadding(.bottom, 100)
            .dismissesKeyboardInteractively()
        }
        .kitchenKeyboard()
        .onAppear {
            seedKitchenIfNeeded()
            refreshAuto()
        }
        .navigationTitle(presentation == .tab ? "Kreator ciasta" : "Edycja ciasta")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if presentation == .sheet {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") {
                        saveGeneratedRecipe()
                        dismiss()
                    }
                }
            } else {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink("Moje ciasta") {
                        LibraryView(embedsNavigation: false)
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
            coldWaterC: ddtColdWater,
            ovenKind: recipe.ovenKind,
            ovenTopC: recipe.ovenTopC,
            ovenBottomC: recipe.ovenBottomC,
            crustGoal: recipe.crustGoal,
            doughGrams: recipe.totalDoughGrams
        )
    }

    private var liveDDT: DDTResult {
        let scaled = DoughMath.scale(recipe)
        let water = recipe.usesBuiltPreferment || recipe.usesLievitoMadre ? scaled.waterToAddGrams : scaled.totalWaterGrams
        return DDTMath.calculate(
            DDTInput(
                targetDoughC: ddtTarget,
                roomC: ddtRoom,
                flourC: ddtFlour,
                mixer: ddtMixer,
                prefermentC: (recipe.usesBuiltPreferment || recipe.usesLievitoMadre) ? DDTMath.defaultPrefermentC : nil,
                waterGrams: water,
                coldWaterC: ddtColdWater
            )
        )
    }

    private var compactHeaderCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(recipe.crustGoal.polishDetail) · \(Int(recipe.targetFermentationHours.rounded())) h · \(Int(recipe.ovenTopC.rounded()))/\(Int(recipe.ovenBottomC.rounded()))°C")
                            .font(.headline)
                            .foregroundStyle(theme.text)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(expertMode ? "Ekspert pokazuje wszystkie drobne ustawienia." : "Prosty: kulki, waga, czas, mąka i zaczyn.")
                            .font(.caption)
                            .foregroundStyle(theme.secondary)
                    }
                    Spacer(minLength: 8)
                    Button("Resetuj do Auto") {
                        locks.unlockAll()
                        refreshAuto()
                        Haptics.confirm()
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.accent)
                }
                HStack(spacing: 6) {
                    modeButton("Prosty", selected: !expertMode) { expertMode = false }
                    modeButton("Ekspert", selected: expertMode) { expertMode = true }
                }
                .padding(4)
                .background(theme.background, in: Capsule())
                if expertMode {
                    TextField("Nazwa zapisu", text: $recipe.name)
                        .foregroundStyle(theme.text)
                }
            }
        }
    }

    private func modeButton(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
            Haptics.tap()
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(selected ? theme.accent : Color.clear, in: Capsule())
                .foregroundStyle(selected ? Color.white : theme.text)
        }
        .buttonStyle(.plain)
    }

    private var briefCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Opisz, co robisz")
                TextField("np. 12 kulek 275g, duże ranty, piec 450/350, 72h, Nuvola + Manitoba", text: $briefText, axis: .vertical)
                    .foregroundStyle(theme.text)
                    .onSubmit {
                        KeyboardDismiss.resign()
                        applyBrief()
                    }
                Button("Wypełnij Kreator") {
                    KeyboardDismiss.resign()
                    applyBrief()
                }
                .font(.headline)
                .foregroundStyle(theme.accent)
                .disabled(briefText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                if let briefMessage {
                    Text(briefMessage)
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
            }
        }
    }

    private var aiReviewCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Zoptymalizuj z AI")
                Text(chefAI.availability.polishLabel)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                if let aiReview {
                    Text(aiReview.insight)
                        .font(.body)
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("Zastosuj sugestię AI") {
                        applyAISuggestion(aiReview)
                    }
                    .font(.headline)
                    .foregroundStyle(theme.accent)
                    if let aiApplyMessage {
                        Text(aiApplyMessage)
                            .font(.caption)
                            .foregroundStyle(theme.olive)
                    }
                } else {
                    Text("Poproś o krótką ocenę autolizy, metody i wytrzymałości mąki przy tych ustawieniach.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                }
                Button(aiBusy ? "Liczenie…" : "Zoptymalizuj z AI") {
                    Task { await runAIReview() }
                }
                .font(.headline)
                .foregroundStyle(theme.accent)
                .disabled(aiBusy)
            }
        }
    }

    private var crustGoalCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    PizzAppIcon(kind: .cornicione, size: 18, tint: theme.accent)
                    SectionLabel(text: "Jaki chcesz efekt?")
                }
                CornicioneCrossSectionView(preview: crustPreview)
                ForEach(CrustGoal.allCases) { goal in
                    Button {
                        recipe.crustGoal = goal
                        recipe.style = goal.pizzaStyle
                        refreshAuto()
                        Haptics.tap()
                    } label: {
                        HStack(spacing: 12) {
                            PizzAppIcon(kind: goal.pizzIcon, size: 22, tint: recipe.crustGoal == goal ? theme.accent : theme.secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(goal.polishName)
                                    .font(.headline)
                                    .foregroundStyle(theme.text)
                                Text(goal.polishDetail)
                                    .font(.caption)
                                    .foregroundStyle(theme.secondary)
                            }
                            Spacer()
                            if recipe.crustGoal == goal {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(theme.accent)
                            }
                        }
                        .padding(12)
                        .background(
                            (recipe.crustGoal == goal ? theme.accent.opacity(0.12) : theme.background),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var kitchenConditionsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionLabel(text: "Twoje warunki w kuchni")
            scaleCard
            timeAndLeavenCard
            flourCard
            if expertMode {
                ovenCard
                kitchenTempsCard
            }
        }
    }

    private var generatedRecipeCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            SectionLabel(text: "Wygenerowane ciasto")
            recommendationCard
            liveMathCard
            DoughGuideLink(recipe: recipe, mixer: ddtMixer)
            if expertMode {
                aiReviewCard
                adaptationCard
                prefermentCard
                ddtCard
            }
            scheduleCard
            actionCard
        }
    }

    private var ovenCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(
                    title: "Profil pieca",
                    subtitle: "Góra piecze rant, dół piecze spód. Ustaw prawdziwe temperatury swojego pieca.",
                    systemImage: "oven.fill",
                    termID: "piec"
                )
                LabeledPickerRow(title: "Rodzaj pieca", termID: "piec", selection: $recipe.ovenKind) {
                    ForEach(OvenKind.allCases) { kind in
                        Text(kind.polishName).tag(kind)
                    }
                }
                .onChange(of: recipe.ovenKind) { _, kind in
                    recipe.ovenTopC = kind.defaultTopC
                    recipe.ovenBottomC = kind.defaultBottomC
                    refreshAuto()
                    Haptics.tap()
                }
                Text("\(Int(recipe.ovenTopC.rounded()))°C góra / \(Int(recipe.ovenBottomC.rounded()))°C dół")
                    .font(.title3.weight(.semibold).monospacedDigit())
                    .foregroundStyle(theme.text)
                EditableSliderRow(title: "Temperatura góry", value: $recipe.ovenTopC, range: 180...550, step: 5, unit: "°C", digits: 0) {
                    refreshAuto()
                }
                EditableSliderRow(title: "Temperatura dołu", value: $recipe.ovenBottomC, range: 160...550, step: 5, unit: "°C", digits: 0) {
                    refreshAuto()
                }
                if recipe.ovenKind == .electric {
                    Button("Preset 450°C góra / 350°C dół") {
                        recipe.ovenTopC = 450
                        recipe.ovenBottomC = 350
                        refreshAuto()
                        Haptics.tap()
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.accent)
                }
                OvenHeatMapView(topC: recipe.ovenTopC, bottomC: recipe.ovenBottomC)
                Text(recommendation.bakeAdvice)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
            }
        }
    }

    private var crustPreview: CrustPreview {
        CrustPreviewMath.predict(
            hydration: recipe.hydrationPercent,
            hours: recipe.targetFermentationHours,
            flourW: recommendation.effectiveW,
            ovenTopC: recipe.ovenTopC,
            ovenBottomC: recipe.ovenBottomC,
            goal: recipe.crustGoal
        )
    }

    private var recommendationCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(
                    title: "Rekomendowane ciasto",
                    subtitle: "To jest skrót tego, co PizzApp ułożył z Twoich ustawień.",
                    systemImage: "text.badge.checkmark"
                )
                Text(liveSummary)
                    .font(.body)
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(recommendation.handlingCue)
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                if locks.manual.isEmpty == false {
                    Text("Pola oznaczone Ręcznie zostają bez zmian.")
                        .font(.caption)
                        .foregroundStyle(theme.ember)
                }
            }
        }
    }

    private var liveSummary: String {
        var text = recommendation.summary
        if locks.isManual(.hydration) {
            text += " Hydracja zostaje ręczna na \(TimeFormat.percent(recipe.hydrationPercent))."
        }
        if locks.isManual(.oil) || locks.isManual(.sugar) {
            text += " Oliwa albo cukier są ustawione ręcznie."
        }
        return text
    }

    private var scaleCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(
                    title: "Skala",
                    subtitle: "Ile kulek robisz i ile waży jedna kulka. Od tego zależą wszystkie gramy.",
                    systemImage: "circle.grid.3x3.fill"
                )
                BallCountEditor(count: $recipe.ballCount)
                fieldHeader("Waga kuli", field: .ballWeight)
                EditableSliderRow(title: "", value: $recipe.ballWeightGrams, range: 80...1200, step: 5, unit: "g", digits: 0) {
                    guard !applyingAuto else { return }
                    locks.lock(.ballWeight)
                }
            }
        }
    }

    private var adaptationCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 14) {
                CardHeader(
                    title: "Auto / Ręcznie",
                    subtitle: "Auto liczy hydrację, sól i dawkę zaczynu. Ręcznie zostawia Twoją liczbę.",
                    systemImage: "wand.and.stars"
                )
                adaptedSlider("Hydracja", field: .hydration, value: $recipe.hydrationPercent, range: 45...100)
                Text("Bezpieczny zakres mąki: \(TimeFormat.percent(recommendation.hydrationMin))–\(TimeFormat.percent(recommendation.hydrationMax))")
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                adaptedSlider("Sól", field: .salt, value: $recipe.saltPercent, range: 1.5...3.5)
                adaptedSlider("Oliwa", field: .oil, value: $recipe.oilPercent, range: 0...8)
                adaptedSlider("Cukier / słód", field: .sugar, value: $recipe.sugarPercent, range: 0...4)
                adaptedSlider(
                    recipe.usesMolinoGrassi ? "Dawka Molino Grassi (% mąki)" : "Dawka zaczynu",
                    field: .leavening,
                    value: $recipe.leaveningPercent,
                    range: recipe.leaveningKind.isPreferment ? 5...40 : (recipe.usesMolinoGrassi ? 0.1...8 : 0.02...1.2)
                )
                adaptedWorkflow
                adaptedW
            }
        }
    }

    private var kitchenTempsCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(
                    title: "Temperatury kuchni",
                    subtitle: "Ciepła kuchnia przyspiesza ciasto. Zimna lodówka je spowalnia.",
                    systemImage: "thermometer.medium",
                    termID: "temperatury"
                )
                EditableSliderRow(title: "Kuchnia", value: $ddtRoom, range: 10...34, step: 0.5, unit: "°C", digits: 1) {
                    refreshAuto()
                }
                EditableSliderRow(title: "Lodówka", value: $ddtFridge, range: 2...8, step: 0.5, unit: "°C", digits: 1) {
                    refreshAuto()
                }
                EditableSliderRow(title: "Mąka", value: $ddtFlour, range: 8...30, step: 0.5, unit: "°C", digits: 1)
            }
        }
    }

    private var timeAndLeavenCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(
                    title: "Czas i zaczyn",
                    subtitle: recipe.usesMolinoGrassi ? "Molino Grassi: trzymaj dawkę bazową 4% mąki według karty producenta." : "Im dłużej ciasto leży, tym mniej zaczynu potrzebuje.",
                    systemImage: "clock.fill",
                    termID: "puntata"
                )
                EditableSliderRow(title: "Fermentacja", value: $recipe.targetFermentationHours, range: 4...168, step: 1, unit: "h", digits: 0, glossaryID: "puntata") {
                    refreshAuto()
                }
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 78), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(FermentationDuration.presets, id: \.self) { hours in
                        Button(FermentationDuration.presetLabel(hours)) {
                            recipe.targetFermentationHours = hours
                            refreshAuto()
                            Haptics.tap()
                        }
                        .buttonStyle(.bordered)
                        .fixedSize()
                    }
                }
                LabeledPickerRow(title: "Rodzaj zaczynu", selection: $recipe.leaveningKind) {
                    ForEach(LeaveningKind.allCases) { kind in
                        Text(kind.polishName).tag(kind)
                    }
                }
                .onChange(of: recipe.leaveningKind) { _, kind in
                    locks.unlock(.leavening)
                    if kind == .lievitoMadre || kind == .molinoGrassi {
                        recipe.prefermentStyle = .direct
                    }
                    refreshAuto()
                    Haptics.tap()
                }
                if recipe.usesMolinoGrassi {
                    Text("Aktywny suchy zakwas w proszku z drożdżami piekarskimi. Zalecana dawka producenta: 4% masy mąki. Nie wymaga rinfresco i nie wnosi wody jak żywa pasta madre.")
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if recipe.usesLievitoMadre {
                    lievitoMadreControls
                }
            }
        }
    }

    private var lievitoMadreControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            SegmentedChoice(
                title: "Typ Lievito Madre",
                termID: recipe.lievitoMadreStyle == .pastaMadre ? "pastaMadre" : "licoli",
                selection: $recipe.lievitoMadreStyle,
                label: { $0.polishName }
            )
            .onChange(of: recipe.lievitoMadreStyle) { _, style in
                recipe.lievitoMadreHydrationPercent = style.defaultHydrationPercent
                refreshAuto()
                Haptics.tap()
            }
            if expertMode {
                if recipe.lievitoMadreStyle == .pastaMadre {
                    EditableSliderRow(title: "Hydracja Pasta Madre", value: $recipe.lievitoMadreHydrationPercent, range: 45...50, step: 1, unit: "%", digits: 0, glossaryID: "hydracjaPastaMadre") {
                        refreshAuto()
                    }
                }
                HStack {
                    Toggle("Hybryda: Lievito Madre + ślad drożdży", isOn: $recipe.usesHybridYeast)
                    InfoHelpButton(termID: "hybryda")
                }
                .onChange(of: recipe.usesHybridYeast) { _, _ in refreshAuto() }
                if recipe.usesHybridYeast {
                    EditableSliderRow(title: "Drożdże hybrydowe", value: $recipe.hybridYeastPercent, range: 0.01...0.08, step: 0.01, unit: "%", digits: 2, glossaryID: "hybryda") {
                        refreshAuto()
                    }
                }
                EditableSliderRow(title: "Rezerwa rinfresco", value: $recipe.rinfrescoReserveGrams, range: 50...300, step: 25, unit: "g", digits: 0, glossaryID: "rezerwa")
            }
            NavigationLink("Kalkulator odświeżania") {
                RinfrescoCalculatorView(recipe: recipe)
            }
            .font(.headline)
            .foregroundStyle(theme.accent)
        }
    }

    private var adaptedWorkflow: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldHeader("Prowadzenie", field: .workflow)
            LabeledPickerRow(title: "Prowadzenie fermentacji", selection: $recipe.workflow) {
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
            EditableSliderRow(title: "Siła mąki W", value: $recipe.flourW, range: 160...420, step: 5, unit: "W", digits: 0) {
                guard !applyingAuto else { return }
                locks.lock(.flourW)
                refreshAuto()
            }
        }
    }

    private var prefermentCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(
                    title: "Metoda",
                    subtitle: "Ciasto bezpośrednie jest najprostsze. Poolish i biga dają więcej smaku i rantu.",
                    systemImage: "drop.fill",
                    termID: recipe.prefermentStyle == .biga ? "biga" : (recipe.prefermentStyle == .poolish ? "poolish" : "autoliza")
                )
                fieldHeader("Metoda", field: .method)
                LabeledPickerRow(title: "Metoda zaczynu", selection: $recipe.prefermentStyle) {
                    ForEach(PrefermentStyle.allCases) { style in
                        Text(style.polishName).tag(style)
                    }
                }
                .disabled(recipe.leaveningKind.isPreferment)
                .onChange(of: recipe.prefermentStyle) { _, style in
                    guard !applyingAuto else { return }
                    locks.lock(.method)
                    recipe.prefermentFlourPercent = style.defaultFlourPercent
                    recipe.prefermentHours = style.defaultMaturationHours
                    refreshAuto()
                    Haptics.tap()
                }
                if recipe.usesBuiltPreferment {
                    EditableSliderRow(title: "Mąka w prefermencie", value: $recipe.prefermentFlourPercent, range: 10...70, step: 1, unit: "%", digits: 0)
                }
            }
        }
    }

    private var flourCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(
                    title: "Mieszanka mąk",
                    subtitle: "W i białko liczą się z udziału każdej mąki, na przykład Saccorosso W 310 z Pizzerią W 270.",
                    systemImage: "leaf.fill",
                    termID: "silaW"
                )
                HStack {
                    MetricChip(label: "W mieszanki", value: "\(Int(recommendation.effectiveW.rounded()))")
                    MetricChip(label: "Białko", value: proteinLabel)
                    MetricChip(label: "Mąki", value: "\(recipe.flourBlend.count)/4")
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(quickFlourIDs, id: \.self) { id in
                            if let flour = FlourAtlas.flour(id: id, extras: customFlours.flours) {
                                Button(flour.name) {
                                    addFlour(flour)
                                }
                                .buttonStyle(.bordered)
                                .disabled(recipe.flourBlend.contains(where: { $0.flourID == flour.id }) || recipe.flourBlend.count >= 4)
                            }
                        }
                    }
                }
                .dismissesKeyboardInteractively()
                ForEach(recipe.flourBlend) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(item.name).foregroundStyle(theme.text)
                            Spacer()
                            if recipe.flourBlend.count > 1 {
                                Button {
                                    recipe.flourBlend.removeAll { $0.id == item.id }
                                    recipe.flourBlend = FlourBlend.normalized(recipe.flourBlend)
                                    refreshAuto()
                                    Haptics.tap()
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundStyle(theme.secondary)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Usuń \(item.name)")
                            }
                        }
                        EditableSliderRow(
                            title: "Udział",
                            value: Binding(
                                get: { item.percent },
                                set: {
                                    recipe.flourBlend = FlourBlend.setting(recipe.flourBlend, id: item.id, percent: $0)
                                    refreshAuto()
                                }
                            ),
                            range: 0...100,
                            step: 1,
                            unit: "%",
                            digits: 0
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
                LabeledPickerRow(title: "Dodaj mąkę", selection: $selectedFlourID) {
                    ForEach(FlourAtlas.catalog(custom: customFlours.flours)) { flour in
                        Text(flour.name).tag(flour.id)
                    }
                }
                Button("Dodaj do mieszanki") {
                    guard let flour = FlourAtlas.flour(id: selectedFlourID, extras: customFlours.flours) else { return }
                    addFlour(flour)
                }
                .disabled(recipe.flourBlend.count >= 4)
            }
        }
    }

    private var proteinLabel: String {
        if let protein = recommendation.proteinPercent {
            return TimeFormat.percent(protein)
        }
        return "—"
    }

    private var ddtCard: some View {
        let result = liveDDT
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(
                    title: "DDT / temperatura wody",
                    subtitle: "Cel to ciasto 23–25°C na koniec miesienia. Za ciepła woda przyspiesza fermentację.",
                    systemImage: "drop.fill",
                    termID: "ddt"
                )
                fieldHeader("DDT / temperatura wody", field: .ddtTarget)
                EditableSliderRow(title: "Ciasto", value: $ddtTarget, range: 18...28, step: 0.5, unit: "°C", digits: 1, glossaryID: "ddt") {
                    guard !applyingAuto else { return }
                    locks.lock(.ddtTarget)
                }
                LabeledPickerRow(title: "Wyrabianie", selection: $ddtMixer) {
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
                if let hint = DDTMath.waterHint(result.requiredWaterC) {
                    Text(hint)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.ember)
                }
            }
        }
    }

    private var liveMathCard: some View {
        let scaled = DoughMath.scale(recipe)
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 8) {
                CardHeader(
                    title: "Gramatura na żywo",
                    subtitle: "To są gramy, które ważysz do dzieży. Liczby zmieniają się od razu, gdy ruszysz suwak.",
                    systemImage: "scalemass.fill"
                )
                metric("Ciasto", BakerPrecision.grams(scaled.totalDoughGrams, fine: false))
                metric("Kula", BakerPrecision.grams(recipe.ballWeightGrams, fine: false))
                metric("W mieszanki", "\(Int(recipe.flourW.rounded()))")
                if recipe.usesLievitoMadre, let preferment = scaled.preferment {
                    metric("Lievito Madre dojrzały", BakerPrecision.grams(preferment.totalGrams, fine: false))
                    metric("Mąka z zaczynu", BakerPrecision.grams(preferment.flourGrams, fine: false))
                    metric("Woda z zaczynu", BakerPrecision.grams(preferment.waterGrams, fine: false))
                    metric("Mąka do dzieży", BakerPrecision.grams(scaled.flourToAddGrams, fine: false))
                    metric("Woda do dzieży", BakerPrecision.grams(scaled.waterToAddGrams, fine: false))
                    Text("Hydracja \(TimeFormat.percent(recipe.hydrationPercent)) liczy mąkę i wodę z Lievito Madre. Do dzieży ważysz tylko resztę.")
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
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
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(
                    title: "Edytuj kroki procesu",
                    subtitle: "Zmień nazwę i dokładną datę każdego etapu. Twoje ustawienia trafią do nowej partii i przypomnień.",
                    systemImage: "calendar"
                )
                HStack {
                    Text("Start harmonogramu")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.text)
                    Spacer()
                    DatePicker("Start", selection: $scheduleStart, displayedComponents: [.date, .hourAndMinute])
                        .labelsHidden()
                        .onChange(of: scheduleStart) { _, _ in
                            resetSchedule()
                        }
                }
                ForEach(scheduleSteps) { step in
                    VStack(alignment: .leading, spacing: 8) {
                        TextField("Nazwa kroku", text: titleBinding(for: step.id))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.text)
                        HStack {
                            Text(step.kind.polishTitle)
                                .font(.caption)
                                .foregroundStyle(theme.secondary)
                            Spacer()
                            DatePicker("Termin", selection: dateBinding(for: step.id), displayedComponents: [.date, .hourAndMinute])
                                .labelsHidden()
                        }
                    }
                    .padding(12)
                    .background(theme.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                Button("Przywróć automatyczny harmonogram") {
                    resetSchedule()
                    Haptics.tap()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.accent)
                Text("Możesz ustawić własne godziny autolizy, dodania zakwasu, składania, lodówki, kulkowania, ogrzewania i wypieku. Kolejność jest automatycznie sortowana według czasu.")
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
            }
        }
    }

    private func dateBinding(for id: UUID) -> Binding<Date> {
        Binding(
            get: { scheduleSteps.first(where: { $0.id == id })?.scheduledAt ?? scheduleStart },
            set: { newDate in
                guard let index = scheduleSteps.firstIndex(where: { $0.id == id }) else { return }
                scheduleSteps[index].scheduledAt = newDate
                scheduleSteps.sort { $0.scheduledAt < $1.scheduledAt }
            }
        )
    }

    private func titleBinding(for id: UUID) -> Binding<String> {
        Binding(
            get: { scheduleSteps.first(where: { $0.id == id })?.title ?? "" },
            set: { newTitle in
                guard let index = scheduleSteps.firstIndex(where: { $0.id == id }) else { return }
                scheduleSteps[index].title = newTitle
            }
        )
    }

    private func resetSchedule() {
        scheduleSteps = GuidedSchedule.makeSteps(for: recipe, start: scheduleStart)
    }

    private var actionCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionLabel(text: "Co dalej")
                PrimaryButton(title: "Rozpocznij tę partię", systemImage: "play.fill") {
                    startGeneratedBatch()
                }
                Button {
                    saveGeneratedRecipe()
                    Haptics.confirm()
                } label: {
                    Text("Zapisz do Moich ciast")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(theme.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .foregroundStyle(theme.text)
                }
                .buttonStyle(.plain)
                if let saveMessage {
                    Text(saveMessage)
                        .font(.caption)
                        .foregroundStyle(theme.olive)
                }
            }
        }
    }

    private func addFlour(_ flour: FlourRecord) {
        if recipe.flourBlend.contains(where: { $0.flourID == flour.id }) { return }
        guard recipe.flourBlend.count < 4 else { return }
        recipe.flourBlend.append(FlourBlendItem(flourID: flour.id, name: flour.name, percent: 10))
        recipe.flourBlend = FlourBlend.normalized(recipe.flourBlend)
        refreshAuto()
        Haptics.tap()
    }

    private func adaptedSlider(_ title: String, field: AdaptedField, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldHeader(title, field: field)
            EditableSliderRow(
                title: "",
                value: value,
                range: range,
                unit: "%",
                digits: field == .leavening && !recipe.leaveningKind.isPreferment ? 2 : 1,
                glossaryID: GlossaryCatalog.id(forTitle: title)
            ) {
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
            if let term = GlossaryCatalog.id(forTitle: title) {
                InfoHelpButton(termID: term)
            }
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
        recipe.style = recipe.crustGoal.pizzaStyle
        let rec = recommendation
        recipe = DoughAdaptation.apply(recommendation: rec, to: recipe, locks: locks)
        if !locks.isManual(.ddtTarget) {
            ddtTarget = rec.ddtTarget
        }
        DispatchQueue.main.async {
            applyingAuto = false
        }
    }

    private func seedKitchenIfNeeded() {
        guard !didSeedKitchen else { return }
        didSeedKitchen = true
        if store.activePresetID != nil, let preset = store.activePreset {
            ddtRoom = preset.ambientC
            ddtFlour = preset.flourC
            ddtFridge = preset.fridgeC
        } else {
            ddtRoom = DDTMath.defaultRoomC
            ddtFlour = DDTMath.defaultFlourC
        }
        if presentation == .tab, let oven = store.activeOven {
            recipe.ovenKind = oven.kind
            recipe.ovenTopC = oven.topC
            recipe.ovenBottomC = oven.bottomC
        }
        if recipe.name.isEmpty || recipe.name == "Neapolitańska 48 h" {
            recipe.name = KreatorMath.generatedName(for: recipe)
        }
    }

    private func preparedRecipe() -> DoughRecipe {
        var copy = recipe
        if copy.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            copy.name = KreatorMath.generatedName(for: copy)
        }
        copy.flourBlend = FlourBlend.normalized(copy.flourBlend)
        return copy
    }

    private func saveGeneratedRecipe() {
        let copy = preparedRecipe()
        recipe = copy
        store.saveRecipe(copy)
        saveMessage = "Zapisano w Moich ciastach."
    }

    private func applyBrief() {
        let brief = KreatorBriefParser.parse(briefText, extras: customFlours.flours)
        guard !brief.isEmpty else {
            briefMessage = "Nie rozpoznałem liczb ani mąk. Spróbuj: 12 kulek 275g, duże ranty, piec 450/350, 72h."
            return
        }
        recipe = KreatorBriefParser.apply(brief, to: recipe)
        if brief.ballWeightGrams != nil { locks.lock(.ballWeight) }
        if brief.method != nil { locks.lock(.method) }
        refreshAuto()
        briefMessage = "Kreator uzupełniony z Twojego opisu."
        Haptics.confirm()
    }

    private func runAIReview() async {
        aiBusy = true
        chefAI.refreshAvailability()
        let rec = recommendation
        aiReview = await chefAI.review(
            state: KreatorReviewState(
                recipe: recipe,
                roomC: ddtRoom,
                fridgeC: ddtFridge,
                flourC: ddtFlour,
                effectiveW: rec.effectiveW,
                locks: locks
            ),
            recommendation: rec
        )
        aiBusy = false
    }

    private func applyAISuggestion(_ review: KreatorAIReview) {
        recipe = KreatorChefFallback.apply(review, to: recipe, locks: locks)
        refreshAuto()
        aiApplyMessage = locks.manual.isEmpty
            ? "Sugestia AI weszła w pola Auto."
            : "Sugestia AI zmieniła tylko pola Auto. Ręcznie zostaje bez zmian."
        Haptics.confirm()
    }

    private func startGeneratedBatch() {
        let copy = preparedRecipe()
        recipe = copy
        store.startBatch(from: copy, start: scheduleStart, name: copy.name, applyLastAdjustment: false, customSteps: scheduleSteps)
        saveMessage = "Partia ruszyła. Harmonogram jest na Kuchni."
        if presentation == .sheet {
            dismiss()
        }
    }
}

enum KreatorMath {
    static func generatedName(for recipe: DoughRecipe) -> String {
        "\(recipe.crustGoal.polishDetail) · \(Int(recipe.targetFermentationHours.rounded())) h · \(Int(recipe.ovenTopC.rounded()))/\(Int(recipe.ovenBottomC.rounded()))°C"
    }

    static func seededRecipe(oven: OvenProfile?) -> DoughRecipe {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.crustGoal = .canotto
        recipe.style = .neapolitan
        recipe.name = ""
        if let oven {
            recipe.ovenKind = oven.kind
            recipe.ovenTopC = oven.topC
            recipe.ovenBottomC = oven.bottomC
        } else {
            recipe.ovenKind = .electric
            recipe.ovenTopC = 450
            recipe.ovenBottomC = 350
        }
        recipe.name = generatedName(for: recipe)
        return recipe
    }
}
