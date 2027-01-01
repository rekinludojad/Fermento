import Foundation
import SwiftData

@Model
final class CustomFlourEntity {
    @Attribute(.unique) var id: String
    var name: String
    var mill: String
    var strengthW: Double
    var proteinPercent: Double
    var plRatio: Double?
    var pricePerKgPLN: Double?
    var notes: String
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        name: String,
        mill: String,
        strengthW: Double,
        proteinPercent: Double,
        plRatio: Double? = nil,
        pricePerKgPLN: Double? = nil,
        notes: String = "",
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.mill = mill
        self.strengthW = strengthW
        self.proteinPercent = proteinPercent
        self.plRatio = plRatio
        self.pricePerKgPLN = pricePerKgPLN
        self.notes = notes
        self.createdAt = createdAt
    }

    var asRecord: FlourRecord {
        FlourRecord(
            id: "custom-\(id)",
            name: name,
            mill: mill,
            country: "Własne",
            typeLabel: "własna",
            strengthW: strengthW,
            proteinPercent: proteinPercent,
            hydrationMin: 58,
            hydrationMax: 70,
            fermentHoursMin: 8,
            fermentHoursMax: 72,
            tips: notes.isEmpty ? "Własna mąka zapisana w Fermento." : notes,
            pricePerKgPLN: pricePerKgPLN,
            isCustom: true,
            plRatio: plRatio
        )
    }
}

@MainActor
final class CustomFlourStore: ObservableObject {
    @Published var flours: [FlourRecord] = []
    private let container: ModelContainer

    init() {
        let schema = Schema([CustomFlourEntity.self])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        container = (try? ModelContainer(for: schema, configurations: [config]))
            ?? (try! ModelContainer(for: schema, configurations: [ModelConfiguration(isStoredInMemoryOnly: true)]))
        reload()
    }

    func reload() {
        let context = container.mainContext
        let descriptor = FetchDescriptor<CustomFlourEntity>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        let entities = (try? context.fetch(descriptor)) ?? []
        flours = entities.map(\.asRecord)
    }

    func save(
        id: String? = nil,
        name: String,
        mill: String,
        strengthW: Double,
        proteinPercent: Double,
        plRatio: Double?,
        pricePerKgPLN: Double?,
        notes: String
    ) {
        let context = container.mainContext
        if let id, let existing = ((try? context.fetch(FetchDescriptor<CustomFlourEntity>())) ?? []).first(where: { $0.id == id || "custom-\($0.id)" == id }) {
            existing.name = name
            existing.mill = mill
            existing.strengthW = strengthW
            existing.proteinPercent = proteinPercent
            existing.plRatio = plRatio
            existing.pricePerKgPLN = pricePerKgPLN
            existing.notes = notes
        } else {
            context.insert(
                CustomFlourEntity(
                    name: name,
                    mill: mill,
                    strengthW: strengthW,
                    proteinPercent: proteinPercent,
                    plRatio: plRatio,
                    pricePerKgPLN: pricePerKgPLN,
                    notes: notes
                )
            )
        }
        try? context.save()
        reload()
    }

    func delete(_ flour: FlourRecord) {
        let raw = flour.id.replacingOccurrences(of: "custom-", with: "")
        let context = container.mainContext
        let entities = (try? context.fetch(FetchDescriptor<CustomFlourEntity>())) ?? []
        if let match = entities.first(where: { $0.id == raw }) {
            context.delete(match)
            try? context.save()
        }
        reload()
    }
}
