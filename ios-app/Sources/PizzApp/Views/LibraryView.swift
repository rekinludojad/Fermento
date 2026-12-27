import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var editorRecipe: DoughRecipe?
    @State private var showNew = false
    @State private var goldenBalls: [UUID: Int] = [:]

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        SectionLabel(text: "Moje ciasta")
                        if !store.goldenRecipes.isEmpty {
                            ForEach(store.goldenRecipes) { recipe in
                                goldenCard(recipe)
                            }
                        }
                        if store.filteredRecipes.isEmpty {
                            ArtisanCard {
                                EmptyKitchen(title: "Brak zapisanych ciast", subtitle: "Ułóż pierwsze ciasto w kalkulatorze albo zacznij od stylu.")
                            }
                        }
                        ForEach(store.filteredRecipes) { recipe in
                            recipeCard(recipe)
                        }

                        Button {
                            showNew = true
                            Haptics.tap()
                        } label: {
                            ArtisanCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Kalkulator ciasta")
                                            .font(.headline)
                                            .foregroundStyle(theme.text)
                                        Text("Piec góra/dół, rant, mieszanka mąk, 4–168 h i temperatura wody z lodem.")
                                            .font(.subheadline)
                                            .foregroundStyle(theme.secondary)
                                    }
                                    Spacer()
                                    PizzAppIcon(kind: .flour, size: 28, tint: theme.accent)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 128)
                }
            }
            .navigationTitle("Receptury")
            .toolbarBackground(theme.background, for: .navigationBar)
            .searchable(text: $store.searchText, prompt: "Szukaj nazwy, stylu, notatki")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.tap()
                        showNew = true
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }
                    .accessibilityLabel("Nowe ciasto")
                }
            }
            .sheet(item: $editorRecipe) { recipe in
                RecipeEditorView(recipe: recipe)
            }
            .sheet(isPresented: $showNew) {
                RecipeEditorView(recipe: seededCalculatorRecipe())
            }
        }
    }

    private func goldenCard(_ recipe: DoughRecipe) -> some View {
        let balls = goldenBalls[recipe.id] ?? recipe.ballCount
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                Text(recipe.name)
                    .font(.title3.weight(.semibold))
                    .fontDesign(.serif)
                    .foregroundStyle(theme.text)
                Text("Złoty nastaw · hydracja \(TimeFormat.percent(recipe.hydrationPercent))")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                Stepper("Kule na start: \(balls)", value: Binding(
                    get: { goldenBalls[recipe.id] ?? recipe.ballCount },
                    set: { goldenBalls[recipe.id] = $0 }
                ), in: 1...80)
                Button {
                    Haptics.confirm()
                    store.startGolden(recipe, ballCount: balls)
                } label: {
                    Text("Rozpocznij partię")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(theme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func recipeCard(_ recipe: DoughRecipe) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    PizzAppIcon(kind: recipe.crustGoal.pizzIcon, size: 26, tint: theme.accent)
                    Text(recipe.name)
                        .font(.title3.weight(.semibold))
                        .fontDesign(.serif)
                        .foregroundStyle(theme.text)
                    Spacer()
                    Button {
                        Haptics.tap()
                        store.toggleFavorite(recipe)
                    } label: {
                        Image(systemName: recipe.isFavorite ? "star.fill" : "star")
                            .foregroundStyle(recipe.isFavorite ? theme.accent : theme.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(recipe.isFavorite ? "Usuń z ulubionych" : "Dodaj do ulubionych")
                }
                Text("\(recipe.crustGoal.polishDetail) · \(Int(recipe.ovenTopC))/\(Int(recipe.ovenBottomC))°C · hydracja \(TimeFormat.percent(recipe.hydrationPercent)) · \(Int(recipe.targetFermentationHours)) h")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                if !recipe.notes.isEmpty {
                    Text(recipe.notes)
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                        .lineLimit(2)
                }
                if let outcome = store.lastOutcome(for: recipe) {
                    Text(ShiftAdjustment.suggestion(for: outcome).summary)
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
                HStack(spacing: 10) {
                    Button {
                        Haptics.confirm()
                        store.startBatch(from: recipe)
                    } label: {
                        Text("Rozpocznij partię")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(theme.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    Menu {
                        Button("Edytuj") { editorRecipe = recipe }
                        Button("Duplikuj") { store.duplicateRecipe(recipe) }
                        Button("Usuń", role: .destructive) { store.deleteRecipe(recipe) }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title2)
                            .foregroundStyle(theme.secondary)
                            .frame(width: 44, height: 44)
                    }
                }
            }
        }
    }

    private func seededCalculatorRecipe() -> DoughRecipe {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.crustGoal = .canotto
        recipe.style = .neapolitan
        if let oven = store.activeOven {
            recipe.ovenKind = oven.kind
            recipe.ovenTopC = oven.topC
            recipe.ovenBottomC = oven.bottomC
        } else {
            recipe.ovenKind = .electric
            recipe.ovenTopC = 450
            recipe.ovenBottomC = 350
        }
        return recipe
    }
}
