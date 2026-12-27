import SwiftUI
import Combine

struct DashboardView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var now = Date()
    @State private var showStart = false
    @State private var showHandsFree = false
    @State private var pane = 0
    @State private var path: [UUID] = []

    private let ticker = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                ScreenBackground()
                VStack(spacing: 0) {
                    Picker("Widok kuchni", selection: $pane) {
                        Text("Partie").tag(0)
                        Text("Harmonogram").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 6)
                    .onChange(of: pane) { _, _ in
                        Haptics.tap()
                    }

                    if pane == 1 {
                        KitchenScheduleView(showsNavigationTitle: false)
                    } else {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 20) {
                                header
                                KitchenPresetBar()
                                if store.remainingBallsAcrossTrays > 0 {
                                    ArtisanCard {
                                        Text("W kuwetach zostało \(store.remainingBallsAcrossTrays) kulek")
                                            .font(.headline)
                                            .foregroundStyle(theme.text)
                                    }
                                }
                                if let urgent = store.urgentBatch, let step = urgent.currentStep {
                                    NavigationLink(value: urgent.id) {
                                        HeroStepCard(batch: urgent, step: step, now: now)
                                    }
                                    .buttonStyle(.plain)
                                    ArtisanCard {
                                        StepGuideCard(batch: urgent, recipe: urgent.recipe, step: step)
                                    }
                                    DoughGuideLink(recipe: urgent.recipe)
                                    HStack(spacing: 10) {
                                        Button {
                                            Haptics.confirm()
                                            store.completeStep(batchID: urgent.id, stepID: step.id)
                                        } label: {
                                            Text("Oznacz krok")
                                                .font(.headline)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 14)
                                                .background(theme.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                                .foregroundStyle(.white)
                                        }
                                        .buttonStyle(.plain)
                                        Button {
                                            Haptics.tap()
                                            showHandsFree = true
                                        } label: {
                                            Text("Tryb kuchenny")
                                                .font(.headline)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 14)
                                                .background(theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                        .stroke(theme.cardStroke, lineWidth: 1)
                                                )
                                                .foregroundStyle(theme.text)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                } else if store.urgentBatch != nil {
                                    ArtisanCard {
                                        EmptyKitchen(
                                            title: "Kule czekają na piec",
                                            subtitle: "Harmonogram tej partii jest domknięty. Oceń wypiek albo uruchom kolejne ciasto."
                                        )
                                    }
                                    Button {
                                        Haptics.tap()
                                        showHandsFree = true
                                    } label: {
                                        Text("Tryb kuchenny")
                                            .font(.headline)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 14)
                                            .background(theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                                            .overlay(
                                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                                    .stroke(theme.cardStroke, lineWidth: 1)
                                            )
                                            .foregroundStyle(theme.text)
                                    }
                                    .buttonStyle(.plain)
                                } else {
                                    ArtisanCard {
                                        EmptyKitchen(
                                            title: "Kuchnia czeka",
                                            subtitle: "Ułóż ciasto w Kreatorze i rozpocznij partię. Przy 48 godzinach, 5 dniach albo dłużej zobaczysz tu wszystkie aktywne ciasta naraz."
                                        )
                                    }
                                }

                                NavigationLink {
                                    ProductionPlannerView()
                                } label: {
                                    compactLink(
                                        title: "Planer i magazyn",
                                        subtitle: "Zmiany, wsteczny harmonogram i wydanie mąki."
                                    )
                                }
                                .buttonStyle(.plain)

                                NavigationLink {
                                    KitchenToolsScreen()
                                } label: {
                                    compactLink(
                                        title: "Narzędzia zmiany",
                                        subtitle: "Dokrętka, kuwety, ściągawka i resztki ciasta."
                                    )
                                }
                                .buttonStyle(.plain)

                                HStack {
                                    SectionLabel(text: "Aktywne partie")
                                    Spacer()
                                    Text("\(store.activeBatches.count)")
                                        .font(.caption.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(theme.secondary)
                                }

                                if !store.activeBatches.isEmpty {
                                    ForEach(store.activeBatches) { batch in
                                        NavigationLink(value: batch.id) {
                                            BatchGlanceCard(batch: batch, now: now)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 128)
                        }
                        .dismissesKeyboardInteractively()
                    }
                }
            }
            .navigationTitle("Kuchnia")
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(theme.background, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Haptics.tap()
                        showStart = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                    .accessibilityLabel("Nowa partia")
                }
            }
            .navigationDestination(for: UUID.self) { id in
                if let batch = store.batch(id: id) {
                    BatchDetailView(batchID: batch.id)
                }
            }
            .sheet(isPresented: $showStart) {
                StartBatchSheet()
            }
            .fullScreenCover(isPresented: $showHandsFree) {
                if let id = store.urgentBatch?.id {
                    HandsFreeKitchenView(batchID: id)
                        .environmentObject(store)
                }
            }
            .onReceive(ticker) { now = $0 }
            .onAppear { openStartedBatchIfNeeded() }
            .onChange(of: store.openedBatchID) { _, _ in
                openStartedBatchIfNeeded()
            }
            .kitchenKeyboard()
        }
    }

    private func openStartedBatchIfNeeded() {
        guard let id = store.openedBatchID else { return }
        pane = 0
        path = [id]
        store.openedBatchID = nil
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(greeting)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(theme.secondary)
            HStack(spacing: 10) {
                PizzAppIcon(kind: .doughBall, size: 26, tint: theme.accent)
                Text("Następny krok")
                    .font(.title.weight(.semibold))
                    .fontDesign(.serif)
                    .foregroundStyle(theme.text)
            }
        }
        .padding(.top, 8)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: now)
        if hour < 11 { return "Poranny serwis ciasta" }
        if hour < 17 { return "Popołudniowa produkcja" }
        return "Wieczorna produkcja"
    }

    private func compactLink(title: String, subtitle: String) -> some View {
        ArtisanCard {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(theme.text)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(theme.secondary)
            }
        }
    }
}

