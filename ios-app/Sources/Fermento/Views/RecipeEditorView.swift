import SwiftUI

enum RecipeEditorPresentation {
    case sheet
    case tab
}

private enum CalculatorWorkspace: String, CaseIterable, Identifiable {
    case batch
    case recipe
    case process

    var id: String { rawValue }

    var title: String {
        switch self {
        case .batch: return "Partia"
        case .recipe: return "Receptura"
        case .process: return "Proces"
        }
    }

    var subtitle: String {
        switch self {
        case .batch: return "Ustal ilość produkcji i od razu zobacz gotową gramaturę."
        case .recipe: return "Dobierz mąki, metodę fermentacji i skład receptury."
        case .process: return "Ustaw warunki, temperatury, harmonogram i przygotowanie wsadów."
        }
    }
}

private enum BatchTargetMode: String, CaseIterable, Identifiable {
    case balls
    case doughMass
    case flourMass

    var id: String { rawValue }

    var title: String {
        switch self {
        case .balls: return "Kulki"
        case .doughMass: return "Masa ciasta"
        case .flourMass: return "Ilość mąki"
        }
    }

    var fieldTitle: String {
        switch self {
        case .balls: return "Liczba kulek i gramatura"
        case .doughMass: return "Docelowa masa całego ciasta"
        case .flourMass: return "Ilość mąki, którą masz"
        }
    }

    var explanation: String {
        switch self {
        case .balls: return "Ustaw liczbę porcji i wagę jednej kulki. Fermento wyliczy całą partię."
        case .doughMass: return "Wpisz, ile gotowego ciasta chcesz otrzymać. Liczba kulek pozostaje Twoim podziałem."
        case .flourMass: return "Wpisz ilość mąki, którą masz na produkcję. Fermento dobierze masę ciasta i wagę kulek."
        }
    }

    var quickTargets: [Double] {
        switch self {
        case .balls: return []
        case .doughMass: return [5_000, 10_000, 15_000, 20_000, 25_000]
        case .flourMass: return [3_000, 5_000, 7_500, 10_000, 15_000]
        }
    }
}

private enum ScheduleAnchorMode: String, CaseIterable, Identifiable {
    case start
    case bake

    var id: String { rawValue }
}

private struct SavedFlourBlendRecord: Codable, Identifiable {
    var id: UUID
    var name: String
    var items: [FlourBlendItem]
}

private struct RecipeIngredientGroup: Identifiable {
    let id: String
    let title: String
    let artwork: IngredientArtworkKind
    let ingredients: [ScaledIngredient]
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
    @AppStorage("fermento.kreator.fullControl") private var expertMode = false
    @AppStorage("fermento.savedFlourBlends.v1") private var savedFlourBlendsJSON = "[]"
    @State private var savedBlendName = ""
    @State private var scheduleStart: Date
    @State private var scheduleBakeTarget: Date
    @State private var scheduleAnchorMode: ScheduleAnchorMode = .start
    @State private var scheduleSteps: [GuideStep]
    @State private var scheduleWasCustomized = false
    @State private var activeWorkspace: CalculatorWorkspace = .batch
    @State private var showRecipeDetails = false
    @State private var showProcessDetails = false
    @State private var batchTargetMode: BatchTargetMode = .balls
    @State private var batchTargetDraft = ""
    @State private var batchTargetMessage: String?
    @StateObject private var chefAI = KreatorChefAI()

    private let quickFlourIDs = ["caputo-saccorosso", "caputo-pizzeria", "caputo-nuvola", "caputo-manitoba"]

