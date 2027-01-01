import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    var embedsNavigation: Bool = true
    @State private var editorRecipe: DoughRecipe?
    @State private var showNew = false
    @State private var goldenBalls: [UUID: Int] = [:]
    @State private var selectedFilter: RecipeLibraryFilter = .all

    private var visibleGoldenRecipes: [DoughRecipe] {
        filterRecipes(store.goldenRecipes)
    }

    private var visibleRecipes: [DoughRecipe] {
        filterRecipes(store.filteredRecipes.filter { !$0.isGolden })
    }

    private func filterRecipes(_ recipes: [DoughRecipe]) -> [DoughRecipe] {
        switch selectedFilter {
        case .all:
            return recipes
        case .favorites:
            return recipes.filter { $0.isFavorite }
        case .style(let style):
            return recipes.filter { $0.style == style }
        }
    }

    var body: some View {
        if embedsNavigation {
            NavigationStack { libraryBody }
        } else {
            libraryBody
        }
    }

    private var libraryBody: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    SectionLabel(text: "Znajdź swoje ciasto")
                    filterBar
                    if !visibleGoldenRecipes.isEmpty {
                        SectionLabel(text: "Złote receptury")
                        ForEach(visibleGoldenRecipes) { recipe in
                            goldenCard(recipe)
                        }
                    }
                    SectionLabel(text: "Zapisane receptury · \(visibleRecipes.count)")
                    if visibleRecipes.isEmpty && visibleGoldenRecipes.isEmpty {
                        ArtisanCard {
                            EmptyKitchen(title: "Brak ciast w tej kategorii", subtitle: "Zmień filtr albo ułóż nową recepturę w Kreatorze.")
                        }
                    }
                    ForEach(visibleRecipes) { recipe in
                        recipeCard(recipe)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 128)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Moje ciasta")
        .toolbarBackground(theme.background, for: .navigationBar)
        .searchable(text: $store.searchText, prompt: "Szukaj nazwy, stylu, notatki")
        .onSubmit(of: .search) { KeyboardDismiss.resign() }
        .kitchenKeyboard()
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
            RecipeEditorView(recipe: KreatorMath.seededRecipe(oven: store.activeOven))
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip("Wszystkie", filter: .all)
                filterChip("Ulubione", filter: .favorites)
                ForEach(PizzaStyle.allCases, id: \.self) { style in
                    filterChip(style.polishName, filter: .style(style))
                }
            }
        }
    }

    private func filterChip(_ title: String, filter: RecipeLibraryFilter) -> some View {
        let selected = selectedFilter == filter
        return Button {
            selectedFilter = filter
            Haptics.tap()
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(selected ? .white : theme.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(selected ? theme.accent : theme.card, in: Capsule())
                .overlay(Capsule().stroke(selected ? theme.accent : theme.cardStroke, lineWidth: 1))
        }
        .buttonStyle(.plain)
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
                BallCountEditor(
                    count: Binding(
                        get: { goldenBalls[recipe.id] ?? recipe.ballCount },
                        set: { goldenBalls[recipe.id] = BallCountMath.clamp($0) }
                    ),
                    title: "Kule na start"
                )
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
        let scaled = DoughMath.scale(recipe)
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    FermentoIcon(kind: recipe.crustGoal.pizzIcon, size: 26, tint: theme.accent)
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
                Text("\(recipe.crustGoal.polishDetail) · \(recipe.leaveningKind.polishName) · hydracja \(TimeFormat.percent(recipe.hydrationPercent))")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    MetricChip(label: "Kulki", value: "\(recipe.ballCount)")
                        .frame(maxWidth: .infinity, alignment: .leading)
                    MetricChip(label: "Ciasto", value: TimeFormat.grams(scaled.totalDoughGrams))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    MetricChip(label: "Fermentacja", value: "\(Int(recipe.targetFermentationHours)) h")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                if !recipe.notes.isEmpty {
                    Text(recipe.notes)
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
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
                    .accessibilityLabel("Więcej działań dla \(recipe.name)")
                }
            }
        }
    }
}


private enum RecipeLibraryFilter: Hashable {
    case all
    case favorites
    case style(PizzaStyle)
}
