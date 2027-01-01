import SwiftUI

struct KitchenToolsHub: View {
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionLabel(text: "Narzędzia zmiany")
            toolLink("Dokrętka awaryjna", subtitle: "Ciasto na dziś w 4–8 godzin, bez lodówki.", icon: "bolt.fill") {
                EmergencyDoughView()
            }
            toolLink("Waga kuli i kuweta 60×40", subtitle: "Średnica, rant i dokładne ułożenie w kuwecie.", icon: "circle.grid.3x3.fill") {
                TraySizingView()
            }
            toolLink("Ściągawka pomocnika", subtitle: "Wielkie liczby, test szyby i stop miksera.", icon: "text.book.closed.fill") {
                KitchenTrainingView()
            }
            toolLink("Resztki ciasta", subtitle: "Focaccia, panuozzo albo grissini z pozostałych kul.", icon: "leaf.fill") {
                LeftoverConverterView()
            }
        }
    }

    private func toolLink<Destination: View>(_ title: String, subtitle: String, icon: String, @ViewBuilder destination: () -> Destination) -> some View {
        NavigationLink {
            destination()
        } label: {
            ArtisanCard {
                HStack(spacing: 14) {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundStyle(theme.accent)
                        .frame(width: 32)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.headline)
                            .foregroundStyle(theme.text)
                        Text(subtitle)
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

struct EmergencyDoughView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var hours: Double = 6
    @State private var ballCount: Int = 12
    @State private var includeMaltAndOil = true
    @State private var started = false

    private var plan: EmergencyDoughPlan {
        EmergencyDoughMath.plan(
            hours: hours,
            ballCount: ballCount,
            ballWeightGrams: 270,
            leavening: .freshYeast,
            includeMaltAndOil: includeMaltAndOil,
            roomC: store.activePreset?.ambientC ?? 24,
            flourC: store.activePreset?.flourC ?? 22
        )
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Dokrętka awaryjna")
                                .font(.title2.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                            Text("Gdy na zmianie brakuje kul. Wyższa dawka drożdży, cieplejsza woda i fermentacja w kuchni.")
                                .foregroundStyle(theme.secondary)
                            LabeledPickerRow(title: "Czas fermentacji", termID: "puntata", selection: $hours) {
                                ForEach(EmergencyDoughMath.hourChoices, id: \.self) { value in
                                    Text("\(Int(value)) h").tag(value)
                                }
                            }
                            BallCountEditor(count: $ballCount)
                            Toggle("Słód i oliwa", isOn: $includeMaltAndOil)
                        }
                    }

                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 10) {
                            metric("Drożdże", TimeFormat.grams(plan.yeastGrams))
                            metric("Dawka", TimeFormat.percent(plan.recipe.leaveningPercent))
                            metric("Ciasto po dzieży", "\(Int(plan.targetDoughC))°C")
                            metric("Woda", DDTMath.format(plan.waterC))
                            if plan.iceGrams > 0.5 {
                                metric("Lód", TimeFormat.grams(plan.iceGrams))
                            }
                            metric("Hydracja", TimeFormat.percent(plan.recipe.hydrationPercent))
                            Text(plan.note)
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                        }
                    }

                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 8) {
                            SectionLabel(text: "Gramatura")
                            ForEach(DoughMath.scale(plan.recipe).ingredients) { item in
                                HStack {
                                    Text(item.name).foregroundStyle(theme.text)
                                    Spacer()
                                    Text(TimeFormat.grams(item.grams))
                                        .monospacedDigit()
                                        .foregroundStyle(theme.secondary)
                                }
                            }
                        }
                    }

                    PrimaryButton(title: started ? "Partia uruchomiona" : "Start dokrętki", systemImage: "bolt.fill") {
                        store.startBatch(from: plan.recipe, name: plan.recipe.name, applyLastAdjustment: false)
                        started = true
                    }
                }
                .padding(20)
                .padding(.bottom, 80)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Dokrętka")
        .kitchenKeyboard()
        .navigationBarTitleDisplayMode(.inline)
    }

    private func metric(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(theme.secondary)
            Spacer()
            Text(value)
                .font(.title3.weight(.semibold).monospacedDigit())
                .foregroundStyle(theme.text)
        }
    }
}

