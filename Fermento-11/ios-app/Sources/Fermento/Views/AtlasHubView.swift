import SwiftUI

struct AtlasHubView: View {
    @State private var tab = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Sekcja", selection: $tab) {
                    Text("Mąki").tag(0)
                    Text("Mieszanka").tag(1)
                    Text("Wiedza").tag(2)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                if tab == 0 {
                    FlourAtlasView()
                } else if tab == 1 {
                    WBlenderView()
                } else {
                    KnowledgeListView()
                }
            }
            .background(ScreenBackground())
            .navigationTitle("Atlas")
        }
    }
}

struct FlourAtlasView: View {
    @EnvironmentObject private var customFlours: CustomFlourStore
    @Environment(\.pizzTheme) private var theme
    @State private var query = ""
    @State private var country = "Wszystkie"
    @State private var showEditor = false
    @State private var editing: FlourRecord?

    var body: some View {
        let flours = FlourAtlas.search(query, country: country, minW: nil, custom: customFlours.flours)
        let pinned = flours.filter { FlourAtlas.pinnedIDs.contains($0.id) }
        let rest = flours.filter { !FlourAtlas.pinnedIDs.contains($0.id) }
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                NavigationLink {
                    WBlenderView()
                } label: {
                    ArtisanCard {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Mieszanka pod docelowe W")
                                    .font(.headline)
                                    .foregroundStyle(theme.text)
                                Text("Dobierz dwie albo trzy mąki i gramy na dzieżę.")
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
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(FlourAtlas.countries, id: \.self) { item in
                            Button(item) {
                                Haptics.tap()
                                country = item
                            }
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(country == item ? theme.accent : theme.card, in: Capsule())
                                .foregroundStyle(country == item ? Palette.flourCream : theme.text)
                                .fixedSize()
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.trailing, 24)
                }
                .dismissesKeyboardInteractively()
                if country == "Wszystkie" || country == "Włochy" {
                    SectionLabel(text: "Twoje mąki")
                    ForEach(pinned) { flour in
                        flourCard(flour)
                    }
                }
                ForEach(rest) { flour in
                    flourCard(flour)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 40)
            .safeAreaPadding(.bottom, 100)
        }
        .dismissesKeyboardInteractively()
        .searchable(text: $query, prompt: "Mąka, młyn, typ")
        .onSubmit(of: .search) { KeyboardDismiss.resign() }
        .kitchenKeyboard()
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    editing = nil
                    showEditor = true
                } label: {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Dodaj własną mąkę")
            }
        }
        .sheet(isPresented: $showEditor) {
            CustomFlourEditor(existing: editing)
        }
    }

    private func flourCard(_ flour: FlourRecord) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    FermentoIcon(kind: .flour, size: 20, tint: theme.accent)
                    Text(flour.name)
                        .font(.headline)
                        .foregroundStyle(theme.text)
                    Spacer()
                    Text(flour.typeLabel)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(theme.accent.opacity(0.16), in: Capsule())
                        .foregroundStyle(theme.accent)
                }
                Text("\(flour.mill) · \(flour.country)")
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
                HStack {
                    MetricChip(label: "W", value: flour.wRange)
                    MetricChip(label: "Białko", value: flour.proteinLabel)
                    MetricChip(label: "Hydracja", value: "\(Int(flour.hydrationMin))–\(Int(flour.hydrationMax))%")
                }
                if flour.wIsEstimated {
                    Text("W szacowane")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(theme.ember)
                }
                Text("Fermentacja \(Int(flour.fermentHoursMin))–\(Int(flour.fermentHoursMax)) h")
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                Text(flour.tips)
                    .font(.subheadline)
                    .foregroundStyle(theme.text)
                if flour.isCustom {
                    HStack {
                        Button("Edytuj") {
                            editing = flour
                            showEditor = true
                        }
                        Button("Usuń", role: .destructive) {
                            customFlours.delete(flour)
                        }
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        }
    }
}

struct CustomFlourEditor: View {
    @EnvironmentObject private var customFlours: CustomFlourStore
    @Environment(\.dismiss) private var dismiss
    var existing: FlourRecord?
    @State private var name = ""
    @State private var mill = ""
    @State private var strengthW = 280.0
    @State private var protein = 12.5
    @State private var plRatio = ""
    @State private var price = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Nazwa", text: $name)
                TextField("Młyn", text: $mill)
                TextField("W", value: $strengthW, format: .number)
                TextField("Białko %", value: $protein, format: .number)
                TextField("P/L (opcjonalnie)", text: $plRatio)
                TextField("Cena za kg PLN (opcjonalnie)", text: $price)
                TextField("Notatki", text: $notes, axis: .vertical)
            }
            .navigationTitle(existing == nil ? "Własna mąka" : "Edytuj mąkę")
            .dismissesKeyboardInteractively()
            .kitchenKeyboard()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Anuluj") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") {
                        customFlours.save(
                            id: existing?.id,
                            name: name,
                            mill: mill,
                            strengthW: strengthW,
                            proteinPercent: protein,
                            plRatio: Double(plRatio.replacingOccurrences(of: ",", with: ".")),
                            pricePerKgPLN: Double(price.replacingOccurrences(of: ",", with: ".")),
                            notes: notes
                        )
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                if let existing {
                    name = existing.name
                    mill = existing.mill
                    strengthW = existing.strengthW
                    protein = existing.proteinPercent ?? 12.5
                    plRatio = existing.plRatio.map { String($0) } ?? ""
                    price = existing.pricePerKgPLN.map { String($0) } ?? ""
                    notes = existing.tips
                }
            }
        }
    }
}