    init(recipe: DoughRecipe, presentation: RecipeEditorPresentation = .sheet) {
        let start = Date()
        _recipe = State(initialValue: recipe)
        _scheduleStart = State(initialValue: start)
        let initialSteps = GuidedSchedule.makeSteps(for: recipe, start: start)
        _scheduleSteps = State(initialValue: initialSteps)
        _scheduleBakeTarget = State(initialValue: initialSteps.last?.scheduledAt ?? start.addingTimeInterval(recipe.targetFermentationHours * 3600))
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
                    }
                    workspaceSwitcher
                    workspaceHeading
                    workspaceContent
                    actionCard
                }
                .padding(20)
                .padding(.bottom, 40)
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

    private var workspaceSwitcher: some View {
        let steps = CalculatorWorkspace.allCases
        let current = steps.firstIndex(of: activeWorkspace) ?? 0
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("KALKULATOR")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(1.4)
                    .foregroundStyle(theme.secondary)
                Spacer()
                Text("KROK \(current + 1) / \(steps.count)")
                    .font(.system(size: 10, weight: .bold).monospacedDigit())
                    .tracking(1)
                    .foregroundStyle(theme.ember)
            }
            HStack(spacing: 8) {
                ForEach(Array(steps.enumerated()), id: \.element.id) { index, step in
                    Button {
                        activeWorkspace = step
                        KeyboardDismiss.resign()
                        Haptics.tap()
                    } label: {
                        VStack(alignment: .leading, spacing: 9) {
                            HStack {
                                Text(String(format: "%02d", index + 1))
                                    .font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit())
                                Spacer(minLength: 0)
                                if activeWorkspace == step {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 10, weight: .bold))
                                }
                            }
                            Text(step.title)
                                .font(.system(size: 12, weight: .bold))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .foregroundStyle(activeWorkspace == step ? Color.black : theme.text)
                        .padding(11)
                        .frame(maxWidth: .infinity, minHeight: 65, alignment: .leading)
                        .background(activeWorkspace == step ? theme.ember : theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(activeWorkspace == step ? Color.clear : theme.cardStroke, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(activeWorkspace == step ? .isSelected : [])
                }
            }
        }
        .onChange(of: activeWorkspace) { _, _ in KeyboardDismiss.resign() }
    }

    private var workspaceHeading: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(activeWorkspace.title)
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .tracking(-0.5)
                .foregroundStyle(theme.text)
            Text(activeWorkspace.subtitle)
                .font(.subheadline)
                .foregroundStyle(theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 2)
        .padding(.top, 2)
    }

    @ViewBuilder
    private var workspaceContent: some View {
        switch activeWorkspace {
        case .batch:
            VStack(alignment: .leading, spacing: 16) {
                crustGoalCard
                scaleCard
                recommendationCard
            }
        case .recipe:
            VStack(alignment: .leading, spacing: 14) {
                timeAndLeavenCard
                liveMathCard
                ArtisanCard {
                    DisclosureGroup(isExpanded: $showRecipeDetails) {
                        VStack(alignment: .leading, spacing: 14) {
                            flourCard
                            recipeProcessCard
                            if expertMode {
                                if recipe.usesBuiltPreferment { prefermentCard }
                                adaptationCard
                                aiReviewCard
                            }
                        }
                        .padding(.top, 14)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "list.bullet.rectangle").foregroundStyle(theme.ember)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Skład i technologia").font(.subheadline.weight(.semibold)).foregroundStyle(theme.text)
                                Text("Mąki, dodatki, metoda i kontrola ekspercka").font(.caption).foregroundStyle(theme.secondary)
                            }
                        }
                    }
                    .tint(theme.ember)
                }
            }
        case .process:
            VStack(alignment: .leading, spacing: 14) {
                fermentationPreviewCard
                scheduleCard
                ArtisanCard {
                    DisclosureGroup(isExpanded: $showProcessDetails) {
                        VStack(alignment: .leading, spacing: 14) {
                            kitchenTempsCard
                            ovenCard
                            ddtCard
                            mixerCapacityCard
                            DoughGuideLink(recipe: recipe, mixer: ddtMixer)
                        }
                        .padding(.top, 14)
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "thermometer.medium").foregroundStyle(theme.ember)
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Warunki i ustawienia techniczne").font(.subheadline.weight(.semibold)).foregroundStyle(theme.text)
                                Text("Temperatury, piec, DDT i możliwości miksera").font(.caption).foregroundStyle(theme.secondary)
                            }
                        }
                    }
                    .tint(theme.ember)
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
            flourWOverride: locks.isManual(.flourW) ? recipe.flourW : nil,
            hydrationOverride: locks.isManual(.hydration) ? recipe.hydrationPercent : nil,
            saltOverride: locks.isManual(.salt) ? recipe.saltPercent : nil,
            workflowOverride: locks.isManual(.workflow) ? recipe.workflow : nil,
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

    private var recipeCardPreviewBatch: DoughBatch {
        let start = scheduleSteps.first?.scheduledAt ?? scheduleStart
        return DoughBatch(
            name: recipe.name.isEmpty ? "Karta receptury" : recipe.name,
            recipe: recipe,
            startedAt: start,
            steps: scheduleSteps
        )
    }

    private var liveDDT: DDTResult {
        let scaled = DoughMath.scale(recipe)
        let water = scaled.preferment == nil ? scaled.totalWaterGrams : scaled.waterToAddGrams
        return DDTMath.calculate(
            DDTInput(
                targetDoughC: ddtTarget,
                roomC: ddtRoom,
                flourC: ddtFlour,
                mixer: ddtMixer,
                prefermentC: scaled.preferment == nil ? nil : DDTMath.defaultPrefermentC,
                waterGrams: water,
                coldWaterC: ddtColdWater
            )
        )
    }

    private var compactHeaderCard: some View {
        let scaled = DoughMath.scale(recipe)
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("TWOJA PARTIA")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(1.1)
                            .foregroundStyle(theme.secondary)
                        Text(recipe.crustGoal.polishDetail)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(theme.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }
                    Spacer(minLength: 4)
                    Button {
                        locks.unlockAll()
                        refreshAuto()
                        Haptics.confirm()
                    } label: {
                        Label("Auto", systemImage: "arrow.uturn.backward")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(theme.background, in: Capsule())
                    }
                    .foregroundStyle(theme.accent)
                    .accessibilityLabel("Przywróć automatyczne ustawienia")
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("CAŁKOWITA MASA CIASTA")
                        .font(.system(size: 9, weight: .bold))
                        .tracking(0.9)
                        .foregroundStyle(theme.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(BakerPrecision.grams(scaled.totalDoughGrams, fine: false))
                            .font(.system(size: 31, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(theme.text)
                            .contentTransition(.numericText())
                        Text("łącznie")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(theme.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 2)
                .animation(.snappy(duration: 0.22), value: scaled.totalDoughGrams)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    mainMetric("KULKI", "(recipe.ballCount)", symbol: "circle.grid.3x3.fill")
                    mainMetric("WAGA KULKI", BakerPrecision.grams(recipe.ballWeightGrams, fine: false), symbol: "scalemass")
                    mainMetric("HYDRACJA", TimeFormat.percent(recipe.hydrationPercent), symbol: "drop.fill")
                    mainMetric("FERMENTACJA", "(Int(recipe.targetFermentationHours.rounded())) h", symbol: "clock")
                }

                HStack(spacing: 6) {
                    modeButton("Szybki", selected: !expertMode) { expertMode = false }
                    modeButton("Pełna kontrola", selected: expertMode) { expertMode = true }
                }
                .padding(4)
                .background(theme.background, in: Capsule())

                if expertMode {
                    TextField("Nazwa zapisu", text: $recipe.name)
                        .font(.subheadline)
                        .foregroundStyle(theme.text)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 9)
                        .background(theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .animation(.snappy(duration: 0.22), value: recipe.ballCount)
        .animation(.snappy(duration: 0.22), value: recipe.ballWeightGrams)
        .animation(.snappy(duration: 0.22), value: recipe.hydrationPercent)
        .animation(.snappy(duration: 0.22), value: recipe.targetFermentationHours)
    }

    private func mainMetric(_ title: String, _ value: String, symbol: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.caption.weight(.semibold))
                .foregroundStyle(theme.accent)
                .frame(width: 20)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.5)
                    .foregroundStyle(theme.secondary)
                Text(value)
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 9)
        .background(theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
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
                SectionLabel(text: "Ocena receptury")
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
                        Text("Dostaniesz krótką ocenę autolizy, metody i wytrzymałości mąki przy tych ustawieniach.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                }
                Button(aiBusy ? "Analizuję…" : chefAI.availability == .foundationModels ? "Poproś model Apple o ocenę" : "Pokaż ocenę regułową") {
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
                    FermentoIcon(kind: .cornicione, size: 18, tint: theme.accent)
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
                            FermentoIcon(kind: goal.pizzIcon, size: 22, tint: recipe.crustGoal == goal ? theme.accent : theme.secondary)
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
            SectionLabel(text: "Ustawienia ciasta")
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
            SectionLabel(text: "Receptura i prowadzenie")
            recommendationCard
            liveMathCard
            mixerCapacityCard
            DoughGuideLink(recipe: recipe, mixer: ddtMixer)
            if expertMode {
                aiReviewCard
                adaptationCard
                if recipe.usesBuiltPreferment {
                    prefermentCard
                }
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
                    subtitle: "To jest skrót tego, co Fermento ułożył z Twoich ustawień.",
                    systemImage: "text.badge.checkmark"
                )
                Text(liveSummary)
                    .font(.body)
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                Text(recommendation.handlingCue)
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                if recipe.ovenKind == .electric {
                    ElectricOvenAnimation(topC: recipe.ovenTopC, bottomC: recipe.ovenBottomC)
                } else {
                    OvenHeatMapView(topC: recipe.ovenTopC, bottomC: recipe.ovenBottomC)
                }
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
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(
                    title: "Ilość produkcji",
                    subtitle: "Możesz zacząć od kulek, całkowitej masy ciasta albo ilości mąki. Fermento przeliczy pozostałe wartości.",
                    systemImage: "scalemass.fill"
                )
                Picker("Sposób liczenia", selection: $batchTargetMode) {
                    ForEach(BatchTargetMode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                Text(batchTargetMode.explanation)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                BallCountEditor(count: $recipe.ballCount)

                if batchTargetMode == .balls {
                    fieldHeader("Waga kulki", field: .ballWeight)
                    EditableSliderRow(title: "", value: $recipe.ballWeightGrams, range: 80...1200, step: 5, unit: "g", digits: 0) {
                        guard !applyingAuto else { return }
                        locks.lock(.ballWeight)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 9) {
                        Text(batchTargetMode.fieldTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.text)
                        HStack(spacing: 10) {
                            TextField("np. 15000", text: $batchTargetDraft)
                                .keyboardType(.numberPad)
                                .font(.title3.weight(.bold).monospacedDigit())
                                .foregroundStyle(theme.text)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 12)
                                .background(theme.background, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                                        .stroke(theme.cardStroke, lineWidth: 1)
                                }
                                .onSubmit { applyBatchTarget() }
                            Text("g")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(theme.secondary)
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 7) {
                                ForEach(batchTargetMode.quickTargets, id: \.self) { grams in
                                    Button(PolishFormat.decimal(grams / 1000, digits: grams.truncatingRemainder(dividingBy: 1000) == 0 ? 0 : 1) + " kg") {
                                        batchTargetDraft = String(Int(grams))
                                        batchTargetMessage = nil
                                        Haptics.tap()
                                    }
                                    .font(.caption.weight(.semibold))
                                    .buttonStyle(.bordered)
                                    .tint(theme.accent)
                                }
                            }
                        }
                        Button {
                            KeyboardDismiss.resign()
                            applyBatchTarget()
                        } label: {
                            Label("Przelicz partię", systemImage: "arrow.triangle.2.circlepath")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 11)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(theme.accent)

                        HStack(spacing: 6) {
                            Image(systemName: "equal.circle")
                                .foregroundStyle(theme.accent)
                            Text("Po przeliczeniu: \(recipe.ballCount) × \(BakerPrecision.grams(recipe.ballWeightGrams, fine: false))")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(theme.text)
                        }
                    }
                    if let batchTargetMessage {
                        Text(batchTargetMessage)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(batchTargetMessage.hasPrefix("Wpisz") || batchTargetMessage.hasPrefix("Ta ilość") ? theme.ember : theme.olive)
                    }
                }

                HStack {
                    Text("Cała partia")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.secondary)
                    Spacer()
                    Text(BakerPrecision.grams(DoughMath.scale(recipe).totalDoughGrams, fine: false))
                        .font(.headline.weight(.bold).monospacedDigit())
                        .foregroundStyle(theme.text)
                }
                .padding(12)
                .background(theme.background, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            }
        }
        .onAppear { syncBatchTargetDraft() }
        .onChange(of: batchTargetMode) { _, _ in
            batchTargetMessage = nil
            syncBatchTargetDraft()
        }
    }

    private func syncBatchTargetDraft() {
        let scaled = DoughMath.scale(recipe)
        let value = batchTargetMode == .doughMass ? scaled.totalDoughGrams : scaled.totalFlourGrams
        batchTargetDraft = PolishNumberParser.format(value, digits: 0, unit: "")
    }

    private func applyBatchTarget() {
        guard batchTargetMode != .balls,
              let target = PolishNumberParser.parse(batchTargetDraft),
              target > 0 else {
            batchTargetMessage = "Wpisz dodatnią ilość w gramach."
            return
        }

        let newBallWeight: Double
        switch batchTargetMode {
        case .balls:
            return
        case .doughMass:
            newBallWeight = DoughMath.ballWeightGrams(forDoughMass: target, recipe: recipe)
        case .flourMass:
            newBallWeight = DoughMath.ballWeightGrams(forFlourMass: target, recipe: recipe)
        }

        guard newBallWeight.isFinite, newBallWeight >= 80, newBallWeight <= 1200 else {
            batchTargetMessage = "Ta ilość dałaby kulkę poza zakresem 80–1200 g. Zmień liczbę kulek albo ilość."
            return
        }

        recipe.ballWeightGrams = newBallWeight
        locks.lock(.ballWeight)
        refreshAuto()
        // Auto-adaptation may slightly change baker's percentages. Re-apply a flour target
        // against the final adapted formula so the requested flour mass remains exact.
        if batchTargetMode == .flourMass {
            recipe.ballWeightGrams = DoughMath.ballWeightGrams(forFlourMass: target, recipe: recipe)
        }
        batchTargetMessage = batchTargetMode == .doughMass
            ? "Ustawiono docelową masę ciasta."
            : "Ustawiono docelową ilość mąki."
        Haptics.confirm()
    }

    private var adaptationCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 14) {
                CardHeader(
                    title: "Auto / Ręcznie",
                    subtitle: "Zmiana ręczna zostawia tę wartość i przelicza pozostałe pola Auto.",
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
                    title: "Czas fermentacji",
                    subtitle: "Ustaw czas od mieszania do wypieku. Fermento przeliczy dawkę zaczynu.",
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
                Rectangle()
                    .fill(theme.cardStroke.opacity(0.7))
                    .frame(height: 1)
                    .padding(.vertical, 3)
                CardHeader(
                    title: "Zaczyn",
                    subtitle: "Wybierz to, czego używasz. Gramatury poniżej przeliczą się od razu.",
                    systemImage: "drop.fill"
                )
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 94), spacing: 8)], spacing: 8) {
                    ForEach(LeaveningKind.allCases) { kind in
                        leaveningOption(kind)
                    }
                }
                Text(leaveningDescription)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if recipe.usesLievitoMadre {
                    lievitoMadreControls
                } else if !recipe.leaveningKind.isPreferment && recipe.leaveningKind != .molinoGrassi {
                    prefermentMethodOptions
                }
            }
        }
    }

    private func leaveningOption(_ kind: LeaveningKind) -> some View {
        let isSelected = recipe.leaveningKind == kind
        return Button {
            guard recipe.leaveningKind != kind else { return }
            recipe.leaveningKind = kind
            locks.unlock(.leavening)
            if kind.isPreferment || kind == .molinoGrassi {
                recipe.prefermentStyle = .direct
            }
            refreshAuto()
            Haptics.tap()
        } label: {
            VStack(spacing: 5) {
                IngredientArtwork(kind: artworkKind(for: kind), size: 48)
                Text(leaveningTitle(kind))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.text)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.82)
            }
            .frame(maxWidth: .infinity, minHeight: 88)
            .padding(.horizontal, 5)
            .padding(.vertical, 7)
            .background(isSelected ? theme.accent.opacity(0.13) : theme.background, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? theme.accent : theme.cardStroke, lineWidth: isSelected ? 1.5 : 1)
            }
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(theme.accent)
                        .padding(5)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(leaveningAccessibilityName(kind))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func artworkKind(for kind: LeaveningKind) -> IngredientArtworkKind {
        switch kind {
        case .freshYeast: return .freshYeast
        case .instantYeast: return .instantYeast
        case .levain100: return .liquidStarter
        case .lievitoMadre: return recipe.lievitoMadreStyle == .pastaMadre ? .pastaMadre : .liquidStarter
        case .molinoGrassi: return .dryStarter
        }
    }

    private func leaveningTitle(_ kind: LeaveningKind) -> String {
        switch kind {
        case .freshYeast: return "Drożdże świeże"
        case .instantYeast: return "Drożdże instant"
        case .levain100: return "Zakwas 100%"
        case .lievitoMadre: return "Lievito Madre"
        case .molinoGrassi: return "Suchy zakwas"
        }
    }

    private func leaveningAccessibilityName(_ kind: LeaveningKind) -> String {
        "\(kind.polishName)\(recipe.leaveningKind == kind ? ", wybrany" : "")"
    }

    private var leaveningDescription: String {
        switch recipe.leaveningKind {
        case .freshYeast:
            return "Świeże drożdże z kostki. Dawka dopasowuje się do czasu fermentacji i temperatur kuchni."
        case .instantYeast:
            return "Suche drożdże instant. Waż ich mniej niż świeżych; Fermento przelicza dawkę automatycznie."
        case .levain100:
            return "Płynny zakwas o hydracji 100%. Jego mąka i woda są już wliczone w końcową recepturę."
        case .lievitoMadre:
            return "Żywy zakwas Lievito Madre. Wybierz niżej stałą Pasta Madre albo płynny LiCoLi."
        case .molinoGrassi:
            return "Aktywny suchy zakwas Molino Grassi z drożdżami. Dawka bazowa to 4% masy mąki; bez rinfresco."
        }
    }

    private var prefermentMethodOptions: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Metoda ciasta")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.secondary)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(PrefermentStyle.allCases) { style in
                    prefermentMethodOption(style)
                }
            }
        }
        .padding(.top, 4)
    }

    private func prefermentMethodOption(_ style: PrefermentStyle) -> some View {
        let isSelected = recipe.prefermentStyle == style
        return Button {
            guard recipe.prefermentStyle != style else { return }
            recipe.prefermentStyle = style
            locks.lock(.method)
            recipe.prefermentFlourPercent = style.defaultFlourPercent
            recipe.prefermentHours = style.defaultMaturationHours
            refreshAuto()
            Haptics.tap()
        } label: {
            VStack(spacing: 4) {
                if style == .direct {
                    FermentoIcon(kind: .doughBall, size: 38, tint: isSelected ? theme.accent : theme.secondary)
                } else {
                    IngredientArtwork(kind: style == .poolish ? .liquidStarter : .biga, size: 38)
                }
                Text(style == .direct ? "Bezpośrednie" : style.polishName)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.text)
                    .lineLimit(1)
                    .minimumScaleFactor(0.78)
                Text(methodDetail(style))
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(theme.secondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 72)
            .padding(.vertical, 5)
            .background(isSelected ? theme.accent.opacity(0.13) : theme.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isSelected ? theme.accent : theme.cardStroke, lineWidth: isSelected ? 1.5 : 1)
            }
            .overlay(alignment: .topTrailing) {
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(theme.accent)
                        .padding(5)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func methodDetail(_ style: PrefermentStyle) -> String {
        switch style {
        case .direct: return "bez osobnego zaczynu"
        case .poolish: return "płynny · 100% wody"
        case .biga: return "zwarta · ok. 50% wody"
        }
    }

    private var lievitoMadreControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                IngredientArtwork(kind: recipe.lievitoMadreStyle == .pastaMadre ? .pastaMadre : .liquidStarter, size: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(recipe.lievitoMadreStyle.polishName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.text)
                    Text(recipe.lievitoMadreStyle == .pastaMadre ? "Zakwas stały · ok. 50% hydracji" : "Zakwas płynny · 100% hydracji")
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
            }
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
                refreshAuto()
            }
        }
    }

    private var adaptedW: some View {
        VStack(alignment: .leading, spacing: 6) {
            fieldHeader("Siła mąki W", field: .flourW)
            Text(locks.isManual(.flourW)
                 ? "Ręczne W wpływa na dobór hydracji, ale nie zmienia składu mieszanki."
                 : "Auto liczy W z udziałów mąk w mieszance.")
                .font(.caption)
                .foregroundStyle(theme.secondary)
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
                    title: "Parametry prefermentu",
                    subtitle: "Dostosuj ilość mąki i czas dojrzewania zaczynu przygotowanego osobno.",
                    systemImage: "chart.bar.xaxis",
                    termID: recipe.prefermentStyle == .biga ? "biga" : (recipe.prefermentStyle == .poolish ? "poolish" : "autoliza")
                )
                EditableSliderRow(title: "Mąka w prefermencie", value: $recipe.prefermentFlourPercent, range: 10...70, step: 1, unit: "%", digits: 0)
                EditableSliderRow(title: "Dojrzewanie zaczynu", value: $recipe.prefermentHours, range: 4...36, step: 0.5, unit: "h", digits: 1) {
                    if !scheduleWasCustomized { resetSchedule() }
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
                    MetricChip(label: locks.isManual(.flourW) ? "W użyte" : "W mieszanki", value: "\(Int(recommendation.effectiveW.rounded()))")
                    MetricChip(label: "Białko", value: proteinLabel)
                    MetricChip(label: "Mąki", value: "\(recipe.flourBlend.count)/4")
                }
                flourBlendVisual
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(quickFlourIDs, id: \.self) { id in
                            if let flour = FlourAtlas.flour(id: id, extras: customFlours.flours) {
                                let isAdded = recipe.flourBlend.contains(where: { $0.flourID == flour.id })
                                Button {
                                    addFlour(flour)
                                } label: {
                                    VStack(spacing: 4) {
                                        IngredientArtwork(kind: .flour, size: 40)
                                            .overlay(alignment: .topTrailing) {
                                                Image(systemName: isAdded ? "checkmark.circle.fill" : "plus.circle.fill")
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(isAdded ? theme.olive : theme.ember)
                                                    .background(theme.background, in: Circle())
                                                    .offset(x: 4, y: -3)
                                            }
                                        Text(flour.name)
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(theme.text)
                                            .lineLimit(1)
                                        Text(isAdded ? "Dodana" : "W \(Int(flour.strengthW.rounded()))")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(isAdded ? theme.olive : theme.secondary)
                                    }
                                    .frame(width: 104, height: 88)
                                    .background(theme.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .stroke(theme.cardStroke, lineWidth: 1)
                                    }
                                }
                                .buttonStyle(.plain)
                                .disabled(isAdded || recipe.flourBlend.count >= 4)
                                .opacity(isAdded ? 0.82 : 1)
                                .accessibilityLabel("\(flour.name), W \(Int(flour.strengthW.rounded()))\(isAdded ? ", dodana do mieszanki" : ", dodaj do mieszanki")")
                            }
                        }
                    }
                }
                .dismissesKeyboardInteractively()
                ForEach(recipe.flourBlend) { item in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            IngredientArtwork(kind: .flour, size: 36)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).foregroundStyle(theme.text)
                                Text("\(TimeFormat.percent(item.percent)) udziału · W \(Int(FlourAtlas.flour(id: item.flourID, extras: customFlours.flours)?.strengthW ?? recipe.flourW))")
                                    .font(.caption)
                                    .foregroundStyle(theme.secondary)
                            }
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
                VStack(alignment: .leading, spacing: 8) {
                    Text("Saccorosso / Pizzeria")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.secondary)
                    HStack(spacing: 8) {
                        quickBlendButton("70 / 30", strongPercent: 70)
                        quickBlendButton("50 / 50", strongPercent: 50)
                        quickBlendButton("30 / 70", strongPercent: 30)
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Własne zapisane mieszanki")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.secondary)
                    HStack(spacing: 8) {
                        TextField("Nazwa mieszanki", text: $savedBlendName)
                            .textFieldStyle(.roundedBorder)
                            .font(.subheadline)
                        Button {
                            saveCurrentFlourBlend()
                        } label: {
                            Image(systemName: "bookmark.fill")
                                .font(.headline)
                                .frame(width: 42, height: 40)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(theme.accent)
                        .disabled(recipe.flourBlend.isEmpty || savedBlendName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .accessibilityLabel("Zapisz mieszankę mąk")
                    }
                    if !savedFlourBlends.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(savedFlourBlends) { blend in
                                    Button {
                                        applySavedFlourBlend(blend)
                                    } label: {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(blend.name)
                                                .font(.caption.weight(.bold))
                                                .foregroundStyle(theme.text)
                                                .lineLimit(1)
                                            Text(blend.items.map { "\($0.name) \(Int($0.percent.rounded()))%" }.joined(separator: " · "))
                                                .font(.system(size: 10, weight: .medium))
                                                .foregroundStyle(theme.secondary)
                                                .lineLimit(2)
                                                .multilineTextAlignment(.leading)
                                        }
                                        .frame(width: 160, alignment: .leading)
                                        .padding(10)
                                        .background(theme.background, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 13, style: .continuous)
                                                .stroke(theme.cardStroke, lineWidth: 1)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    .contextMenu {
                                        Button("Usuń mieszankę", systemImage: "trash", role: .destructive) {
                                            deleteSavedFlourBlend(blend)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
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

    private var recipeProcessCard: some View {
        let scaled = DoughMath.scale(recipe)
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(
                    title: "Receptura jako proces",
                    subtitle: "Od przygotowania zaczynu po finalne ciasto. Gramatury poniżej są przeliczane na bieżąco.",
                    systemImage: "point.3.connected.trianglepath.dotted"
                )
                ForEach(scaled.stages.indices, id: \.self) { index in
                    let stage = scaled.stages[index]
                    HStack(alignment: .top, spacing: 11) {
                        VStack(spacing: 4) {
                            Text("\(index + 1)")
                                .font(.caption.weight(.bold).monospacedDigit())
                                .foregroundStyle(theme.accent)
                                .frame(width: 27, height: 27)
                                .background(theme.accent.opacity(0.13), in: Circle())
                            if index < scaled.stages.count - 1 {
                                Capsule()
                                    .fill(theme.cardStroke)
                                    .frame(width: 2, height: 23)
                            }
                        }
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(stage.title)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(theme.text)
                                Spacer(minLength: 8)
                                Text(TimeFormat.grams(stage.ingredients.reduce(0) { $0 + $1.grams }))
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(theme.secondary)
                            }
                            Text(stage.ingredients.map(\.name).joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(theme.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.bottom, 8)
                    }
                }
                HStack(spacing: 7) {
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(theme.olive)
                    Text("Pełne gramatury i procenty znajdziesz w tabeli poniżej.")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(theme.secondary)
                }
                .padding(.top, 2)
            }
        }
    }

    private var proteinLabel: String {
        if let protein = recommendation.proteinPercent {
            return TimeFormat.percent(protein)
        }
        return "—"
    }

    private var flourBlendVisual: some View {
        let blend = FlourBlend.normalized(recipe.flourBlend)
        let colors = [theme.accent, theme.ember, theme.olive, theme.secondary]
        return GeometryReader { proxy in
            HStack(spacing: 3) {
                ForEach(blend.indices, id: \.self) { index in
                    let item = blend[index]
                    Capsule()
                        .fill(colors[index % colors.count])
                        .frame(width: max(3, (proxy.size.width - CGFloat(max(blend.count - 1, 0) * 3)) * CGFloat(item.percent / 100)))
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .leading)
        }
        .frame(height: 8)
        .accessibilityLabel("Proporcje mieszanki mąk: " + blend.map { "\($0.name) \(TimeFormat.percent($0.percent))" }.joined(separator: ", "))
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
                    title: "Gotowa receptura",
                    subtitle: "Najpierw podsumowanie partii, niżej składniki rozpisane według kolejności pracy.",
                    systemImage: "scalemass.fill"
                )
                HStack(spacing: 8) {
                    recipeSummaryMetric("KULKI", "\(recipe.ballCount)")
                    recipeSummaryMetric("GRAMATURA", BakerPrecision.grams(recipe.ballWeightGrams, fine: false))
                    recipeSummaryMetric("RAZEM", BakerPrecision.grams(scaled.totalDoughGrams, fine: false))
                }
                .animation(.snappy(duration: 0.22), value: recipe.ballCount)
                .animation(.snappy(duration: 0.22), value: recipe.ballWeightGrams)
                .padding(.bottom, 4)
                Text("Mąka łącznie \(BakerPrecision.grams(scaled.totalFlourGrams, fine: false)) · W\(Int(recipe.flourW.rounded())) · hydracja \(TimeFormat.percent(recipe.hydrationPercent)) · fermentacja \(Int(recipe.targetFermentationHours.rounded())) h")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(theme.secondary)
                ForEach(scaled.stages) { stage in
                    VStack(alignment: .leading, spacing: 9) {
                        HStack(spacing: 8) {
                            if stage.id == "stage1" {
                                IngredientArtwork(kind: recipe.prefermentStyle == .poolish ? .liquidStarter : .biga, size: 30)
                            } else {
                                FermentoIcon(kind: .doughBall, size: 25, tint: theme.ember)
                            }
                            Text(stage.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(theme.text)
                        }
                        HStack(spacing: 8) {
                            Text("SKŁADNIK")
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("% MĄKI")
                                .frame(width: 48, alignment: .trailing)
                            Text("GRAMY")
                                .frame(width: 78, alignment: .trailing)
                        }
                        .font(.system(size: 9, weight: .bold))
                        .tracking(0.35)
                        .foregroundStyle(theme.secondary)
                        ForEach(ingredientGroups(for: stage)) { group in
                            VStack(alignment: .leading, spacing: 7) {
                                HStack(spacing: 7) {
                                    IngredientArtwork(kind: group.artwork, size: 23)
                                    Text(group.title)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(theme.ember)
                                    Spacer(minLength: 0)
                                }
                                ForEach(group.ingredients) { item in
                                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                                        Text(item.name)
                                            .foregroundStyle(theme.text)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer(minLength: 4)
                                        Text(TimeFormat.percent(item.bakerPercent))
                                            .font(.caption)
                                            .foregroundStyle(theme.secondary)
                                            .monospacedDigit()
                                            .frame(width: 48, alignment: .trailing)
                                        Text(preciseGrams(item))
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(theme.text)
                                            .monospacedDigit()
                                            .frame(width: 78, alignment: .trailing)
                                    }
                                    .font(.subheadline)
                                }
                            }
                            .padding(10)
                            .background(theme.card.opacity(0.72), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        }
                    }
                    .padding(12)
                    .background(theme.background.opacity(0.8), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                Text(recipe.usesBuiltPreferment
                    ? "Ilości podane w gramach. Najpierw przygotuj zaczyn, potem dodaj gotowy preferment do dzieży jako jedną pozycję."
                    : "Ilości podane w gramach, a procenty obok pokazują udział każdego składnika względem mąki.")
                    .font(.caption2)
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func recipeSummaryMetric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.system(size: 9, weight: .bold))
                .tracking(0.8)
                .foregroundStyle(theme.secondary)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(theme.text)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(theme.background, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private func ingredientGroups(for stage: IngredientStage) -> [RecipeIngredientGroup] {
        let flourIDs = Set(recipe.flourBlend.map { $0.id.uuidString })
        func isFlour(_ id: String) -> Bool {
            flourIDs.contains(id)
                || id.hasPrefix("pref-") && id != "pref-water" && id != "pref-yeast"
                || id.hasPrefix("final-") && id != "final-water" && id != "final-pref" && id != "final-salt" && id != "final-oil" && id != "final-sugar"
        }
        func isWater(_ id: String) -> Bool {
            id == "water" || id == "pref-water" || id == "final-water"
        }
        func isFermentation(_ id: String) -> Bool {
            ["yeast", "preferment", "pref-yeast", "final-pref"].contains(id)
        }

        let flour = stage.ingredients.filter { isFlour($0.id) }
        let water = stage.ingredients.filter { isWater($0.id) }
        let fermentation = stage.ingredients.filter { isFermentation($0.id) }
        let finish = stage.ingredients.filter { !isFlour($0.id) && !isWater($0.id) && !isFermentation($0.id) }

        var groups: [RecipeIngredientGroup] = []
        if !flour.isEmpty { groups.append(.init(id: "flour", title: "Mąka", artwork: .flour, ingredients: flour)) }
        if !water.isEmpty { groups.append(.init(id: "water", title: "Woda", artwork: .water, ingredients: water)) }
        if !fermentation.isEmpty {
            let artwork: IngredientArtworkKind = recipe.usesBuiltPreferment
                ? (recipe.prefermentStyle == .poolish ? .liquidStarter : .biga)
                : artworkKind(for: recipe.leaveningKind)
            groups.append(.init(id: "fermentation", title: "Zaczyn i fermentacja", artwork: artwork, ingredients: fermentation))
        }
        if !finish.isEmpty {
            let artwork: IngredientArtworkKind = finish.contains(where: { $0.id.contains("oil") }) ? .oliveOil : .salt
            groups.append(.init(id: "finish", title: "Dodatki i doprawienie", artwork: artwork, ingredients: finish))
        }
        return groups
    }

    private var fermentationPreviewCard: some View {
        let start = scheduleSteps.first?.scheduledAt ?? scheduleStart
        let previewBatch = DoughBatch(
            name: recipe.name.isEmpty ? "Podgląd receptury" : recipe.name,
            recipe: recipe,
            startedAt: start,
            steps: scheduleSteps
        )
        let environment = FermentationWhatIf(fridgeC: ddtFridge, kitchenC: ddtRoom, bakeShiftHours: 0)
        let forecast = FermentationModel.forecast(batch: previewBatch, scenario: environment, now: previewBatch.readyDate)
        let analysis = FermentationModel.analyze(batch: previewBatch, forecast: forecast, scenario: environment)

        return ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                CardHeader(
                    title: "Prognoza fermentacji",
                    subtitle: "Szacunek przed startem partii, oparty na Twoim harmonogramie i temperaturach.",
                    systemImage: "chart.xyaxis.line"
                )
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(Int((analysis.progressAtBake * 100).rounded()))%")
                        .font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(theme.text)
                    Text(analysis.status.polishName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(analysis.status == .ideal ? theme.olive : theme.ember)
                    Spacer(minLength: 0)
                }
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(theme.background)
                        Capsule()
                            .fill(analysis.status == .ideal ? theme.olive : theme.ember)
                            .frame(width: proxy.size.width * min(max(analysis.progressAtBake, 0), 1))
                    }
                }
                .frame(height: 8)
                Text("Kuchnia \(DDTMath.format(ddtRoom))°C  ·  Lodówka \(DDTMath.format(ddtFridge))°C  ·  DDT \(DDTMath.format(ddtTarget))°C")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(theme.secondary)
                Text("Mąka W\(Int(recipe.flourW.rounded()))  ·  \(recipe.leaveningKind.polishName) \(TimeFormat.percent(recipe.leaveningPercent))  ·  \(Int(recipe.targetFermentationHours.rounded())) h")
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                Text(analysis.recommendation)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(theme.text)
                    .fixedSize(horizontal: false, vertical: true)
                if let warning = analysis.flourWarning {
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(theme.ember)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("Model liczy tempo z temperatury otoczenia w kolejnych fazach, rodzaju i dawki zaczynu, hydracji, soli oraz W mąki. DDT jest osobnym celem temperatury ciasta po mieszaniu. To prognoza, nie pomiar środka ciasta.")
                    .font(.system(size: 10))
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var mixerCapacityCard: some View {
        let scaled = DoughMath.scale(recipe)
        let loads = MixerSplitMath.split(recipe: recipe, capacityKg: store.mixerCapacityKg)
        let doughKg = scaled.totalDoughGrams / 1000
        let flourKg = scaled.totalFlourGrams / 1000
        let belowMinimum = doughKg < MixerSplitMath.minimumDoughKg
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 10) {
                    Image(systemName: "tornado")
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(theme.ember)
                        .frame(width: 42, height: 42)
                        .background(theme.ember.opacity(0.12), in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Maxima MSM 50")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(theme.text)
                        Text(belowMinimum
                             ? "Poniżej minimalnego wsadu 15 kg."
                             : loads.count == 1
                                ? "Cała receptura mieści się w jednym wsadzie."
                                : "Podziel recepturę na \(loads.count) wsady.")
                            .font(.caption)
                            .foregroundStyle(belowMinimum || loads.count > 1 ? theme.ember : theme.secondary)
                    }
                    Spacer(minLength: 0)
                }
                Text("Ciasto \(TimeFormat.grams(scaled.totalDoughGrams)) / \(Int(store.mixerCapacityKg)) kg · mąka \(TimeFormat.grams(scaled.totalFlourGrams)) / 20 kg")
                    .font(.caption.weight(.medium).monospacedDigit())
                    .foregroundStyle(theme.secondary)
                NavigationLink {
                    ScrollView {
                        MixerSplitCard(recipe: recipe)
                            .padding(20)
                    }
                    .background(ScreenBackground())
                    .navigationTitle("Wsady Maxima")
                    .navigationBarTitleDisplayMode(.inline)
                } label: {
                    Label("Rozpiska wsadów", systemImage: "arrow.right.circle")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.accent)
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
                if scheduleWasCustomized {
                    Label("Kroki są ręczne. Zmiana fermentacji ich nie przesunie.", systemImage: "hand.draw.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(theme.ember)
                }
                Picker("Punkt odniesienia", selection: $scheduleAnchorMode) {
                    Text("Start").tag(ScheduleAnchorMode.start)
                    Text("Godzina wypieku").tag(ScheduleAnchorMode.bake)
                }
                .pickerStyle(.segmented)
                .onChange(of: scheduleAnchorMode) { _, _ in
                    resetSchedule()
                }
                HStack {
                    Text(scheduleAnchorMode == .start ? "Kiedy zaczynasz?" : "Na którą ma być wypiek?")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.text)
                    Spacer()
                    if scheduleAnchorMode == .start {
                        DatePicker("Start", selection: $scheduleStart, displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden()
                            .onChange(of: scheduleStart) { _, _ in resetSchedule() }
                    } else {
                        DatePicker("Wypiek", selection: $scheduleBakeTarget, displayedComponents: [.date, .hourAndMinute])
                            .labelsHidden()
                            .onChange(of: scheduleBakeTarget) { _, _ in resetSchedule() }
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
                scheduleWasCustomized = true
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
                scheduleWasCustomized = true
                scheduleSteps[index].title = newTitle
            }
        )
    }

    private func resetSchedule() {
        if scheduleAnchorMode == .bake {
            scheduleSteps = GuidedSchedule.makeSteps(for: recipe, endingAt: scheduleBakeTarget)
            scheduleStart = scheduleSteps.first?.scheduledAt ?? scheduleBakeTarget
        } else {
            scheduleSteps = GuidedSchedule.makeSteps(for: recipe, start: scheduleStart)
            scheduleBakeTarget = scheduleSteps.last?.scheduledAt ?? scheduleStart.addingTimeInterval(recipe.targetFermentationHours * 3600)
        }
        scheduleWasCustomized = false
    }

    private var actionCard: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionLabel(text: "Co dalej")
                PrimaryButton(title: "Rozpocznij tę partię", systemImage: "play.fill") {
                    startGeneratedBatch()
                }
                NavigationLink {
                    ScrollView {
                        RecipeCardView(batch: recipeCardPreviewBatch, ddt: liveDDT)
                            .padding(10)
                    }
                    .background(Palette.ovenBlack)
                    .navigationTitle("Karta receptury")
                    .navigationBarTitleDisplayMode(.inline)
                } label: {
                    Label("Podgląd pełnej karty receptury", systemImage: "doc.richtext")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(theme.background, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(theme.accent)
                }
                .buttonStyle(.plain)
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

    private var savedFlourBlends: [SavedFlourBlendRecord] {
        guard let data = savedFlourBlendsJSON.data(using: .utf8) else { return [] }
        return (try? JSONDecoder().decode([SavedFlourBlendRecord].self, from: data)) ?? []
    }

    private func persistSavedFlourBlends(_ blends: [SavedFlourBlendRecord]) {
        guard let data = try? JSONEncoder().encode(blends),
              let json = String(data: data, encoding: .utf8) else { return }
        savedFlourBlendsJSON = json
    }

    private func saveCurrentFlourBlend() {
        let name = savedBlendName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !recipe.flourBlend.isEmpty else { return }
        var blends = savedFlourBlends.filter { $0.name.caseInsensitiveCompare(name) != .orderedSame }
        blends.append(SavedFlourBlendRecord(id: UUID(), name: name, items: FlourBlend.normalized(recipe.flourBlend)))
        persistSavedFlourBlends(blends)
        savedBlendName = ""
        Haptics.confirm()
    }

    private func applySavedFlourBlend(_ blend: SavedFlourBlendRecord) {
        recipe.flourBlend = FlourBlend.normalized(blend.items)
        refreshAuto()
        Haptics.confirm()
    }

    private func deleteSavedFlourBlend(_ blend: SavedFlourBlendRecord) {
        persistSavedFlourBlends(savedFlourBlends.filter { $0.id != blend.id })
    }

    private func quickBlendButton(_ title: String, strongPercent: Double) -> some View {
        Button(title) {
            setQuickFlourBlend(strongPercent: strongPercent)
        }
        .font(.caption.weight(.semibold))
        .frame(maxWidth: .infinity)
        .buttonStyle(.bordered)
        .tint(theme.accent)
    }

    private func setQuickFlourBlend(strongPercent: Double) {
        guard
            let strong = FlourAtlas.flour(id: "caputo-saccorosso", extras: customFlours.flours),
            let classic = FlourAtlas.flour(id: "caputo-pizzeria", extras: customFlours.flours)
        else { return }

        recipe.flourBlend = [
            FlourBlendItem(flourID: strong.id, name: strong.name, percent: strongPercent),
            FlourBlendItem(flourID: classic.id, name: classic.name, percent: 100 - strongPercent)
        ]
        refreshAuto()
        Haptics.tap()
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
                refreshAuto()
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

    private func preciseGrams(_ item: ScaledIngredient) -> String {
        let fine = item.id.contains("salt") || item.id.contains("yeast") || item.name.lowercased().contains("sól") || item.name.lowercased().contains("drożdż")
        return BakerPrecision.grams(item.grams, fine: fine)
    }

    private func refreshAuto() {
        applyingAuto = true
        recipe.style = recipe.crustGoal.pizzaStyle
        let rec = recommendation
        recipe = DoughAdaptation.apply(recommendation: rec, to: recipe, locks: locks)
        if !scheduleWasCustomized {
            resetSchedule()
        }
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
