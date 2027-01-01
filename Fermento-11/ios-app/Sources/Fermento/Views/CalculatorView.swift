import SwiftUI
import Charts

struct CalculatorView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var recipe: DoughRecipe
    @State private var editing: CalcField?
    @State private var showAdvanced = false
    @State private var message: String?
    @State private var pane = 0
    @State private var step = 0
    @State private var showFlours = false
    @EnvironmentObject private var customFlours: CustomFlourStore
    private let titles = ["Ile", "Mąka", "Woda", "Czas", "Wynik"]
    private let icons = ["circle.grid.3x3.fill", "leaf.fill", "drop.fill", "clock.fill", "checkmark.seal.fill"]
    @State private var bake = Date().addingTimeInterval(49 * 3600)
    @State private var fridge = 4.0
    @State private var auto = true

    init(recipe: DoughRecipe) { _recipe = State(initialValue: recipe) }

    var body: some View {
        let bowl = DoughMath.massBalance(recipe)
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    switch step {
                    case 0:
                        question("Ile pizzy robisz?")
                        group {
                            row(CalcField("Liczba kulek", "", 1...2000, 1,
                                          Binding(get: { Double(recipe.ballCount) }, set: { recipe.ballCount = Int($0.rounded()) })))
                            row(CalcField("Waga kulki", " g", 50...3000, 5, $recipe.ballWeightGrams))
                        }
                    case 1:
                        question("Z jakiej mąki?")
                        group {
                            ForEach(recipe.flourBlend) { item in
                                row(CalcField(item.name, "%", 0...100, 5, Binding(
                                    get: { recipe.flourBlend.first { $0.id == item.id }?.percent ?? 0 },
                                    set: { recipe.flourBlend = FlourBlend.setting(recipe.flourBlend, id: item.id, percent: $0) })))
                                if recipe.flourBlend.count > 1 {
                                    Button("Usuń \(item.name)", systemImage: "trash", role: .destructive) {
                                        recipe.flourBlend = FlourBlend.normalized(recipe.flourBlend.filter { $0.id != item.id })
                                    }.font(.footnote)
                                }
                            }
                        }
                        if recipe.flourBlend.count < 4 {
                            PrimaryButton(title: "Dodaj mąkę", systemImage: "plus") { showFlours = true }
                        }
                    case 2:
                        question("Woda i dodatki")
                        group {
                            row(CalcField("Hydratacja", "%", 40...110, 0.5, $recipe.hydrationPercent))
                            row(CalcField("Sól", "%", 0...5, 0.1, $recipe.saltPercent))
                            row(CalcField("Oliwa", "%", 0...15, 0.5, $recipe.oilPercent))
                            row(CalcField("Cukier", "%", 0...10, 0.5, $recipe.sugarPercent))
                        }
                    case 3:
                        fermentationStep
                    default:
                        charts(bowl)
                        Picker("Widok", selection: $pane) {
                            Text("Do odważenia").tag(0)
                            Text("Krok po kroku").tag(1)
                        }
                        .pickerStyle(.segmented)
                        if pane == 0 {
                            group {
                                ForEach(parts(bowl)) { part in weigh(part.name, part.grams, part.color) }
                                Divider()
                                weigh("Razem", bowl.weighedTotalGrams, theme.ember)
                            }
                        } else {
                            method
                        }
                        TextField("Nazwa ciasta", text: $recipe.name)
                            .font(.title3.bold()).padding(14).fermentoGlass()
                        PrimaryButton(title: "Rozpocznij partię", systemImage: "play.fill") {
                            store.startBatch(from: prepared, start: start)
                            message = "Partia rozpoczęta. Znajdziesz ją w Produkcji."
                        }
                        Button("Zapisz recepturę", systemImage: "square.and.arrow.down") {
                            recipe = prepared
                            store.saveRecipe(recipe)
                            message = "Zapisano w Recepturach."
                        }
                        .frame(maxWidth: .infinity, minHeight: 44)
                        if let message { Text(message).foregroundStyle(theme.olive) }
                    }
                }
                .padding(16)
            }
            .id(step)
            .transition(.opacity.combined(with: .offset(x: 40)))
        }
        .animation(.snappy(duration: 0.28), value: step)
        .sensoryFeedback(.impact(weight: .light), trigger: step)
        .safeAreaInset(edge: .bottom) { navigationBar }
        .foregroundStyle(theme.text)
        .navigationTitle("Kalkulator")
        .onAppear { takeRecipe(); applyAuto() }
        .onChange(of: doseKey) { _, _ in applyAuto() }
        .onChange(of: store.calculatorRecipe) { _, _ in takeRecipe() }
        .toolbar {
            Menu("Wczytaj", systemImage: "folder") {
                ForEach(store.recipes) { saved in
                    Button(saved.name) { auto = false; recipe = saved; step = 4; pane = 0; message = nil }
                }
            }
        }
        .safeAreaInset(edge: .top) {
            HStack(spacing: 4) {
                ForEach(titles.indices, id: \.self) { n in
                    Button { step = n } label: {
                        VStack(spacing: 5) {
                            Image(systemName: icons[n]).font(.title3)
                                .foregroundStyle(n <= step ? theme.ember : theme.secondary)
                                .symbolEffect(.bounce, value: step == n)
                            Capsule().fill(n <= step ? theme.accent : Color.white.opacity(0.18)).frame(height: 6)
                            Text(titles[n]).font(.footnote.weight(n == step ? .bold : .regular)).lineLimit(1)
                        }.frame(minHeight: 40)
                    }.buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
        }
        .sheet(isPresented: $showFlours) {
            FlourPicker(flours: customFlours.flours + FlourAtlas.all) { flour in
                guard !recipe.flourBlend.contains(where: { $0.flourID == flour.id }) else { return }
                recipe.flourBlend.append(FlourBlendItem(flourID: flour.id, name: flour.name, percent: 10))
                recipe.flourBlend = FlourBlend.normalized(recipe.flourBlend)
            }
        }
        .sheet(item: $editing) { CalcKeypad(field: $0).presentationDetents([.height(520)]) }
        .sheet(isPresented: $showAdvanced, onDismiss: {
            if let saved = store.recipes.first(where: { $0.id == recipe.id }) { auto = false; recipe = saved }
        }) {
            RecipeEditorView(recipe: recipe)
        }
    }

    private func takeRecipe() {
        guard let picked = store.calculatorRecipe else { return }
        auto = false
        recipe = picked
        step = store.recipes.contains(where: { $0.id == picked.id }) ? 4 : 0
        pane = 0
        message = nil
        store.calculatorRecipe = nil
    }

    // Model zakłada zimną fermentację z drożdżami lub zaczynem dodanym wprost.
    private var autoAllowed: Bool {
        recipe.usesMolinoGrassi || (recipe.workflow != .roomTemperature && !recipe.usesBuiltPreferment && recipe.targetFermentationHours >= 16)
    }

    private var doseKey: [String] {
        ["\(auto)", "\(recipe.targetFermentationHours)", "\(fridge)", recipe.leaveningKind.rawValue,
         "\(recipe.totalDoughGrams)", "\(autoAllowed)"]
    }

    private func applyAuto() {
        guard auto, autoAllowed else { return }
        let kind = recipe.leaveningKind
        var dose = FermentationModel.suggestedLeaveningPercent(kind: kind, hours: recipe.targetFermentationHours, fridgeC: fridge)
        if kind != .molinoGrassi { dose *= FermentationModel.thermalMassDoseFactor(doughGrams: recipe.totalDoughGrams) }
        if kind.isPreferment { dose = min(max(dose, 6), 32) }
        recipe.leaveningPercent = (dose * 1000).rounded() / 1000
    }

    private var start: Date {
        GuidedSchedule.makeSteps(for: recipe, endingAt: bake).first?.scheduledAt ?? bake
    }

    private var blendW: Double? {
        let all = customFlours.flours + FlourAtlas.all
        var sum = 0.0
        for item in FlourBlend.normalized(recipe.flourBlend) {
            guard let flour = all.first(where: { $0.id == item.flourID }) else { return nil }
            sum += flour.strengthW * item.percent / 100
        }
        return sum
    }

    @ViewBuilder private var fermentationStep: some View {
        question("Kiedy pieczesz?")
        group {
            DatePicker("Wypiek", selection: $bake).font(.headline)
            HStack(spacing: 8) {
                ForEach([24.0, 48, 72], id: \.self) { hours in
                    Button { recipe.targetFermentationHours = hours } label: {
                        Text("\(Int(hours)) h").font(.title3.bold()).frame(maxWidth: .infinity, minHeight: 48)
                            .background(recipe.targetFermentationHours == hours ? theme.accent : .white.opacity(0.1), in: .capsule)
                    }.buttonStyle(.plain)
                }
            }
            row(CalcField("Czas razem", " h", 4...168, 1, $recipe.targetFermentationHours))
            row(CalcField("Lodówka", "°C", 2...8, 0.5, $fridge))
        }
        group {
            if !recipe.leaveningKind.isPreferment && !recipe.usesBuiltPreferment {
                Picker("Rodzaj", selection: $recipe.leaveningKind) {
                    Text("Molino Grassi").tag(LeaveningKind.molinoGrassi)
                    Text("Świeże").tag(LeaveningKind.freshYeast)
                    Text("Instant").tag(LeaveningKind.instantYeast)
                }
                .pickerStyle(.segmented)
            }
            if autoAllowed {
                Toggle("Dobierz automatycznie", isOn: $auto).font(.headline)
            } else {
                Text("Dla temperatury pokojowej, czasu poniżej 16 h oraz bigi i poolish ustaw ilość ręcznie.")
                    .font(.subheadline).foregroundStyle(theme.ember)
            }
            weigh(recipe.leaveningKind.polishName,
                  recipe.leaveningKind.isPreferment ? DoughMath.massBalance(recipe).prefermentOrLMGrams : DoughMath.massBalance(recipe).extraYeastGrams,
                  theme.accent)
            if auto && autoAllowed {
                Text(recipe.usesMolinoGrassi ? "Twoja stała dawka \(recipe.leaveningPercent.formatted())% mąki, niezależnie od czasu." : "\(recipe.leaveningPercent.formatted())% mąki. Szacunek modelu, obserwuj ciasto.").font(.footnote)
            } else {
                row(CalcField("Ilość", "%", 0...60, recipe.leaveningKind.isPreferment ? 1 : 0.01, $recipe.leaveningPercent))
            }
        }
        if let w = blendW, recipe.targetFermentationHours > FermentationModel.flourEnduranceHours(w: w, fridgeC: fridge) {
            Text("Ta mąka (ok. W \(Int(w))) może nie wytrzymać tak długo. Weź mocniejszą albo skróć czas.")
                .foregroundStyle(theme.accent)
        }
        SectionLabel(text: "Plan")
        if start < .now {
            Text("Start wypadałby w przeszłości. Przesuń wypiek albo skróć czas.").foregroundStyle(theme.accent)
        }
        group {
            ForEach(Array(GuidedSchedule.makeSteps(for: recipe, endingAt: bake).enumerated()), id: \.offset) { _, item in
                HStack {
                    Text(item.title)
                    Spacer()
                    Text(item.scheduledAt, format: .dateTime.weekday().hour().minute()).monospacedDigit()
                }
            }
        }
        Button("Rodzaj drożdży, metoda i piec", systemImage: "slider.horizontal.3") { showAdvanced = true }
            .frame(maxWidth: .infinity, minHeight: 44)
    }

    private var navigationBar: some View {
        VStack(spacing: 8) {
            if step < 4 {
                Text("Razem \((recipe.totalDoughGrams / 1000).formatted(.number.precision(.fractionLength(2)))) kg ciasta, mąka \(Int(DoughMath.scale(recipe).totalFlourGrams.rounded())) g")
                    .font(.subheadline.weight(.semibold)).monospacedDigit()
            }
            HStack(spacing: 10) {
                if step > 0 {
                    Button { step -= 1 } label: {
                        Label("Wstecz", systemImage: "chevron.left").font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 52).fermentoGlass(26)
                    }.buttonStyle(.plain)
                }
                if step < 4 {
                    PrimaryButton(title: "Dalej: \(titles[step + 1])") { step += 1 }
                }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 8)
    }

    private func question(_ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icons[step]).font(.title).foregroundStyle(theme.ember)
                .symbolEffect(.bounce, value: step)
            Text(text).font(.system(.largeTitle, design: .serif, weight: .bold))
        }
    }

    private func parts(_ bowl: BowlMassBalance) -> [DoughPart] {
        let flourColors: [Color] = [Color(red: 1, green: 0.88, blue: 0.62), .orange, .yellow, .brown]
        var list = FlourBlend.grams(for: recipe.flourBlend, flourToAdd: bowl.bowlFlourGrams)
            .enumerated().map { n, pair in DoughPart(name: pair.0.name, grams: pair.1, color: flourColors[n % 4]) }
        list += [DoughPart(name: "Woda", grams: bowl.bowlWaterGrams, color: .cyan),
                 DoughPart(name: "Zaczyn / preferment", grams: bowl.prefermentOrLMGrams, color: .pink),
                 DoughPart(name: "Sól", grams: bowl.saltGrams, color: .white),
                 DoughPart(name: "Oliwa", grams: bowl.oilGrams, color: .green),
                 DoughPart(name: "Cukier", grams: bowl.sugarGrams, color: .mint),
                 DoughPart(name: "Drożdże", grams: bowl.extraYeastGrams, color: .purple)]
        return list.filter { $0.grams > 0 }
    }

    private func charts(_ bowl: BowlMassBalance) -> some View {
        let list = parts(bowl)
        return VStack(spacing: 14) {
            Chart(list) { part in
                SectorMark(angle: .value("Gramy", part.grams), innerRadius: .ratio(0.68), angularInset: 2)
                    .cornerRadius(5).foregroundStyle(part.color.gradient)
            }
            .frame(height: 220)
            .overlay {
                VStack {
                    Text("\(recipe.ballCount) × \(Int(recipe.ballWeightGrams)) g")
                        .font(.system(.title2, design: .serif, weight: .bold))
                    Text("hydratacja \(recipe.hydrationPercent.formatted())%").font(.footnote)
                }
            }
            LazyVGrid(columns: [GridItem(), GridItem()], alignment: .leading, spacing: 6) {
                ForEach(list) { part in
                    HStack(spacing: 6) {
                        Circle().fill(part.color).frame(width: 10, height: 10)
                        Text(part.name).font(.footnote).lineLimit(1)
                    }
                }
            }
        }
        .padding(14).fermentoGlass()
    }

    private var method: some View {
        let steps = GuidedSchedule.makeSteps(for: prepared, endingAt: bake)
        let lines = steps.enumerated().map { "\($0.offset + 1). \($0.element.title): \($0.element.instruction)" }
        let weights = parts(DoughMath.massBalance(recipe)).map { "\($0.name): \(Int($0.grams.rounded())) g" }
        return VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(steps.enumerated()), id: \.offset) { n, step in
                HStack(alignment: .top, spacing: 12) {
                    Text("\(n + 1)").font(.headline).foregroundStyle(.black)
                        .frame(width: 34, height: 34)
                        .background([Color.orange, .cyan, .pink, .green, .yellow][n % 5], in: Circle())
                    VStack(alignment: .leading, spacing: 4) {
                        Text(step.scheduledAt, format: .dateTime.weekday().hour().minute())
                            .font(.subheadline).foregroundStyle(theme.ember)
                        Text(step.title).font(.headline)
                        Text(step.instruction).foregroundStyle(theme.secondary)
                    }
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).fermentoGlass()
            }
            ShareLink("Udostępnij przepis", item: (weights + [""] + lines).joined(separator: "\n"))
                .frame(maxWidth: .infinity, minHeight: 44)
        }
    }

    private var prepared: DoughRecipe {
        var copy = recipe
        if copy.name.trimmingCharacters(in: .whitespaces).isEmpty { copy.name = KreatorMath.generatedName(for: copy) }
        copy.flourBlend = FlourBlend.normalized(copy.flourBlend)
        if let w = blendW { copy.flourW = w }
        return copy
    }

    private func group<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        VStack(spacing: 14, content: content).padding(14).fermentoGlass()
    }

    private func total(_ label: String, _ grams: Double) -> some View {
        VStack {
            Text((grams / 1000).formatted(.number.precision(.fractionLength(2))) + " kg")
                .font(.system(.title2, design: .serif, weight: .bold)).monospacedDigit()
            Text(label).font(.footnote).foregroundStyle(theme.secondary)
        }.frame(maxWidth: .infinity)
    }

    @ViewBuilder private func weigh(_ name: String, _ grams: Double, _ color: Color) -> some View {
        if grams > 0 {
            HStack(spacing: 10) {
                ingredientIcon(name)
                Text(name).font(.headline)
                Spacer()
                Text(grams.formatted(.number.precision(.fractionLength(grams < 100 ? 1 : 0))) + " g")
                    .font(.system(.title, design: .serif, weight: .bold)).monospacedDigit().foregroundStyle(color)
                    .contentTransition(.numericText(value: grams))
                    .animation(.snappy, value: grams)
            }
        }
    }

    @ViewBuilder private func ingredientIcon(_ name: String) -> some View {
        let images = ["Woda": "WaterIngredient", "Sól": "SaltIngredient", "Oliwa": "OliveOilIngredient",
                      "Zaczyn / preferment": "PastaMadreIngredient",
                      LeaveningKind.freshYeast.polishName: "FreshYeastIngredient",
                      LeaveningKind.instantYeast.polishName: "InstantYeastIngredient",
                      LeaveningKind.molinoGrassi.polishName: "DryStarterIngredient"]
        if name == "Razem" || name == "Cukier" {
            Image(systemName: name == "Razem" ? "scalemass.fill" : "cube.fill").frame(width: 38, height: 38)
        } else {
            let leaven = name == "Drożdże" ? images[recipe.leaveningKind.polishName] : nil
            Image(images[name] ?? leaven ?? "FlourIngredient")
                .resizable().scaledToFit().frame(width: 38, height: 38)
        }
    }

    private func row(_ field: CalcField) -> some View {
        HStack(spacing: 8) {
            Text(field.label).font(.headline).frame(maxWidth: .infinity, alignment: .leading)
            stepButton(field, "minus", -field.step)
            Button { editing = field } label: {
                Text(field.value.wrappedValue.formatted(.number.precision(.fractionLength(0...2))) + field.unit)
                    .font(.system(.title2, design: .serif, weight: .bold)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .frame(width: 100, height: 46)
                    .background(.white.opacity(0.10), in: .rect(cornerRadius: 12))
            }.buttonStyle(.plain)
            stepButton(field, "plus", field.step)
        }
    }

    private func stepButton(_ field: CalcField, _ icon: String, _ delta: Double) -> some View {
        Button {
            let next = ((field.value.wrappedValue + delta) * 100).rounded() / 100
            field.value.wrappedValue = min(max(next, field.range.lowerBound), field.range.upperBound)
        } label: {
            Image(systemName: icon).frame(width: 44, height: 46).contentShape(Rectangle())
        }
        .buttonStyle(.plain).buttonRepeatBehavior(.enabled)
        .accessibilityLabel("\(field.label) \(icon == "plus" ? "więcej" : "mniej")")
    }
}

