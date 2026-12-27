import SwiftUI

struct KitchenTask: Identifiable, Hashable {
    var id: String
    var batchID: UUID
    var batchName: String
    var title: String
    var kind: GuideStepKind
    var date: Date
}

struct KitchenScheduleView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("Wszystkie aktywne partie na jednej osi: dziś, jutro i pojutrze.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)

                    if grouped.isEmpty {
                        ArtisanCard {
                            EmptyKitchen(title: "Brak zadań", subtitle: "Uruchom partie, a tu pojawi się wspólny harmonogram kuchni.")
                        }
                    }

                    ForEach(grouped, id: \.title) { group in
                        VStack(alignment: .leading, spacing: 10) {
                            SectionLabel(text: group.title)
                            ForEach(group.tasks) { task in
                                NavigationLink(value: task.batchID) {
                                    ArtisanCard {
                                        HStack(alignment: .top, spacing: 14) {
                                            VStack(spacing: 4) {
                                                Text(TimeFormat.clock.string(from: task.date))
                                                    .font(.title3.weight(.semibold).monospacedDigit())
                                                    .foregroundStyle(highlight(task.kind) ? theme.accent : theme.text)
                                                Circle()
                                                    .fill(highlight(task.kind) ? theme.accent : theme.olive)
                                                    .frame(width: 8, height: 8)
                                            }
                                            .frame(width: 64)
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(task.batchName)
                                                    .font(.caption.weight(.semibold))
                                                    .foregroundStyle(theme.secondary)
                                                Text(task.title)
                                                    .font(.headline)
                                                    .foregroundStyle(theme.text)
                                            }
                                            Spacer()
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 96)
            }
        }
        .navigationTitle("Harmonogram kuchni")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: UUID.self) { id in
            BatchDetailView(batchID: id)
        }
    }

    private var tasks: [KitchenTask] {
        store.activeBatches.flatMap { batch in
            batch.steps.filter { !$0.isComplete }.map { step in
                KitchenTask(
                    id: "\(batch.id.uuidString)-\(step.id.uuidString)",
                    batchID: batch.id,
                    batchName: batch.name,
                    title: step.title,
                    kind: step.kind,
                    date: step.scheduledAt
                )
            }
        }
        .sorted { $0.date < $1.date }
    }

    private var grouped: [(title: String, tasks: [KitchenTask])] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date())
        let buckets: [(String, Date, Date)] = [
            ("Dziś", start, calendar.date(byAdding: .day, value: 1, to: start)!),
            ("Jutro", calendar.date(byAdding: .day, value: 1, to: start)!, calendar.date(byAdding: .day, value: 2, to: start)!),
            ("Pojutrze", calendar.date(byAdding: .day, value: 2, to: start)!, calendar.date(byAdding: .day, value: 3, to: start)!)
        ]
        var result: [(String, [KitchenTask])] = buckets.compactMap { title, from, to in
            let items = tasks.filter { $0.date >= from && $0.date < to }
            return items.isEmpty ? nil : (title, items)
        }
        let later = tasks.filter { $0.date >= calendar.date(byAdding: .day, value: 3, to: start)! }
        if !later.isEmpty {
            result.append(("Później", later))
        }
        let overdue = tasks.filter { $0.date < start }
        if !overdue.isEmpty {
            result.insert(("Zaległe", overdue), at: 0)
        }
        return result
    }

    private func highlight(_ kind: GuideStepKind) -> Bool {
        switch kind {
        case .addLeaven, .addSalt, .addOil, .fridgeIn, .balling, .temper, .mixPreferment:
            return true
        default:
            return false
        }
    }
}
