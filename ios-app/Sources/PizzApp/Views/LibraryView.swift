import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var editorRecipe: DoughRecipe?
    @State private var showNew = false

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if store.filteredRecipes.isEmpty {
                            ArtisanCard {
                                EmptyKitchen(title: "Brak receptur", subtitle: "Zapisz pierwsze ciasto albo zacznij od presetu stylu.")
                            }
                        }
                        ForEach(store.filteredRecipes) { recipe in
                            recipeCard(recipe)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 96)
                }
            }
            .navigationTitle("Moje ciasta")
            .searchable(text: $store.searchText, prompt: "Szukaj nazwy, stylu, notatki")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showNew = true
                    } label: {
                        Image(systemName: "plus.circle.fill").font(.title2)
                    }
                    .accessibilityLabel("Nowa receptura")
                }
            }
            .sheet(item: $editorRecipe) { recipe in
                RecipeEditorView(recipe: recipe)
            }
            .sheet(isPresented: $showNew) {
                RecipeEditorView(recipe: StylePresets.recipe(for: .neapolitan))
            }
        }
    }

    private func recipeCard(_ recipe: DoughRecipe) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: recipe.style.symbolName)
                        .foregroundStyle(theme.accent)
                    Text(recipe.name)
                        .font(.title3.weight(.semibold))
                        .fontDesign(.serif)
                        .foregroundStyle(theme.text)
                    Spacer()
                    Button {
                        store.toggleFavorite(recipe)
                    } label: {
                        Image(systemName: recipe.isFavorite ? "star.fill" : "star")
                            .foregroundStyle(recipe.isFavorite ? theme.accent : theme.secondary)
                    }
                    .buttonStyle(.plain)
                }
                Text("\(recipe.style.polishName) · hydracja \(TimeFormat.percent(recipe.hydrationPercent)) · \(Int(recipe.targetFermentationHours)) h")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                if !recipe.notes.isEmpty {
                    Text(recipe.notes)
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                        .lineLimit(2)
                }
                HStack(spacing: 10) {
                    Button {
                        Haptics.confirm()
                        store.startBatch(from: recipe)
                    } label: {
                        Text("Start partii")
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
}
