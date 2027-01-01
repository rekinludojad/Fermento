import SwiftUI

struct BatchRescueSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.pizzTheme) private var theme
    let batchID: UUID
    @State private var kitchenTemp = 23.0
    @State private var serviceShift = 0.0
    @State private var aiNote = ""

    var body: some View {
        NavigationStack {
            Form {
                EditableSliderRow(title: "Kuchnia", value: $kitchenTemp, range: 12...36, step: 1, unit: "°C", digits: 0)
                EditableSliderRow(title: "Serwis", value: $serviceShift, range: -4...6, step: 0.5, unit: "h", digits: 1)
                if let batch = store.batch(id: batchID) {
                    let advice = BatchRescue.advise(batch: batch, kitchenTempC: kitchenTemp, serviceShiftHours: serviceShift)
                    Text(advice.summary)
                    Text(advice.fridgeHint)
                    if !aiNote.isEmpty {
                        Text(aiNote)
                    }
                    Button("Zastosuj ratunek") {
                        store.applyRescue(batchID: batchID, shiftHours: advice.shiftHours)
                        dismiss()
                    }
                }
            }
            .navigationTitle("Ratuj partię")
            .dismissesKeyboardInteractively()
            .kitchenKeyboard()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Zamknij") { dismiss() } }
            }
            .task {
                guard let batch = store.batch(id: batchID) else { return }
                let advisor = LiveDoughAdvisor()
                let context = AdvisorContextBuilder.context(for: batch)
                let reply = await advisor.answer(
                    question: "Kuchnia ma \(Int(kitchenTemp))°C, serwis przesunięty o \(serviceShift) h. Jak uratować partię?",
                    context: context
                )
                aiNote = reply.text
            }
        }
    }
}

struct BatchCompareView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var leftID: UUID?
    @State private var rightID: UUID?

    var body: some View {
        let all = store.batches
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(spacing: 16) {
                    Picker("Partia A", selection: $leftID) {
                        ForEach(all) { Text($0.name).tag(Optional($0.id)) }
                    }
                    Picker("Partia B", selection: $rightID) {
                        ForEach(all) { Text($0.name).tag(Optional($0.id)) }
                    }
                    if let left = leftID.flatMap(store.batch(id:)), let right = rightID.flatMap(store.batch(id:)) {
                        HStack(alignment: .top, spacing: 12) {
                            compareCard(left)
                            compareCard(right)
                        }
                    }
                }
                .padding(20)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Porównaj partie")
        .kitchenKeyboard()
        .onAppear {
            leftID = leftID ?? all.first?.id
            rightID = rightID ?? all.dropFirst().first?.id ?? all.first?.id
        }
    }

    private func compareCard(_ batch: DoughBatch) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 6) {
                Text(batch.name).font(.headline).foregroundStyle(theme.text)
                Text(batch.recipe.flourBlend.map(\.name).joined(separator: ", "))
                Text("W \(Int(batch.recipe.flourW)) · hydracja \(TimeFormat.percent(batch.recipe.hydrationPercent))")
                Text("\(Int(batch.recipe.targetFermentationHours)) h")
                if let review = batch.bakeReview {
                    Text("Rant \(review.cornicione)/5")
                    if let image = PhotoStore.image(named: review.photoFileName) {
                        Image(uiImage: image).resizable().scaledToFill().frame(height: 80).clipped()
                    }
                    Text(review.notes).font(.caption)
                }
            }
            .font(.caption)
            .foregroundStyle(theme.secondary)
        }
    }
}
