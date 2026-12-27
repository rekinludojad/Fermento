import SwiftUI

struct TrayTrackerCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    let batch: DoughBatch

    var body: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Kuwety w chłodni")
                Text("Zostało \(batch.remainingBalls) kulek")
                    .font(.headline)
                    .foregroundStyle(theme.text)
                ForEach(batch.boxes) { box in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(box.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(theme.text)
                            Text("Zostało \(box.remainingBalls)")
                                .font(.caption)
                                .foregroundStyle(theme.secondary)
                        }
                        Spacer()
                        Button("−1") {
                            store.useBall(batchID: batch.id, boxID: box.id)
                        }
                        .disabled(box.isEmpty)
                        .font(.headline)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(theme.accent.opacity(box.isEmpty ? 0.2 : 1), in: Capsule())
                        .foregroundStyle(.white)
                    }
                }
            }
        }
    }
}

struct TemperingCalculatorCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    let batch: DoughBatch
    @State private var serviceStart = Date().addingTimeInterval(3 * 3600)
    @State private var kitchenC = 22.0
    @State private var fridgeC = 4.0

    var body: some View {
        let plan = TemperingMath.plan(
            serviceStart: serviceStart,
            kitchenC: kitchenC,
            fridgeC: fridgeC,
            ballWeightGrams: batch.recipe.ballWeightGrams
        )
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Kiedy wyjąć kuwety")
                DatePicker("Start serwisu", selection: $serviceStart)
                EditableSliderRow(title: "Kuchnia", value: $kitchenC, range: 14...36, step: 1, unit: "°C", digits: 0)
                EditableSliderRow(title: "Lodówka", value: $fridgeC, range: 2...8, step: 1, unit: "°C", digits: 0)
                Text(TimeFormat.clock.string(from: plan.pullAt))
                    .font(.system(size: 36, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(theme.accent)
                Text(plan.note)
                    .font(.subheadline)
                    .foregroundStyle(theme.secondary)
            }
        }
        .onAppear {
            if let preset = store.activePreset {
                kitchenC = preset.ambientC
                fridgeC = preset.fridgeC
            }
        }
    }
}

struct ShiftOutcomeCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    let batch: DoughBatch

    var body: some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Po zmianie")
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: 8)], spacing: 8) {
                    ForEach(ShiftOutcome.allCases) { outcome in
                        Button(outcome.polishName) {
                            store.setShiftOutcome(batchID: batch.id, outcome: outcome)
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(batch.shiftOutcome == outcome ? theme.accent : theme.background, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .foregroundStyle(batch.shiftOutcome == outcome ? .white : theme.text)
                    }
                }
                if let outcome = batch.shiftOutcome {
                    Text(ShiftAdjustment.suggestion(for: outcome).summary)
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
            }
        }
    }
}

struct KitchenPresetBar: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.kitchenPresets) { preset in
                    Button(preset.name) {
                        Haptics.tap()
                        store.selectPreset(preset)
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(store.activePresetID == preset.id ? theme.accent : theme.card, in: Capsule())
                    .foregroundStyle(store.activePresetID == preset.id ? .white : theme.text)
                }
            }
        }
        .dismissesKeyboardInteractively()
    }
}
