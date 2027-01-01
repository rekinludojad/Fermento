import SwiftUI

struct LibraryView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    var embedsNavigation: Bool = true
    @State private var editorRecipe: DoughRecipe?
    @State private var filter = 0
    @State private var editMode = EditMode.inactive
    @State private var selection = Set<UUID>()
    @State private var toDelete: [DoughRecipe] = []

    private var visible: [DoughRecipe] {
        store.filteredRecipes
            .filter { filter == 0 || (filter == 1 ? $0.isFavorite : $0.isGolden) }
            .sorted { a, b in
                if a.isFavorite != b.isFavorite { return a.isFavorite }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
    }

    var body: some View {
        if embedsNavigation {
            NavigationStack { list }
        } else {
            list
        }
    }

    private var list: some View {
        List(selection: $selection) {
            Picker("Filtr", selection: $filter) {
                Text("Wszystkie").tag(0)
                Text("Ulubione").tag(1)
                Text("Złote").tag(2)
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
            .selectionDisabled()

            if visible.isEmpty {
                Text("Brak ciast. Dodaj nowe plusem albo zmień filtr.")
                    .listRowBackground(Color.clear).selectionDisabled()
            }
            ForEach(visible) { recipe in
                row(recipe).tag(recipe.id)
                    .listRowBackground(Palette.stone.opacity(0.8))
            }
        }
        .scrollContentBackground(.hidden)
        .background { ScreenBackground() }
        .environment(\.editMode, $editMode)
        .navigationTitle("Moje ciasta (\(store.recipes.count))")
        .searchable(text: $store.searchText, placement: .navigationBarDrawer(displayMode: .always), prompt: "Szukaj ciasta")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button(editMode == .active ? "Gotowe" : "Zaznacz") {
                    editMode = editMode == .active ? .inactive : .active
                    selection = []
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                if editMode == .active {
                    Button("Usuń (\(selection.count))", role: .destructive) {
                        toDelete = store.recipes.filter { selection.contains($0.id) }
                    }
                    .disabled(selection.isEmpty)
                } else {
                    Button("Nowe ciasto", systemImage: "plus") { newRecipe() }
                }
            }
        }
        .confirmationDialog("Usunąć wybrane ciasta (\(toDelete.count))?",
                            isPresented: Binding(get: { !toDelete.isEmpty }, set: { if !$0 { toDelete = [] } }),
                            titleVisibility: .visible) {
            Button("Usuń", role: .destructive) {
                toDelete.forEach { store.deleteRecipe($0) }
                toDelete = []
                selection = []
                editMode = .inactive
            }
        }
        .sheet(item: $editorRecipe) { RecipeEditorView(recipe: $0) }
    }

    private func row(_ recipe: DoughRecipe) -> some View {
        Button { open(recipe) } label: {
            HStack(spacing: 12) {
                Image(systemName: recipe.isGolden ? "crown.fill" : (recipe.isFavorite ? "star.fill" : "circle.fill"))
                    .foregroundStyle(theme.ember)
                VStack(alignment: .leading, spacing: 3) {
                    Text(recipe.name).font(.headline).foregroundStyle(theme.text)
                    Text("\(recipe.ballCount) × \(Int(recipe.ballWeightGrams)) g · \(recipe.hydrationPercent.formatted())% · \(Int(recipe.targetFermentationHours)) h")
                        .font(.subheadline).foregroundStyle(theme.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(theme.secondary)
            }
            .padding(.vertical, 4)
        }
        .disabled(editMode == .active)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Usuń", systemImage: "trash") { toDelete = [recipe] }.tint(.red)
            Button("Kopia", systemImage: "doc.on.doc") { store.duplicateRecipe(recipe) }.tint(.indigo)
        }
        .swipeActions(edge: .leading) {
            Button("Ulubione", systemImage: "star") { store.toggleFavorite(recipe) }.tint(.orange)
        }
        .contextMenu {
            Button("Rozpocznij partię", systemImage: "play.fill") {
                if recipe.isGolden {
                    store.startGolden(recipe, ballCount: recipe.ballCount)
                } else {
                    store.startBatch(from: recipe)
                }
            }
            Button("Edytuj zaawansowane", systemImage: "slider.horizontal.3") { editorRecipe = recipe }
            Button("Duplikuj", systemImage: "doc.on.doc") { store.duplicateRecipe(recipe) }
            Button("Usuń", systemImage: "trash", role: .destructive) { toDelete = [recipe] }
        }
    }

    private func open(_ recipe: DoughRecipe) {
        // Wewnątrz edytora (arkusz) nie przełączamy zakładek.
        guard embedsNavigation else { editorRecipe = recipe; return }
        store.calculatorRecipe = recipe
        store.selectedTab = .kreator
    }

    private func newRecipe() {
        var seeded = KreatorMath.seededRecipe(oven: store.activeOven)
        seeded.id = UUID()
        seeded.name = ""
        seeded.prefermentStyle = .direct
        seeded.leaveningKind = .molinoGrassi
        seeded.leaveningPercent = LeaveningKind.molinoGrassi.defaultPercent
        if embedsNavigation {
            store.calculatorRecipe = seeded
            store.selectedTab = .kreator
        } else {
            editorRecipe = seeded
        }
    }
}
