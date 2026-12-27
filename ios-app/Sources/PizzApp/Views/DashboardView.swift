import SwiftUI
import Combine

struct DashboardView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var now = Date()
    @State private var showStart = false

    private let ticker = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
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
                        } else {
                            ArtisanCard {
                                EmptyKitchen(
                                    title: "Kuchnia czeka",
                                    subtitle: "Uruchom partię z biblioteki. Przy 48 h, 5 dniach albo dłużej zobaczysz tu wszystkie aktywne ciasta naraz."
                                )
                            }
                        }

                        NavigationLink {
                            AdvisorView(initialBatchID: store.urgentBatch?.id, embedsNavigation: false)
                        } label: {
                            ArtisanCard {
                                HStack(spacing: 14) {
                                    Image(systemName: "bubble.left.and.text.bubble.right.fill")
                                        .font(.title2)
                                        .foregroundStyle(theme.accent)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Doradca na żywo")
                                            .font(.headline)
                                            .foregroundStyle(theme.text)
                                        Text("Pytaj o aktywną partię: lodówka, kulkowanie, temperatury.")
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

                        NavigationLink {
                            KitchenScheduleView()
                        } label: {
                            ArtisanCard {
                                HStack(spacing: 14) {
                                    Image(systemName: "calendar")
                                        .font(.title2)
                                        .foregroundStyle(theme.accent)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Harmonogram kuchni")
                                            .font(.headline)
                                            .foregroundStyle(theme.text)
                                        Text("Do 7 dni — wszystkie partie na jednej osi, dzień po dniu.")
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

                        NavigationLink {
                            ProductionPlannerView()
                        } label: {
                            ArtisanCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Planer i magazyn")
                                            .font(.headline)
                                            .foregroundStyle(theme.text)
                                        Text("Zmiany, wsteczny harmonogram i wydanie mąki.")
                                            .font(.subheadline)
                                            .foregroundStyle(theme.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(theme.secondary)
                                }
                            }
                        }
                        .buttonStyle(.plain)

                        KitchenToolsHub()

                        HStack {
                            SectionLabel(text: "Aktywne partie")
                            Spacer()
                            Text("\(store.activeBatches.count)")
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(theme.secondary)
                        }

                        if store.activeBatches.isEmpty {
                            ArtisanCard {
                                Text("Brak aktywnych partii. Jutro i tak będziesz mieć wczorajsze ciasto — zacznij dziś.")
                                    .foregroundStyle(theme.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        } else {
                            ForEach(store.activeBatches) { batch in
                                NavigationLink(value: batch.id) {
                                    BatchGlanceCard(batch: batch, now: now)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 96)
                }
            }
            .navigationTitle("PizzApp")
            .navigationBarTitleDisplayMode(.large)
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
            .onReceive(ticker) { now = $0 }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(greeting)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(theme.secondary)
            Text("Co teraz zrobić")
                .font(.largeTitle.weight(.semibold))
                .fontDesign(.serif)
                .foregroundStyle(theme.text)
        }
        .padding(.top, 8)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: now)
        if hour < 11 { return "Poranny serwis ciasta" }
        if hour < 17 { return "Popołudniowe prowadzenie" }
        return "Wieczorna produkcja"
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
            Button {
                Haptics.confirm()
                store.completeStep(batchID: batch.id, stepID: step.id)
            } label: {
                Text("Oznacz jako zrobione")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .foregroundStyle(theme.heroEnd)
            }
            .buttonStyle(.plain)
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
                List(store.recipes) { recipe in
                    Button {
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
            }
            .navigationTitle("Nowa partia")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zamknij") { dismiss() }
                }
            }
        }
    }
}