struct TraySizingView: View {
    @Environment(\.pizzTheme) private var theme
    @State private var diameter: Double = 32
    @State private var crust: CrustStyle = .classic
    @State private var ballCount: Int = 24

    private var plan: TraySizingPlan {
        TraySizingMath.plan(diameterCm: diameter, crust: crust, ballCount: ballCount)
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Dobór kuli")
                                .font(.title2.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                            Picker("Średnica", selection: $diameter) {
                                ForEach(TraySizingMath.diameterChoices, id: \.self) { value in
                                    Text("\(Int(value)) cm").tag(value)
                                }
                            }
                            .pickerStyle(.segmented)
                            Picker("Rant", selection: $crust) {
                                ForEach(CrustStyle.allCases) { style in
                                    Text(style.polishName).tag(style)
                                }
                            }
                            .pickerStyle(.segmented)
                            BallCountEditor(count: $ballCount, title: "Kule w partii")
                        }
                    }

                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text(TimeFormat.grams(plan.ballWeightGrams))
                                .font(.system(size: 56, weight: .semibold, design: .rounded))
                                .foregroundStyle(theme.text)
                            Text("Idealna waga jednej kuli na \(Int(plan.diameterCm)) cm, rant \(plan.crust.polishName.lowercased()).")
                                .foregroundStyle(theme.secondary)
                            HStack {
                                metric("W kuwecie", "\(plan.ballsPerTray)")
                                metric("Układ", "\(plan.columns)×\(plan.rows)")
                                metric("Kuwety", "\(plan.traysNeeded)")
                            }
                            Text("Kuweta 60×40 cm. Kula po wyrośnięciu około \(PolishFormat.decimal(plan.proofedDiameterCm, digits: 1)) cm.")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                        }
                    }
                }
                .padding(20)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Kule i kuwety")
        .kitchenKeyboard()
        .navigationBarTitleDisplayMode(.inline)
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(theme.secondary)
            Text(value)
                .font(.title2.weight(.semibold).monospacedDigit())
                .foregroundStyle(theme.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct KitchenTrainingView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme

    private var recipe: DoughRecipe? {
        store.urgentBatch?.recipe ?? store.goldenRecipes.first ?? store.recipes.first
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Ściągawka zmiany")
                        .font(.largeTitle.weight(.semibold))
                        .fontDesign(.serif)
                        .foregroundStyle(theme.text)
                    Text("Dla pomocnika i nowego pizzaiolo. Wielkie liczby, bez żargonu.")
                        .foregroundStyle(theme.secondary)
                    ForEach(KitchenTrainingMath.checkpoints(recipe: recipe)) { item in
                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(item.title.uppercased())
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(theme.accent)
                                Text(item.value)
                                    .font(.system(size: 44, weight: .bold, design: .rounded))
                                    .foregroundStyle(theme.text)
                                    .minimumScaleFactor(0.6)
                                    .lineLimit(1)
                                Text(item.detail)
                                    .font(.title3)
                                    .foregroundStyle(theme.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 80)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Ściągawka")
        .kitchenKeyboard()
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct LeftoverConverterView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var balls: Int = 8
    @State private var ageHours: Double = 96
    @State private var ballWeight: Double = 270

    private var conversions: [LeftoverConversion] {
        LeftoverConverterMath.convert(balls: balls, ballWeightGrams: ballWeight, ageHours: ageHours)
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Resztki ciasta")
                                .font(.title2.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                            BallCountEditor(count: $balls, title: "Pozostałe kule")
                            EditableSliderRow(title: "Wiek ciasta", value: $ageHours, range: 8...168, step: 4, unit: "h", digits: 0)
                            EditableSliderRow(title: "Waga kuli", value: $ballWeight, range: 120...400, step: 10, unit: "g", digits: 0)
                            if store.remainingBallsAcrossTrays > 0 {
                                Button("Weź stan z kuwet (\(store.remainingBallsAcrossTrays))") {
                                    balls = store.remainingBallsAcrossTrays
                                }
                                .foregroundStyle(theme.accent)
                            }
                        }
                    }

                    ForEach(conversions) { item in
                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(item.product.polishName)
                                        .font(.title3.weight(.semibold))
                                        .fontDesign(.serif)
                                        .foregroundStyle(theme.text)
                                    Spacer()
                                    Text("#\(item.rank)")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(theme.accent)
                                }
                                Text("\(item.pieces) szt. · \(TimeFormat.grams(item.doughGrams)) ciasta")
                                    .foregroundStyle(theme.text)
                                Text("Wyrastanie \(item.proofMinutes) min · piec \(Int(item.topC))/\(Int(item.bottomC))°C · \(item.bakeMinutes) min")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                                Text(item.note)
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                            }
                        }
                    }
                }
                .padding(20)
                .padding(.bottom, 80)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Resztki")
        .kitchenKeyboard()
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if store.remainingBallsAcrossTrays > 0 {
                balls = store.remainingBallsAcrossTrays
            }
            if let batch = store.urgentBatch {
                ballWeight = batch.recipe.ballWeightGrams
                ageHours = min(max(batch.recipe.targetFermentationHours, 8), 168)
            }
        }
    }
}

