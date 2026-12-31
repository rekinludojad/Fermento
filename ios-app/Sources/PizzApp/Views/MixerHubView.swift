import SwiftUI

struct MixerHubView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var selectedRecipeID: UUID?

    private var selectedRecipe: DoughRecipe? {
        if let selectedRecipeID, let recipe = store.recipe(id: selectedRecipeID) {
            return recipe
        }
        return store.recipes.first
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Maxima MSM 50")
                                .font(.title2.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                            Text("Twój spiralny mikser · model 09361050")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                            HStack(spacing: 8) {
                                metric("Misa", "50 l")
                                metric("Max. ciasto", "32 kg")
                                metric("Max. mąka", "20 kg")
                            }
                            HStack(spacing: 8) {
                                metric("Min. ciasto", "15 kg")
                                metric("Spirala", "120 / 240")
                                metric("Misa", "15 / 30")
                            }
                            Text("Wartości obrotów podano w obr./min. Kalkulator pilnuje limitu gotowego ciasta i limitu samej mąki oddzielnie.")
                                .font(.caption)
                                .foregroundStyle(theme.secondary)
                        }
                    }

                    if store.recipes.isEmpty {
                        ArtisanCard {
                            EmptyKitchen(title: "Brak receptur", subtitle: "Zapisz ciasto w Kreatorze, żeby sprawdzić, czy cały wsad mieści się w dzieży.")
                        }
                    } else {
                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 10) {
                                SectionLabel(text: "Sprawdź recepturę")
                                Picker("Receptura", selection: Binding(
                                    get: { selectedRecipeID ?? store.recipes.first?.id },
                                    set: { selectedRecipeID = $0 }
                                )) {
                                    ForEach(store.recipes) { recipe in
                                        Text(recipe.name.isEmpty ? recipe.style.polishName : recipe.name)
                                            .tag(Optional(recipe.id))
                                    }
                                }
                                .pickerStyle(.menu)
                                if let recipe = selectedRecipe {
                                    let scaled = DoughMath.scale(recipe)
                                    HStack {
                                        Text("Cała receptura")
                                            .foregroundStyle(theme.secondary)
                                        Spacer()
                                        Text(TimeFormat.grams(scaled.totalDoughGrams))
                                            .font(.headline.monospacedDigit())
                                            .foregroundStyle(theme.text)
                                    }
                                    HStack {
                                        Text("Mąka łącznie")
                                            .foregroundStyle(theme.secondary)
                                        Spacer()
                                        Text(TimeFormat.grams(scaled.totalFlourGrams))
                                            .font(.headline.monospacedDigit())
                                            .foregroundStyle(theme.text)
                                    }
                                }
                            }
                        }
                        if let recipe = selectedRecipe {
                            MixerSplitCard(recipe: recipe)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 120)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Mikser")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            selectedRecipeID = selectedRecipeID ?? store.recipes.first?.id
        }
        .kitchenKeyboard()
    }

    private func metric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(theme.secondary)
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(theme.text)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