struct CalcField: Identifiable {
    let label: String, unit: String
    let range: ClosedRange<Double>
    let step: Double
    let value: Binding<Double>
    var id: String { label }

    init(_ label: String, _ unit: String, _ range: ClosedRange<Double>, _ step: Double, _ value: Binding<Double>) {
        self.label = label; self.unit = unit; self.range = range; self.step = step; self.value = value
    }
}

struct CalcKeypad: View {
    let field: CalcField
    @State private var text = ""
    @Environment(\.dismiss) private var dismiss

    private var number: Double? { Double(text.replacingOccurrences(of: ",", with: ".")) }
    private var valid: Bool { number.map(field.range.contains) ?? false }

    var body: some View {
        VStack(spacing: 14) {
            Text(field.label).font(.headline)
            Text((text.isEmpty ? field.value.wrappedValue.formatted() : text) + field.unit)
                .font(.system(size: 52, weight: .bold, design: .serif))
            Text("Zakres od \(field.range.lowerBound.formatted()) do \(field.range.upperBound.formatted())")
                .font(.footnote).foregroundStyle(!text.isEmpty && !valid ? .red : .secondary)
            LazyVGrid(columns: Array(repeating: GridItem(), count: 3), spacing: 8) {
                ForEach(["1","2","3","4","5","6","7","8","9",",","0","⌫"], id: \.self) { key in
                    Button { tap(key) } label: {
                        Text(key).font(.title2.bold()).frame(maxWidth: .infinity, minHeight: 52)
                            .background(.white.opacity(0.10), in: .rect(cornerRadius: 14))
                    }.buttonStyle(.plain)
                }
            }
            PrimaryButton(title: "Zatwierdź") {
                if let number { field.value.wrappedValue = number }
                dismiss()
            }
            .disabled(!valid).opacity(valid ? 1 : 0.4)
        }.padding()
    }

    private func tap(_ key: String) {
        if key == "⌫" { if !text.isEmpty { text.removeLast() } }
        else if key == "," { if !text.contains(",") { text += text.isEmpty ? "0," : "," } }
        else if text.count < 7 { text += key }
    }
}

struct DoughPart: Identifiable {
    let name: String
    let grams: Double
    let color: Color
    var id: String { name }
}

struct FlourPicker: View {
    let flours: [FlourRecord]
    let pick: (FlourRecord) -> Void
    @State private var search = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List(flours.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }) { flour in
                Button(flour.name) { pick(flour); dismiss() }
            }
            .searchable(text: $search, prompt: "Szukaj mąki")
            .navigationTitle("Wybierz mąkę")
        }
    }
}