struct KitchenToolsScreen: View {
    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                KitchenToolsHub()
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 128)
            }
            .dismissesKeyboardInteractively()
        }
        .navigationTitle("Narzędzia zmiany")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct HeroStepCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let batch: DoughBatch
    let step: GuideStep
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                PizzAppIcon(kind: step.kind.pizzIcon, size: 18, tint: .white)
                Text("NASTĘPNY KROK")
                    .font(.caption.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(.white.opacity(0.8))
                Spacer()
                Text(batch.recipe.style.polishName)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.16), in: Capsule())
                    .foregroundStyle(.white)
            }
            Text(batch.name)
                .font(.title2.weight(.semibold))
                .fontDesign(.serif)
                .foregroundStyle(.white)
            Text(step.title)
                .font(.title3.weight(.medium))
                .foregroundStyle(.white)
            HStack(alignment: .firstTextBaseline) {
                Text(TimeFormat.clock.string(from: step.scheduledAt))
                    .font(.system(size: 44, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.white)
                Spacer()
                Text(TimeFormat.countdown(to: step.scheduledAt, now: now))
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.9))
            }
            Text(step.instruction)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.86))
        }
        .padding(22)
        .background(
            LinearGradient(colors: [theme.heroStart, theme.heroEnd], startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .shadow(color: theme.heroEnd.opacity(0.28), radius: 20, y: 10)
        .animation(reduceMotion ? nil : .snappy, value: step.id)
    }
}

struct BatchGlanceCard: View {
    @Environment(\.pizzTheme) private var theme
    let batch: DoughBatch
    let now: Date

    var body: some View {
        ArtisanCard {
            HStack(alignment: .center, spacing: 16) {
                DoughRiseView(progress: FermentationModel.forecast(batch: batch, now: now).currentProgress)
                    .frame(width: 62, height: 62)
                VStack(alignment: .leading, spacing: 6) {
                    Text(batch.name)
                        .font(.headline)
                        .foregroundStyle(theme.text)
                    Text(batch.currentPhaseName + " · " + batch.recipe.style.polishName)
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                    if let step = batch.currentStep {
                        Text(step.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.accent)
                        Text(TimeFormat.dayClock.string(from: step.scheduledAt) + " · " + TimeFormat.countdown(to: step.scheduledAt, now: now))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(theme.secondary)
                    } else {
                        Text("Gotowe do wypieku")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(theme.olive)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(theme.secondary)
            }
        }
    }
}

struct StartBatchSheet: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                if store.recipes.isEmpty {
                    EmptyKitchen(title: "Brak ciast", subtitle: "Najpierw wygeneruj ciasto w zakładce Kreator.")
                } else {
                    List(store.recipes) { recipe in
                        Button {
                            Haptics.confirm()
                            store.startBatch(from: recipe)
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(recipe.name)
                                    .font(.headline)
                                    .foregroundStyle(theme.text)
                                Text("\(recipe.style.polishName) · \(Int(recipe.targetFermentationHours)) h · \(recipe.ballCount) kul")
                                    .font(.subheadline)
                                    .foregroundStyle(theme.secondary)
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    .scrollContentBackground(.hidden)
                    .dismissesKeyboardInteractively()
                }
            }
            .navigationTitle("Nowa partia")
            .kitchenKeyboard()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
    }
}
