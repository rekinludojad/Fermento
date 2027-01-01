import SwiftUI
import Charts

struct FermentationHubView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    @State private var selectedBatchID: UUID?
    var embedsNavigation: Bool = true

    var body: some View {
        if embedsNavigation {
            NavigationStack { hubBody }
        } else {
            hubBody
        }
    }

    private var hubBody: some View {
        ZStack {
            ScreenBackground()
            curvePane
        }
        .navigationTitle("Fermentacja")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(theme.background, for: .navigationBar)
        .kitchenKeyboard()
        .onAppear {
            if selectedBatchID == nil {
                selectedBatchID = store.urgentBatch?.id
            }
        }
        .onChange(of: store.activeBatches.map(\.id)) { _, ids in
            if let selectedBatchID, ids.contains(selectedBatchID) { return }
            selectedBatchID = store.urgentBatch?.id
        }
    }

    private var curvePane: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let batch = selectedBatch {
                    if store.activeBatches.count > 1 {
                        ScrollView(.horizontal) {
                            HStack {
                                ForEach(store.activeBatches) { item in
                                    Button { selectedBatchID = item.id } label: {
                                        Text(item.name).font(.headline).padding(.horizontal, 16).frame(minHeight: 44)
                                            .background(item.id == batch.id ? theme.accent : theme.card, in: Capsule())
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        overview(batch, now: context.date)
                    }
                    steps(batch)
                    DisclosureGroup("Szczegółowy wykres i „co jeśli?”") {
                        FermentationChartCard(batch: batch)
                    }
                    .font(.headline).padding(14).fermentoGlass()
                } else {
                    ArtisanCard {
                        EmptyKitchen(title: "Nic teraz nie fermentuje", subtitle: "Policz ciasto i rozpocznij partię.")
                    }
                    PrimaryButton(title: "Otwórz kalkulator", systemImage: "scalemass.fill") {
                        store.selectedTab = .kreator
                    }
                }
            }
            .foregroundStyle(theme.text)
            .padding(16).padding(.bottom, 110)
        }
    }

    private func overview(_ batch: DoughBatch, now: Date) -> some View {
        let forecast = FermentationModel.forecast(batch: batch, now: now)
        let progress = forecast.currentProgress
        let status = FermentationModel.status(for: progress)
        let color: Color = status == .under ? .cyan : (status == .ideal ? .green : .red)
        return VStack(spacing: 16) {
            ZStack {
                Circle().stroke(.white.opacity(0.12), lineWidth: 22)
                Circle().trim(from: 0, to: min(max(progress, 0.01), 1))
                    .stroke(color.gradient, style: StrokeStyle(lineWidth: 22, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack {
                    Text("\(Int((progress * 100).rounded()))%")
                        .font(.system(size: 52, weight: .bold, design: .serif)).monospacedDigit()
                    Text(status.polishName).font(.headline).foregroundStyle(color)
                }
            }
            .frame(width: 220, height: 220).padding(.top, 10)
            VStack(spacing: 2) {
                Text("Okno wypieku").font(.subheadline).foregroundStyle(theme.secondary)
                Text("\(TimeFormat.dayClock.string(from: forecast.readyWindowStart)) – \(TimeFormat.dayClock.string(from: forecast.readyWindowEnd))")
                    .font(.title3.bold())
            }
            Chart {
                RectangleMark(xStart: .value("Od", forecast.readyWindowStart), xEnd: .value("Do", forecast.readyWindowEnd))
                    .foregroundStyle(.green.opacity(0.22))
                ForEach(forecast.points) { point in
                    AreaMark(x: .value("Czas", point.date), y: .value("%", point.progress * 100))
                        .foregroundStyle(LinearGradient(colors: [.orange.opacity(0.6), .purple.opacity(0.05)], startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Czas", point.date), y: .value("%", point.progress * 100))
                        .foregroundStyle(.orange).lineStyle(StrokeStyle(lineWidth: 3))
                }
                RuleMark(x: .value("Teraz", now)).foregroundStyle(.white)
                    .annotation(position: .top) { Text("teraz").font(.caption) }
            }
            .frame(height: 190)
            Text(FermentationModel.estimateNote).font(.caption).foregroundStyle(theme.secondary)
        }
        .padding(16).frame(maxWidth: .infinity).fermentoGlass()
    }

    private func steps(_ batch: DoughBatch) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(batch.steps) { step in
                let current = step.id == batch.currentStep?.id
                HStack(spacing: 12) {
                    Image(systemName: step.isComplete ? "checkmark.circle.fill" : (current ? "circle.inset.filled" : "circle"))
                        .font(.title2).foregroundStyle(step.isComplete ? .green : (current ? theme.ember : theme.secondary))
                    VStack(alignment: .leading) {
                        Text(step.title).font(current ? .title3.bold() : .body)
                        Text(TimeFormat.dayClock.string(from: step.scheduledAt))
                            .font(.subheadline).foregroundStyle(theme.secondary)
                    }
                    Spacer()
                    if current {
                        Button("Zrobione") { store.completeStep(batchID: batch.id, stepID: step.id) }
                            .buttonStyle(.borderedProminent)
                    }
                }
                .padding(.vertical, 9)
            }
        }
        .padding(14).fermentoGlass()
    }

    private var selectedBatch: DoughBatch? {
        if let selectedBatchID {
            return store.batch(id: selectedBatchID)
        }
        return store.urgentBatch
    }
}
