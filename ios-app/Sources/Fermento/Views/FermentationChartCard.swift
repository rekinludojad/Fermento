import SwiftUI
import Charts

struct FermentationChartCard: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    let batch: DoughBatch

    @State private var selectedDate: Date?
    @State private var lastHapticDate: Date?
    @State private var whatIf = FermentationWhatIf.baseline
    @State private var showWhatIf = false
    @State private var analysisText = ""
    @State private var analysisEngine = ""
    @State private var isAnalyzing = false
    @StateObject private var advisor = LiveDoughAdvisor()

    var body: some View {
        let comparison = FermentationModel.compare(batch: batch, scenario: whatIf)
        let forecast = comparison.baseline
        let inspection = selectedDate.map { FermentationModel.inspect(batch: batch, forecast: whatIf.isActive ? comparison.scenario : forecast, at: $0) }
        let analysis = FermentationModel.analyze(batch: batch, forecast: whatIf.isActive ? comparison.scenario : forecast, scenario: whatIf.isActive ? whatIf : nil)

        VStack(alignment: .leading, spacing: 14) {
            ArtisanCard {
                VStack(alignment: .leading, spacing: 12) {
                    CardHeader(
                        title: "Harmonogram fermentacji",
                        subtitle: "Etapy od mieszania do wypieku, z prognozą dojrzałości.",
                        systemImage: "chart.xyaxis.line",
                        termID: "puntata"
                    )
                    scheduleRibbon
                    chart(forecast: forecast, comparison: comparison)
                    legend
                    milestoneRow(forecast: forecast)
                    if let inspection {
                        inspectionHUD(inspection)
                        NavigationLink {
                            AdvisorView(
                                initialBatchID: batch.id,
                                embedsNavigation: false,
                                initialQuestion: askPrompt(inspection)
                            )
                        } label: {
                            Text("Zapytaj AI o ten moment")
                                .font(.headline)
                                .foregroundStyle(theme.accent)
                        }
                    } else {
                        Text("Przeciągnij palcem po krzywej, żeby zobaczyć godzinę, dojrzałość i fazę.")
                            .font(.caption)
                            .foregroundStyle(theme.secondary)
                    }
                    Text("Szacowane okno gotowości: \(TimeFormat.dayClock.string(from: forecast.readyWindowStart)) – \(TimeFormat.clock.string(from: forecast.readyWindowEnd))")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(theme.text)
                    Text(forecast.note)
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
            }

            whatIfCard(comparison: comparison)
            analysisCard(analysis: analysis)
        }
        .onAppear {
            advisor.refreshAvailability()
            Task { await refreshAnalysis(analysis) }
        }
        .onChange(of: whatIf) { _, _ in
            Task { await refreshAnalysis(FermentationModel.analyze(batch: batch, forecast: FermentationModel.forecast(batch: batch, scenario: whatIf), scenario: whatIf)) }
        }
        .onChange(of: selectedDate) { _, newValue in
            guard let newValue else { return }
            if lastHapticDate == nil || abs(newValue.timeIntervalSince(lastHapticDate!)) >= 20 * 60 {
                Haptics.tap()
                lastHapticDate = newValue
            }
        }
    }

    private var scheduleRibbon: some View {
        let segments = scheduleSegments
        let totalHours = max(batch.readyDate.timeIntervalSince(batch.startedAt) / 3600, 0.1)

        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                Label("Proces", systemImage: "clock")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(theme.accent)
                Spacer()
                Text(TimeFormat.duration(totalHours * 3600))
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(theme.text)
            }

            GeometryReader { geometry in
                HStack(spacing: 3) {
                    ForEach(segments) { segment in
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(segment.color)
                            .frame(width: max(geometry.size.width * segment.fraction, 5), height: 22)
                            .overlay {
                                if segment.fraction > 0.12 {
                                    Text(segment.shortDuration)
                                        .font(.system(size: 9, weight: .bold, design: .rounded).monospacedDigit())
                                        .foregroundStyle(Color.black.opacity(0.82))
                                        .lineLimit(1)
                                }
                            }
                    }
                }
            }
            .frame(height: 22)

            HStack(alignment: .top) {
                timelineEndpoint(date: batch.startedAt, label: "Start")
                Spacer()
                timelineEndpoint(date: batch.readyDate, label: "Wypiek", alignment: .trailing)
            }
        }
        .padding(12)
        .background(theme.background.opacity(0.72), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(theme.cardStroke.opacity(0.72), lineWidth: 1)
        }
    }

    private var scheduleSegments: [FermentationScheduleSegment] {
        let steps = batch.steps.sorted { $0.scheduledAt < $1.scheduledAt }
        let dates = [batch.startedAt] + steps.map(\.scheduledAt) + [batch.readyDate]
        let raw = zip(dates, dates.dropFirst()).enumerated().compactMap { item -> FermentationScheduleSegment? in
            let index = item.offset
            let pair = item.element
            let hours = max(pair.1.timeIntervalSince(pair.0) / 3600, 0.08)
            let step = steps.last(where: { $0.scheduledAt <= pair.0.addingTimeInterval(60) }) ?? steps.first
            let color = scheduleColor(for: step?.kind)
            return FermentationScheduleSegment(
                id: index,
                hours: hours,
                fraction: 0,
                shortDuration: TimeFormat.duration(hours * 3600),
                color: color
            )
        }
        let sum = max(raw.reduce(0) { $0 + $1.hours }, 0.1)
        return raw.map { segment in
            FermentationScheduleSegment(
                id: segment.id,
                hours: segment.hours,
                fraction: segment.hours / sum,
                shortDuration: segment.shortDuration,
                color: segment.color
            )
        }
    }

    private func scheduleColor(for kind: GuideStepKind?) -> Color {
        guard let kind else { return Color(red: 0.12, green: 0.67, blue: 0.39) }
        switch kind {
        case .mixPreferment, .prefermentRest, .autolyse:
            return Color(red: 0.60, green: 0.34, blue: 0.66)
        case .addLeaven, .addSalt, .addOil, .fold, .balling:
            return theme.accent
        case .fridgeIn, .temper, .bulkRest:
            return theme.ember
        case .bake:
            return Color(red: 0.12, green: 0.67, blue: 0.39)
        }
    }

    private func timelineEndpoint(date: Date, label: String, alignment: HorizontalAlignment = .leading) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(TimeFormat.clock.string(from: date))
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(theme.text)
            Text("\(TimeFormat.dayClock.string(from: date).components(separatedBy: ",").first ?? "") · \(label)")
                .font(.caption2)
                .foregroundStyle(theme.secondary)
        }
    }

    private func chart(forecast: FermentationForecast, comparison: WhatIfComparison) -> some View {
        Chart {
            RectangleMark(
                xStart: .value("Od", forecast.readyWindowStart),
                xEnd: .value("Do", forecast.readyWindowEnd)
            )
            .foregroundStyle(theme.olive.opacity(0.16))
            .annotation(position: .top, alignment: .leading) {
                Text("Okno idealne")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(theme.olive)
            }

            ForEach(forecast.points.filter { $0.kind == .recorded }) { point in
                LineMark(
                    x: .value("Czas", point.date),
                    y: .value("Postęp", point.progress * 100),
                    series: .value("Seria", "Pomiary")
                )
                .foregroundStyle(theme.text)
                .lineStyle(StrokeStyle(lineWidth: 3))
                .interpolationMethod(.catmullRom)
            }
            ForEach(forecast.points.filter { $0.kind == .forecast }) { point in
                LineMark(
                    x: .value("Czas", point.date),
                    y: .value("Postęp", point.progress * 100),
                    series: .value("Seria", "Prognoza")
                )
                .foregroundStyle(theme.accent)
                .lineStyle(StrokeStyle(lineWidth: 2.5, dash: [6, 4]))
                .interpolationMethod(.catmullRom)
            }
            if whatIf.isActive {
                ForEach(comparison.scenario.points.filter { $0.kind == .forecast }) { point in
                    LineMark(
                        x: .value("Czas", point.date),
                        y: .value("Postęp", point.progress * 100),
                        series: .value("Seria", "Co jeśli")
                    )
                    .foregroundStyle(theme.ember)
                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [2, 3]))
                    .interpolationMethod(.catmullRom)
                }
            }
            ForEach(FermentationModel.milestones(batch: batch, forecast: forecast)) { mark in
                PointMark(
                    x: .value("Czas", mark.date),
                    y: .value("Postęp", mark.progress * 100)
                )
                .symbolSize(70)
                .foregroundStyle(theme.ember)
            }
            if let selectedDate {
                RuleMark(x: .value("Wybór", selectedDate))
                    .foregroundStyle(theme.text.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
            }
            RuleMark(y: .value("Gotowe", 100))
                .foregroundStyle(theme.secondary.opacity(0.45))
                .lineStyle(StrokeStyle(dash: [3, 3]))
        }
        .chartYScale(domain: 0...130)
        .chartXScale(domain: chartStart...chartEnd(forecast: forecast))
        .chartYAxis {
            AxisMarks(position: .leading)
        }
        .chartXAxis {
            let hours = batch.recipe.targetFermentationHours
            let strideHours = hours >= 96 ? 24 : (hours >= 36 ? 12 : 4)
            AxisMarks(values: .stride(by: .hour, count: strideHours)) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel {
                    if let date = value.as(Date.self) {
                        if hours >= 96 {
                            Text(FermentationDuration.dayLabel(for: date, start: batch.startedAt))
                        } else {
                            Text(TimeFormat.clock.string(from: date))
                        }
                    }
                }
            }
        }
        .chartXSelection(value: $selectedDate)
        .chartOverlay { proxy in
            GeometryReader { geo in
                Rectangle()
                    .fill(.clear)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                guard let plotFrame = proxy.plotFrame else { return }
                                let origin = geo[plotFrame].origin
                                let x = value.location.x - origin.x
                                if let date: Date = proxy.value(atX: x) {
                                    selectedDate = date
                                }
                            }
                    )
                if let selectedDate, let inspectionX = proxy.position(forX: selectedDate), let plotFrame = proxy.plotFrame {
                    let plot = geo[plotFrame]
                    inspectionCallout(at: inspectionX, plot: plot)
                }
            }
        }
        .frame(height: 260)
        .onTapGesture { location in
            _ = location
        }
    }

    private var chartStart: Date {
        batch.startedAt
    }

    private func chartEnd(forecast: FermentationForecast) -> Date {
        max(batch.readyDate.addingTimeInterval(6 * 3600), forecast.readyWindowEnd)
    }

    private func inspectionCallout(at x: CGFloat, plot: CGRect) -> some View {
        let clamped = min(max(x, 36), plot.width - 36)
        return Circle()
            .fill(theme.ember)
            .frame(width: 10, height: 10)
            .position(x: plot.origin.x + clamped, y: plot.origin.y + 8)
    }

    private func milestoneRow(forecast: FermentationForecast) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FermentationModel.milestones(batch: batch, forecast: forecast)) { mark in
                    Button {
                        selectedDate = mark.date
                        Haptics.tap()
                    } label: {
                        Text(mark.title)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(theme.background.opacity(0.55), in: Capsule())
                            .foregroundStyle(theme.text)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .dismissesKeyboardInteractively()
    }

    private var legend: some View {
        HStack(spacing: 12) {
            legendDot(theme.text, "Pomiary")
            legendDot(theme.accent, "Prognoza")
            legendDot(theme.olive, "Okno idealne")
            if whatIf.isActive {
                legendDot(theme.ember, "Co jeśli?")
            }
            Spacer()
        }
        .font(.caption)
    }

    private func inspectionHUD(_ inspection: FermentationInspection) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(TimeFormat.full.string(from: inspection.date))
                .font(.headline)
                .foregroundStyle(theme.text)
            HStack {
                hudMetric("Dojrzałość", "\(Int((inspection.progress * 100).rounded()))%")
                hudMetric("Faza", inspection.phase)
            }
            HStack {
                hudMetric("Ciasto", PolishFormat.celsius(inspection.doughC))
                hudMetric("Otoczenie", PolishFormat.celsius(inspection.ambientC))
            }
            Text(inspection.status.polishName.capitalized)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(statusColor(inspection.status))
        }
        .padding(12)
        .background(theme.background.opacity(0.55), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func hudMetric(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(theme.secondary)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(theme.text)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func whatIfCard(comparison: WhatIfComparison) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                Button {
                    withAnimation { showWhatIf.toggle() }
                    Haptics.tap()
                } label: {
                    HStack {
                        SectionLabel(text: "Co jeśli?")
                        Spacer()
                        Image(systemName: showWhatIf ? "chevron.up" : "chevron.down")
                            .foregroundStyle(theme.secondary)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showWhatIf ? "Zwiń scenariusz Co jeśli" : "Rozwiń scenariusz Co jeśli")

                if showWhatIf {
                    sliderRow("Lodówka", value: $whatIf.fridgeC, range: 2...8, suffix: "°C")
                    sliderRow("Kuchnia", value: $whatIf.kitchenC, range: 18...28, suffix: "°C")
                    sliderRow("Wypiek", value: $whatIf.bakeShiftHours, range: -6...6, suffix: " h")
                    Text(deltaCopy(comparison))
                        .font(.subheadline)
                        .foregroundStyle(theme.text)
                    if whatIf.isActive {
                        PrimaryButton(title: "Zastosuj do planu", systemImage: "checkmark.circle") {
                            store.applyRescue(batchID: batch.id, shiftHours: comparison.peakDeltaHours)
                            whatIf = .baseline
                        }
                    }
                } else {
                    Text("Zmień temperaturę lodówki, kuchni albo godzinę wypieku i porównaj drugą krzywą.")
                        .font(.caption)
                        .foregroundStyle(theme.secondary)
                }
            }
        }
    }

    private func analysisCard(analysis: FermentationCurveAnalysis) -> some View {
        ArtisanCard {
            VStack(alignment: .leading, spacing: 8) {
                SectionLabel(text: "Analiza AI krzywej")
                Text(analysisEngine.isEmpty ? advisor.availability.polishLabel : analysisEngine)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                if isAnalyzing && analysisText.isEmpty {
                    Text("Czytam krzywą fermentacji…")
                        .foregroundStyle(theme.secondary)
                } else {
                    Text(analysisText.isEmpty ? analysis.recommendation : analysisText)
                        .foregroundStyle(theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text(analysis.summary)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
                if let warning = analysis.flourWarning {
                    Text(warning)
                        .font(.caption)
                        .foregroundStyle(theme.ember)
                }
            }
        }
    }

    private func sliderRow(_ title: String, value: Binding<Double>, range: ClosedRange<Double>, suffix: String) -> some View {
        EditableSliderRow(
            title: title,
            value: value,
            range: range,
            step: suffix.contains("h") ? 0.5 : 1,
            unit: suffix.trimmingCharacters(in: .whitespaces),
            digits: suffix.contains("h") ? 1 : 0
        )
    }

    private func deltaCopy(_ comparison: WhatIfComparison) -> String {
        if !whatIf.isActive {
            return "Porównanie jest wyłączone. Rusz suwak, żeby zobaczyć drugą krzywą."
        }
        let peak = comparison.peakDeltaHours
        if abs(peak) < 0.15 {
            return "Szczyt zostaje w tym samym oknie."
        }
        if peak > 0 {
            return "Szczyt przesuwa się później o \(PolishFormat.decimal(peak, digits: 1)) h."
        }
        return "Szczyt przesuwa się wcześniej o \(PolishFormat.decimal(abs(peak), digits: 1)) h."
    }

    private func askPrompt(_ inspection: FermentationInspection) -> String {
        "Oceń ten moment krzywej: \(TimeFormat.full.string(from: inspection.date)), dojrzałość \(Int((inspection.progress * 100).rounded()))%, faza \(inspection.phase), ciasto \(PolishFormat.celsius(inspection.doughC)), otoczenie \(PolishFormat.celsius(inspection.ambientC)), status \(inspection.status.polishName). Co mam zrobić teraz?"
    }

    private func refreshAnalysis(_ analysis: FermentationCurveAnalysis) async {
        isAnalyzing = true
        let context = AdvisorContextBuilder.context(for: batch)
        let reply = await advisor.analyzeCurve(analysis: analysis, context: context)
        analysisText = reply.text
        analysisEngine = reply.engine == .foundationModels ? "Apple Intelligence na urządzeniu" : advisor.availability.polishLabel
        isAnalyzing = false
    }

    private func statusColor(_ status: FermentationStatus) -> Color {
        switch status {
        case .under: return theme.ember
        case .ideal: return theme.olive
        case .over: return theme.accent
        }
    }

    private func legendDot(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).foregroundStyle(theme.secondary)
        }
    }
}

private struct FermentationScheduleSegment: Identifiable {
    var id: Int
    var hours: Double
    var fraction: Double
    var shortDuration: String
    var color: Color
}