struct MixerSplitCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    let recipe: DoughRecipe

    var body: some View {
        let scaled = DoughMath.scale(recipe)
        let loads = MixerSplitMath.split(recipe: recipe, capacityKg: store.mixerCapacityKg)
        let meetsMinimum = scaled.totalDoughGrams >= MixerSplitMath.minimumDoughKg * 1000
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Wsad w Maxima MSM 50")
                Text(!meetsMinimum
                     ? "Ta receptura jest poniżej minimalnego wsadu 15 kg ciasta."
                     : loads.count == 1
                        ? "Cała receptura mieści się w jednym wsadzie. Limit: 32 kg ciasta i 20 kg mąki."
                        : "Receptura wymaga \(loads.count) wsadów. Podział uwzględnia limit 32 kg ciasta oraz 20 kg mąki.")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                ForEach(loads) { load in
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Wsad \(load.id) · \(TimeFormat.grams(load.doughGrams)) ciasta")
                            .font(.headline)
                            .foregroundStyle(theme.text)
                        Text("Mąka: \(TimeFormat.grams(load.flourGrams))")
                            .font(.caption)
                            .foregroundStyle(theme.secondary)
                        ForEach(load.ingredients.prefix(4)) { item in
                            HStack {
                                Text(item.name).foregroundStyle(theme.secondary)
                                Spacer()
                                Text(TimeFormat.grams(item.grams))
                                    .monospacedDigit()
                                    .foregroundStyle(theme.text)
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }
        }
    }
}

struct OvenHintCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    let recipe: DoughRecipe

    var body: some View {
        if let oven = store.activeOven {
            ArtisanCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 8) {
                        FermentoIcon(kind: .oven, size: 22, tint: theme.accent)
                        SectionLabel(text: "Piec")
                    }
                    Text("\(oven.name) · \(Int(oven.topC))°C góra / \(Int(oven.bottomC))°C dół · \(oven.bakeSeconds) s")
                        .font(.headline)
                        .foregroundStyle(theme.text)
                    ForEach(OvenHints.hints(profile: oven, recipe: recipe), id: \.self) { hint in
                        Text(hint)
                            .font(.subheadline)
                            .foregroundStyle(theme.secondary)
                    }
                }
            }
        }
    }
}
