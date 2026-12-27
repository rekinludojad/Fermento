import SwiftUI
import Charts

struct FermentationChartCard: View {
    @Environment(\.pizzTheme) private var theme
    let batch: DoughBatch

    var body: some View {
        let forecast = FermentationModel.forecast(batch: batch)
        ArtisanCard {
            VStack(alignment: .leading, spacing: 12) {
                SectionLabel(text: "Krzywa fermentacji")
                Chart {
                    ForEach(forecast.points.filter { $0.kind == .recorded }) { point in
                        LineMark(
                            x: .value("Czas", point.date),
                            y: .value("Postęp", point.progress * 100)
                        )
                        .foregroundStyle(theme.olive)
                        .interpolationMethod(.catmullRom)
                        PointMark(
                            x: .value("Czas", point.date),
                            y: .value("Postęp", point.progress * 100)
                        )
                        .foregroundStyle(theme.olive)
                    }
                    ForEach(forecast.points.filter { $0.kind == .forecast }) { point in
                        LineMark(
                            x: .value("Czas", point.date),
                            y: .value("Postęp", point.progress * 100)
                        )
                        .foregroundStyle(theme.accent.opacity(0.85))
                        .lineStyle(StrokeStyle(lineWidth: 2, dash: [5, 4]))
                        .interpolationMethod(.catmullRom)
                    }
                    RectangleMark(
                        xStart: .value("Od", forecast.readyWindowStart),
                        xEnd: .value("Do", forecast.readyWindowEnd)
                    )
                    .foregroundStyle(theme.accent.opacity(0.12))
                    RuleMark(y: .value("Gotowe", 100))
                        .foregroundStyle(theme.secondary.opacity(0.5))
                        .lineStyle(StrokeStyle(dash: [3, 3]))
                }
                .chartYScale(domain: 0...130)
                .chartYAxis {
                    AxisMarks(position: .leading)
                }
                .frame(height: 220)

                HStack {
                    legendDot(theme.olive, "Pomiary")
                    legendDot(theme.accent, "Prognoza")
                    Spacer()
                }
                .font(.caption)

                Text("Szacowane okno gotowości: \(TimeFormat.dayClock.string(from: forecast.readyWindowStart)) – \(TimeFormat.clock.string(from: forecast.readyWindowEnd))")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.text)
                Text(forecast.note)
                    .font(.caption)
                    .foregroundStyle(theme.secondary)
            }
        }
    }

    private func legendDot(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label).foregroundStyle(theme.secondary)
        }
    }
}
