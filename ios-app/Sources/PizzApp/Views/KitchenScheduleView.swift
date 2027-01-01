import SwiftUI

struct KitchenTask: Identifiable, Hashable {
    var id: String
    var batchID: UUID
    var batchName: String
    var title: String
    var kind: GuideStepKind
    var date: Date
}

enum KitchenTimeline {
    static func groups(tasks: [KitchenTask], now: Date, calendar: Calendar = .current) -> [(title: String, tasks: [KitchenTask])] {
        let start = calendar.startOfDay(for: now)
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.dateFormat = "EEEE d MMM"
        var result: [(String, [KitchenTask])] = []
        let overdue = tasks.filter { $0.date < start }
        if !overdue.isEmpty {
            result.append(("Zaległe", overdue))
        }
        for offset in 0..<7 {
            guard let from = calendar.date(byAdding: .day, value: offset, to: start),
                  let to = calendar.date(byAdding: .day, value: offset + 1, to: start) else { continue }
            let items = tasks.filter { $0.date >= from && $0.date < to }
            guard !items.isEmpty else { continue }
            let title: String
            switch offset {
            case 0: title = "Dziś"
            case 1: title = "Jutro"
            case 2: title = "Pojutrze"
            default: title = formatter.string(from: from).capitalized
            }
            result.append((title, items))
        }
        if let horizon = calendar.date(byAdding: .day, value: 7, to: start) {
            let later = tasks.filter { $0.date >= horizon }
            if !later.isEmpty {
                result.append(("Później", later))
            }
        }
        return result
    }
}

struct KitchenScheduleView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.pizzTheme) private var theme
    var showsNavigationTitle: Bool = true
    @State private var showStart = false

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    Text("Harmonogram kuchni: wszystkie aktywne partie na jednej osi, dzień po dniu, aż do 7 dni.")
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)

                    if grouped.isEmpty {
                        ArtisanCard {
                            VStack(alignment: .leading, spacing: 12) {
                                EmptyKitchen(
                                    title: "Brak zadań",
                                    subtitle: store.recipes.isEmpty
                                        ? "Utwórz pierwszą recepturę, a potem uruchom partię."
                                        : "Uruchom partię, a jej kroki pojawią się tu na osi czasu."
                                )
                                Button {
                                    if store.recipes.isEmpty {
                                        store.selectedTab = .kreator
                                    } else {
                                        showStart = true
                                    }
                                } label: {
                                    Label(store.recipes.isEmpty ? "Otwórz Kreator" : "Uruchom partię", systemImage: store.recipes.isEmpty ? "slider.horizontal.3" : "play.fill")
                                        .font(.subheadline.weight(.semibold))
                                }
                                .foregroundStyle(theme.accent)
                            }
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
                .padding(.bottom, 128)
            }
            .dismissesKeyboardInteractively()
        }
        .modifier(ScheduleTitleModifier(enabled: showsNavigationTitle))
        .sheet(isPresented: $showStart) {
            StartBatchSheet()
        }
        .kitchenKeyboard()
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
        KitchenTimeline.groups(tasks: tasks, now: Date())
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

private struct ScheduleTitleModifier: ViewModifier {
    let enabled: Bool

    func body(content: Content) -> some View {
        if enabled {
            content
                .navigationTitle("Harmonogram kuchni")
                .navigationBarTitleDisplayMode(.inline)
        } else {
            content
        }
    }
}
