import SwiftUI
import Combine

struct BatchDetailView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    let batchID: UUID
    @State private var now = Date()
    @State private var editingEntry: FermentationLogEntry?

    private let ticker = Timer.publish(every: 20, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            ScreenBackground()
            if let batch = store.batch(id: batchID) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if let step = batch.currentStep {
                            HeroStepCard(batch: batch, step: step, now: now)
                        } else {
                            ArtisanCard {
                                Text("Partia przeszła cały harmonogram. Oceń kule i piecz, gdy są napowietrzone.")
                                    .foregroundStyle(theme.text)
                            }
                        }

                        NavigationLink {
                            AdvisorView(initialBatchID: batch.id, embedsNavigation: false)
                        } label: {
                            ArtisanCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Zapytaj doradcę")
                                            .font(.headline)
                                            .foregroundStyle(theme.text)
                                        Text("Kontekst tej partii zostanie dołączony automatycznie.")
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

                        keyTimes(batch)
                        ingredients(batch)
                        FermentationChartCard(batch: batch)

                        SectionLabel(text: "Harmonogram")
                        ArtisanCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 0) {
                                ForEach(batch.steps) { step in
                                    TimelineRow(step: step, isCurrent: batch.currentStep?.id == step.id, now: now)
                                }
                            }
                        }

                        SectionLabel(text: "Dziennik fermentacji")
                        ForEach(batch.log) { entry in
                            Button {
                                editingEntry = entry
                            } label: {
                                logCard(entry)
                            }
                            .buttonStyle(.plain)
                        }

                        if batch.status == .active {
                            PrimaryButton(title: "Archiwizuj partię", systemImage: "archivebox") {
                                store.archiveBatch(batch)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 96)
                }
            } else {
                EmptyKitchen(title: "Nie znaleziono partii", subtitle: "Mogła zostać usunięta.")
            }
        }
        .navigationTitle(store.batch(id: batchID)?.name ?? "Partia")
        .navigationBarTitleDisplayMode(.inline)
        .onReceive(ticker) { now = $0 }
        .sheet(item: $editingEntry) { entry in
            LogEditorSheet(batchID: batchID, entry: entry)
        }
    }

    private func keyTimes(_ batch: DoughBatch) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionLabel(text: "Kluczowe godziny")
                timeRow("Lodówka", GuidedSchedule.fridgeStep(in: batch.steps)?.scheduledAt)
                timeRow("Kulkowanie", GuidedSchedule.ballingStep(in: batch.steps)?.scheduledAt)
                timeRow("Ogrzewanie", GuidedSchedule.temperStep(in: batch.steps)?.scheduledAt)
                timeRow("Wypiek", batch.steps.last?.scheduledAt)
            }
        }
    }

    private func timeRow(_ label: String, _ date: Date?) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(theme.secondary)
            Spacer()
            Text(date.map { TimeFormat.dayClock.string(from: $0) } ?? "—")
                .font(.headline.monospacedDigit())
                .foregroundStyle(theme.text)
        }
    }

    private func ingredients(_ batch: DoughBatch) -> some View {
        let scaled = DoughMath.scale(batch.recipe)
        return ArtisanCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionLabel(text: "Składniki na \(batch.recipe.ballCount) kul")
                ForEach(scaled.ingredients) { item in
                    HStack {
                        Text(item.name)
                            .foregroundStyle(theme.text)
                        Spacer()
                        Text(TimeFormat.grams(item.grams))
                            .font(.headline.monospacedDigit())
                            .foregroundStyle(theme.text)
                    }
                }
                if let preferment = scaled.preferment {
                    Text("Zaczyn wnosi \(TimeFormat.grams(preferment.flourGrams)) mąki i \(TimeFormat.grams(preferment.waterGrams)) wody — odjęte od mąki z worka i wody wlewanej.")
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
            }
        }
    }

    private func logCard(_ entry: FermentationLogEntry) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(entry.stage.polishName)
                        .font(.headline)
                        .foregroundStyle(theme.text)
                    Spacer()
                    Text(TimeFormat.dayClock.string(from: entry.startedAt))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(theme.secondary)
                }
                HStack(spacing: 12) {
                    if let dough = entry.doughTemperatureC {
                        MetricChip(label: "Ciasto", value: String(format: "%.1f°C", dough))
                    }
                    if let ambient = entry.ambientTemperatureC {
                        MetricChip(label: "Otoczenie", value: String(format: "%.1f°C", ambient))
                    }
                }
                if !entry.notes.isEmpty {
                    Text(entry.notes)
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                }
            }
        }
    }
}

struct LogEditorSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    let batchID: UUID
    @State var entry: FermentationLogEntry

    var body: some View {
        NavigationStack {
            Form {
                Picker("Etap", selection: $entry.stage) {
                    ForEach(FermentationStage.allCases) { stage in
                        Text(stage.polishName).tag(stage)
                    }
                }
                DatePicker("Początek", selection: $entry.startedAt)
                DatePicker("Koniec", selection: Binding(
                    get: { entry.endedAt ?? entry.startedAt },
                    set: { entry.endedAt = $0 }
                ))
                TextField("Temp. ciasta °C", value: $entry.doughTemperatureC, format: .number)
                    .keyboardType(.decimalPad)
                TextField("Temp. otoczenia °C", value: $entry.ambientTemperatureC, format: .number)
                    .keyboardType(.decimalPad)
                TextField("Notatka", text: $entry.notes, axis: .vertical)
            }
            .navigationTitle("Wpis dziennika")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Anuluj") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Zapisz") {
                        store.updateLogEntry(batchID: batchID, entry: entry)
                        dismiss()
                    }
                }
            }
        }
    }
}
