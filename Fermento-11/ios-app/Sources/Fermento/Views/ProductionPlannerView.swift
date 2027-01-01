import SwiftUI

struct ProductionPlannerView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var title = "Sobota"
    @State private var date = Date().addingTimeInterval(48 * 3600)
    @State private var recipeID: UUID?
    @State private var balls = 6
    @State private var hours = 48.0

    private var draftPlan: ProductionPlan? {
        guard let recipeID, var recipe = store.recipe(id: recipeID) else { return nil }
        recipe.ballCount = balls
        return ProductionPlan(title: title, serviceDate: date, recipe: recipe, ballCount: balls, maturationHours: hours)
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: "Nowa zmiana")
                            TextField("Nazwa", text: $title)
                            DatePicker("Serwis", selection: $date)
                            if store.recipes.isEmpty {
                                VStack(alignment: .leading, spacing: 10) {
                                    EmptyKitchen(title: "Najpierw zapisz recepturę", subtitle: "Utwórz ciasto w Kreatorze, a potem wróć tu, żeby zaplanować produkcję.")
                                    Button {
                                        store.selectedTab = .kreator
                                    } label: {
                                        Label("Otwórz Kreator", systemImage: "slider.horizontal.3")
                                            .font(.subheadline.weight(.semibold))
                                    }
                                    .foregroundStyle(theme.accent)
                                }
                            } else {
                                Picker("Ciasto", selection: $recipeID) {
                                    ForEach(store.recipes) { recipe in
                                        Text(recipe.name).tag(Optional(recipe.id))
                                    }
                                }
                            }
                            BallCountEditor(count: $balls)
                            EditableSliderRow(title: "Leżakowanie", value: $hours, range: 4...168, step: 1, unit: "h", digits: 0)
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(FermentationDuration.presets, id: \.self) { preset in
                                        Button(FermentationDuration.presetLabel(preset)) { hours = preset }
                                            .buttonStyle(.bordered)
                                    }
                                }
                            }
                            .dismissesKeyboardInteractively()
                            PrimaryButton(title: "Dodaj do planu") { addPlan() }
                                .disabled(draftPlan == nil || title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                    if let plan = draftPlan, plan.mixAt < Date() {
                        Label("Mieszanie wypada w przeszłości. Przesuń serwis albo skróć leżakowanie.", systemImage: "exclamationmark.triangle.fill")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(theme.ember)
                            .padding(.horizontal, 4)
                    }
                    if let plan = draftPlan {
                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionLabel(text: "Plan zmiany · podgląd")
                                Text("\(plan.ballCount) kulek · \(TimeFormat.grams(plan.recipe.totalDoughGrams)) ciasta")
                                    .font(.headline)
                                    .foregroundStyle(theme.text)
                                planStep("Mieszanie", date: plan.mixAt, icon: "tornado")
                                planStep("Do lodówki", date: plan.fridgeAt, icon: "snowflake")
                                planStep("Kulkowanie", date: plan.ballAt, icon: "circle.grid.3x3")
                                planStep("Serwis", date: plan.serviceDate, icon: "flame")
                            }
                        }
                    }
                    ForEach(store.plans.sorted { $0.serviceDate < $1.serviceDate }) { plan in
                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(plan.title)
                                    .font(.headline)
                                    .foregroundStyle(theme.text)
                                Text("\(plan.recipe.name) · \(plan.ballCount) kul · \(Int(plan.maturationHours)) h")
                                    .foregroundStyle(theme.secondary)
                                Text("Mieszanie \(TimeFormat.dayClock.string(from: plan.mixAt))")
                                Text("Lodówka \(TimeFormat.dayClock.string(from: plan.fridgeAt))")
                                Text("Kulkowanie \(TimeFormat.dayClock.string(from: plan.ballAt))")
                                Button("Usuń", role: .destructive) { store.deletePlan(plan) }
                            }
                            .foregroundStyle(theme.text)
                        }
                    }
                    if store.plans.isEmpty {
                        EmptyKitchen(title: "Plan zmian jest pusty", subtitle: "Ustaw serwis, liczbę kulek i recepturę, a Fermento rozpisze godziny pracy.")
                    }
                    NavigationLink("Wydanie z magazynu") {
                        PullListView()
                    }
                    .font(.headline)
                }
                .padding(20)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Planer produkcji")
        .kitchenKeyboard()
        .onAppear { recipeID = recipeID ?? store.recipes.first?.id }
    }

    private func addPlan() {
        guard let recipeID, var recipe = store.recipe(id: recipeID) else { return }
        recipe.ballCount = balls
        store.savePlan(ProductionPlan(title: title, serviceDate: date, recipe: recipe, ballCount: balls, maturationHours: hours))
    }

    private func planStep(_ title: String, date: Date, icon: String) -> some View {
        HStack(spacing: 9) {
            Image(systemName: icon)
                .foregroundStyle(theme.ember)
                .frame(width: 20)
            Text(title)
                .foregroundStyle(theme.secondary)
            Spacer()
            Text(TimeFormat.dayClock.string(from: date))
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(theme.text)
        }
        .font(.subheadline)
    }
}

struct PullListView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var checked: Set<String> = []

    var body: some View {
        let recipes = store.activeBatches.map(\.recipe) + store.plans.map(\.recipe)
        let items = PullListMath.consolidate(recipes: recipes)
        ZStack {
            ScreenBackground()
            List {
                ForEach(items) { item in
                    Button {
                        if checked.contains(item.id) { checked.remove(item.id) } else { checked.insert(item.id) }
                    } label: {
                        HStack {
                            Image(systemName: checked.contains(item.id) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(theme.accent)
                            Text(item.name).foregroundStyle(theme.text)
                            Spacer()
                            Text(item.grams >= 1000 ? PolishFormat.decimal(item.grams / 1000, digits: 2) + " kg" : TimeFormat.grams(item.grams))
                                .monospacedDigit()
                                .foregroundStyle(theme.secondary)
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Wydanie z magazynu")
        .kitchenKeyboard()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: items.map { "\($0.name): \(TimeFormat.grams($0.grams))" }.joined(separator: "\n"))
            }
        }
    }
}
