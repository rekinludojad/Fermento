import SwiftUI
import Combine

struct BatchDetailView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    let batchID: UUID
    @State private var now = Date()
    @State private var editingEntry: FermentationLogEntry?
    @State private var showHandsFree = false
    @State private var showBakeReview = false
    @State private var archiveAfterReview = false
    @State private var showRescue = false
    @State private var shareURL: URL?
    @State private var showDeleteConfirmation = false

    private let ticker = Timer.publish(every: 20, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            ScreenBackground()
            if let batch = store.batch(id: batchID) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if let step = batch.currentStep {
                            HeroStepCard(batch: batch, step: step, now: now)
                            ArtisanCard {
                                StepGuideCard(batch: batch, recipe: batch.recipe, step: step)
                            }
                            if batch.status == .active {
                                PrimaryButton(title: "Oznacz krok jako wykonany", systemImage: "checkmark") {
                                    Haptics.confirm()
                                    store.completeStep(batchID: batch.id, stepID: step.id)
                                }
                            }
                            DoughGuideLink(recipe: batch.recipe)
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

                        if batch.status == .active {
                            PrimaryButton(title: "Tryb kuchenny", systemImage: "hand.raised.fill") {
                                showHandsFree = true
                            }
                            if [.autolyse, .addLeaven, .addSalt, .addOil, .fold, .mixPreferment].contains(batch.currentStep?.kind ?? .bake) {
                                ArtisanCard {
                                    MixerBowlView(phase: MixerPhase.from(step: batch.currentStep))
                                }
                            }
                            Button("Ratuj partię") { showRescue = true }
                                .font(.headline)
                                .foregroundStyle(theme.accent)
                        }
                        DoughRiseView(progress: FermentationModel.forecast(batch: batch, now: now).currentProgress)
                            .frame(maxWidth: .infinity)
                        if store.showFoodCost {
                            Text("Koszt partii \(PolishFormat.decimal(FoodCostMath.batchCost(recipe: batch.recipe, flourPrice: store.flourPricePLN), digits: 2)) zł · kulka \(PolishFormat.decimal(FoodCostMath.ballCost(recipe: batch.recipe, flourPrice: store.flourPricePLN), digits: 2)) zł")
                                .font(.caption)
                                .foregroundStyle(theme.secondary)
                        }
                        Button("Karta receptury PNG") {
                            shareURL = RecipeCardRenderer.writeTempPNG(for: batch)
                            if let data = RecipeCardRenderer.png(for: batch) {
                                RecipeCardRenderer.saveToPhotos(data)
                            }
                        }
                        .font(.headline)
                        .foregroundStyle(theme.accent)
                        if let shareURL {
                            ShareLink(item: shareURL) {
                                Text("Udostępnij kartę")
                            }
                        }

                        if !batch.boxes.isEmpty {
                            TrayTrackerCard(batch: batch)
                        }
                        if batch.status == .active {
                            TemperingCalculatorCard(batch: batch)
                        }
                        ShiftOutcomeCard(batch: batch)
                        MixerSplitCard(recipe: batch.recipe)
                        OvenHintCard(recipe: batch.recipe)
                        Button("Zapisz jako złoty nastaw") {
                            store.saveGolden(from: batch)
                        }
                        .font(.headline)
                        .foregroundStyle(theme.accent)

                        keyTimes(batch)
                        ingredients(batch)
                        bakeReviewCard(batch)
                        FermentationChartCard(batch: batch)

                        SectionLabel(text: "Harmonogram")
                        ArtisanCard(padding: 16) {
                            VStack(alignment: .leading, spacing: 0) {
                                ForEach(batch.steps) { step in
                                    TimelineRow(step: step, isCurrent: batch.currentStep?.id == step.id, now: now)
                                    if batch.currentStep?.id == step.id {
                                        StepGuideCard(batch: batch, recipe: batch.recipe, step: step, compact: true)
                                            .padding(.bottom, 12)
                                    }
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

                        Button {
                            archiveAfterReview = false
                            showBakeReview = true
                        } label: {
                            Text(batch.bakeReview == nil ? "Oceń wypiek" : "Edytuj kartę wypieku")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                .foregroundStyle(theme.text)
                        }
                        .buttonStyle(.plain)

                        if batch.status == .active {
                            PrimaryButton(title: "Archiwizuj partię", systemImage: "archivebox") {
                                archiveAfterReview = true
                                showBakeReview = true
                            }
                        }

                        Button(role: .destructive) {
                            showDeleteConfirmation = true
                        } label: {
                            Label("Usuń partię i jej przypomnienia", systemImage: "trash")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(.red)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 128)
                }
                .dismissesKeyboardInteractively()
            } else {
                EmptyKitchen(title: "Nie znaleziono partii", subtitle: "Mogła zostać usunięta.")
            }
        }
        .kitchenKeyboard()
        .navigationTitle(store.batch(id: batchID)?.name ?? "Partia")
        .navigationBarTitleDisplayMode(.inline)
        .onReceive(ticker) { now = $0 }
        .sheet(item: $editingEntry) { entry in
            LogEditorSheet(batchID: batchID, entry: entry)
        }
        .fullScreenCover(isPresented: $showHandsFree) {
            HandsFreeKitchenView(batchID: batchID)
                .environmentObject(store)
        }
        .sheet(isPresented: $showBakeReview) {
            BakeReviewSheet(batchID: batchID, archiveAfterSave: archiveAfterReview)
                .environmentObject(store)
        }
        .sheet(isPresented: $showRescue) {
            BatchRescueSheet(batchID: batchID)
                .environmentObject(store)
        }
        .confirmationDialog(
            "Usunąć tę partię ciasta?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Usuń partię i przypomnienia", role: .destructive) {
                if let batch = store.batch(id: batchID) {
                    store.deleteBatch(batch)
                }
                dismiss()
            }
            Button("Anuluj", role: .cancel) {}
        } message: {
            Text("Partia zostanie trwale usunięta z historii, a jej powiadomienia i alarmy zostaną anulowane.")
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
                ForEach(scaled.stages) { stage in
                    Text(stage.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.accent)
                    ForEach(stage.ingredients) { item in
                        HStack {
                            Text(item.name)
                                .foregroundStyle(theme.text)
                            Spacer()
                            Text(TimeFormat.grams(item.grams))
                                .font(.headline.monospacedDigit())
                                .foregroundStyle(theme.text)
                        }
                    }
                }
                if let preferment = scaled.preferment {
                    Text("Preferment wnosi \(TimeFormat.grams(preferment.flourGrams)) mąki i \(TimeFormat.grams(preferment.waterGrams)) wody — odjęte od ciasta właściwego.")
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
            }
        }
    }

    @ViewBuilder
    private func bakeReviewCard(_ batch: DoughBatch) -> some View {
        if let review = batch.bakeReview {
            ArtisanCard {
                VStack(alignment: .leading, spacing: 10) {
                    SectionLabel(text: "Karta wypieku")
                    if let image = PhotoStore.image(named: review.photoFileName) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 160)
                            .clipped()
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    Text("Rant \(review.cornicione)/5 · rozciągliwość \(review.extensibility)/5 · chrupkość \(review.crispness)/5 · fermentacja \(review.fermentationAccuracy)/5")
                        .font(.subheadline)
                        .foregroundStyle(theme.text)
                    if !review.notes.isEmpty {
                        Text(review.notes)
                            .font(.subheadline)
                            .foregroundStyle(theme.secondary)
                    }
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
                        MetricChip(label: "Ciasto", value: PolishFormat.celsius(dough))
                    }
                    if let ambient = entry.ambientTemperatureC {
                        MetricChip(label: "Otoczenie", value: PolishFormat.celsius(ambient))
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
            .dismissesKeyboardInteractively()
            .kitchenKeyboard()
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
