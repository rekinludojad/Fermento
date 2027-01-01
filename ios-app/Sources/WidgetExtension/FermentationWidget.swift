import WidgetKit
import SwiftUI

struct FermentationEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct FermentationProvider: TimelineProvider {
    func placeholder(in context: Context) -> FermentationEntry {
        FermentationEntry(date: Date(), snapshot: .empty)
    }

    func getSnapshot(in context: Context, completion: @escaping (FermentationEntry) -> Void) {
        completion(FermentationEntry(date: Date(), snapshot: WidgetSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FermentationEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let now = Date()
        var entries: [FermentationEntry] = [FermentationEntry(date: now, snapshot: snapshot)]
        for minute in stride(from: 15, through: 60, by: 15) {
            entries.append(FermentationEntry(date: now.addingTimeInterval(TimeInterval(minute * 60)), snapshot: snapshot))
        }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(15 * 60))))
    }
}

struct FermentationWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "FermentoFermentation", provider: FermentationProvider()) { entry in
            FermentationWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(red: 0.957, green: 0.929, blue: 0.890)
                }
        }
        .configurationDisplayName("Fermentacja Fermento")
        .description("Aktywne partie, faza i następny krok.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

struct FermentationWidgetView: View {
    var entry: FermentationEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        let batches = entry.snapshot.batches
        if batches.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    FermentoIcon(kind: .cornicione, size: 18, tint: Color(red: 0.620, green: 0.255, blue: 0.165))
                    Text("Fermento")
                        .font(.headline)
                }
                Text("Brak aktywnych partii")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        } else if family == .systemSmall, let batch = batches.first {
            small(batch)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    FermentoIcon(kind: .fermentation, size: 14, tint: Color(red: 0.620, green: 0.255, blue: 0.165))
                    Text("Aktywne partie")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(red: 0.620, green: 0.255, blue: 0.165))
                }
                ForEach(batches.prefix(family == .systemLarge ? 4 : 2)) { batch in
                    row(batch)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func small(_ batch: WidgetBatchSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(batch.name)
                .font(.headline)
                .lineLimit(2)
            Text(batch.phaseName)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(batch.nextAction)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Color(red: 0.769, green: 0.361, blue: 0.243))
                .lineLimit(2)
            Text(batch.nextActionDate, style: .timer)
                .font(.title3.monospacedDigit().weight(.semibold))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func row(_ batch: WidgetBatchSnapshot) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(batch.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                Text(batch.nextAction)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
            Text(batch.nextActionDate, style: .timer)
                .font(.caption.monospacedDigit().weight(.semibold))
        }
    }
}