struct WBlenderView: View {
    @EnvironmentObject private var store: AppStore
    @EnvironmentObject private var customFlours: CustomFlourStore
    @Environment(\.pizzTheme) private var theme
    @State private var firstID = "caputo-pizzeria"
    @State private var secondID = "caputo-saccorosso"
    @State private var thirdID = ""
    @State private var targetW = 295.0
    @State private var totalGrams = 1000.0

    private var catalog: [FlourRecord] { FlourAtlas.catalog(custom: customFlours.flours) }

    var body: some View {
        let selected = [firstID, secondID, thirdID].compactMap { id in catalog.first { $0.id == id } }
        let mix = WBlender.blend(flours: selected, targetW: targetW, totalGrams: totalGrams)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ArtisanCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionLabel(text: "Dobierz pod docelowe W")
                        picker("Mąka 1", selection: $firstID)
                        picker("Mąka 2", selection: $secondID)
                        picker("Mąka 3 (opcjonalnie)", selection: $thirdID, allowNone: true)
                        EditableSliderRow(title: "Docelowe W", value: $targetW, range: 180...400, step: 5, unit: "W", digits: 0)
                        EditableSliderRow(title: "Mąka łącznie", value: $totalGrams, range: 200...5000, step: 50, unit: "g", digits: 0)
                    }
                }
                if let mix {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Wynik W \(Int(mix.achievedW.rounded()))")
                                .font(.headline)
                                .foregroundStyle(theme.text)
                            ForEach(Array(selected.enumerated()), id: \.offset) { index, flour in
                                HStack {
                                    Text(flour.name)
                                    Spacer()
                                    Text("\(Int(mix.percents[index].rounded()))% · \(TimeFormat.grams(mix.grams[index]))")
                                        .monospacedDigit()
                                }
                                .foregroundStyle(theme.text)
                            }
                            PrimaryButton(title: "Użyj tej mieszanki", systemImage: "checkmark") {
                                apply(selected: selected, mix: mix)
                            }
                        }
                    }
                } else {
                    ArtisanCard {
                        Text("Te mąki nie złożą docelowego W. Wybierz jedną słabszą i jedną mocniejszą.")
                            .foregroundStyle(theme.secondary)
                    }
                }
            }
            .padding(20)
        }
        .dismissesKeyboardInteractively()
        .navigationTitle("Mieszanka W")
        .kitchenKeyboard()
        .navigationBarTitleDisplayMode(.inline)
    }

    private func picker(_ title: String, selection: Binding<String>, allowNone: Bool = false) -> some View {
        Picker(title, selection: selection) {
            if allowNone { Text("Brak").tag("") }
            ForEach(catalog) { flour in
                Text(flour.name).tag(flour.id)
            }
        }
    }

    private func apply(selected: [FlourRecord], mix: WBlender.Mix) {
        var recipe = StylePresets.recipe(for: .neapolitan)
        recipe.name = "Mieszanka W \(Int(targetW))"
        recipe.flourW = mix.achievedW
        recipe.flourBlend = zip(selected, mix.percents).map { flour, percent in
            FlourBlendItem(flourID: flour.id, name: flour.name, percent: percent)
        }
        store.saveRecipe(recipe)
    }
}

struct KnowledgeListView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                NavigationLink {
                    DoughAcademyView()
                } label: {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("AKADEMIA CIASTA")
                                .font(.caption.weight(.semibold))
                                .tracking(1.1)
                                .foregroundStyle(theme.accent)
                            Text("Instrukcja robienia ciasta krok po kroku")
                                .font(.title3.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                            Text("Od mąki i zaczynu aż po wypiek, z naprawą typowych błędów amatora.")
                                .foregroundStyle(theme.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)
                NavigationLink {
                    RinfrescoCalculatorView(recipe: store.urgentBatch?.recipe.usesLievitoMadre == true ? store.urgentBatch?.recipe : nil)
                } label: {
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("LIEVITO MADRE")
                                .font(.caption.weight(.semibold))
                                .tracking(1.1)
                                .foregroundStyle(theme.accent)
                            Text("Kalkulator odświeżania")
                                .font(.title3.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                            Text("Pasta Madre, LiCoLi, hybryda, kąpiel wodna i rezerwa do lodówki.")
                                .foregroundStyle(theme.secondary)
                        }
                    }
                }
                .buttonStyle(.plain)
                ForEach(KnowledgeBase.articles) { article in
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(article.category.uppercased())
                                .font(.caption.weight(.semibold))
                                .tracking(1.1)
                                .foregroundStyle(theme.accent)
                            Text(article.title)
                                .font(.title3.weight(.semibold))
                                .fontDesign(.serif)
                                .foregroundStyle(theme.text)
                            Text(article.body)
                                .font(.body)
                                .foregroundStyle(theme.secondary)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 40)
            .safeAreaPadding(.bottom, 100)
        }
        .dismissesKeyboardInteractively()
    }
}
