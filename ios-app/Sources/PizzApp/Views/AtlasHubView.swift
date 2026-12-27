import SwiftUI

struct AtlasHubView: View {
    @State private var tab = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("Sekcja", selection: $tab) {
                    Text("Mąki").tag(0)
                    Text("Wiedza").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                if tab == 0 {
                    FlourAtlasView()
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
    @Environment(\.pizzTheme) private var theme
    @State private var query = ""
    @State private var country = "Wszystkie"
    @State private var minW: Double = 0

    var body: some View {
        let flours = FlourAtlas.search(query, country: country, minW: minW == 0 ? nil : minW)
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("Kraj", selection: $country) {
                    ForEach(FlourAtlas.countries, id: \.self) { item in
                        Text(item).tag(item)
                    }
                }
                .pickerStyle(.menu)
                HStack {
                    Text("Min. W")
                        .foregroundStyle(theme.secondary)
                    Slider(value: $minW, in: 0...380, step: 20)
                    Text(minW == 0 ? "dowolne" : "\(Int(minW))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(theme.text)
                }
                ForEach(flours) { flour in
                    ArtisanCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(flour.name)
                                    .font(.headline)
                                    .foregroundStyle(theme.text)
                                Spacer()
                                Text(flour.typeLabel)
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(theme.accent.opacity(0.12), in: Capsule())
                                    .foregroundStyle(theme.accent)
                            }
                            Text("\(flour.mill) · \(flour.country)")
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                            HStack {
                                MetricChip(label: "W", value: "\(Int(flour.strengthW))")
                                MetricChip(label: "Białko", value: TimeFormat.percent(flour.proteinPercent))
                                MetricChip(label: "Hydracja", value: "\(Int(flour.hydrationMin))–\(Int(flour.hydrationMax))%")
                            }
                            Text("Fermentacja \(Int(flour.fermentHoursMin))–\(Int(flour.fermentHoursMax)) h")
                                .font(.caption)
                                .foregroundStyle(theme.secondary)
                            Text(flour.tips)
                                .font(.subheadline)
                                .foregroundStyle(theme.text)
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 96)
        }
        .searchable(text: $query, prompt: "Mąka, młyn, typ")
    }
}

struct KnowledgeListView: View {
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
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
            .padding(.bottom, 96)
        }
    }
}
