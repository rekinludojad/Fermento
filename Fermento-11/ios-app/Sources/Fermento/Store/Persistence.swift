import Foundation

final class Persistence {
    private static let io = DispatchQueue(label: "fermento.persistence", qos: .userInitiated)
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let dir = folder.appendingPathComponent("Fermento", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.fileURL = dir.appendingPathComponent("store.json")
        }
        encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }

    func load() -> AppBackup? {
        Self.io.sync {} // poczekaj na zaległy zapis
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? decoder.decode(AppBackup.self, from: data)
    }

    func save(recipes: [DoughRecipe], batches: [DoughBatch], plans: [ProductionPlan] = [], kitchenPresets: [KitchenPreset] = [], activePresetID: UUID? = nil, ovenProfiles: [OvenProfile] = [], activeOvenID: UUID? = nil, mixerCapacityKg: Double = 32) {
        let backup = AppBackup(version: 1, exportedAt: Date(), recipes: recipes, batches: batches, plans: plans, kitchenPresets: kitchenPresets, activePresetID: activePresetID, ovenProfiles: ovenProfiles, activeOvenID: activeOvenID, mixerCapacityKg: mixerCapacityKg)
        guard let data = try? encoder.encode(backup) else { return }
        let url = fileURL
        Self.io.async { try? data.write(to: url, options: [.atomic]) }
    }

    func exportData(recipes: [DoughRecipe], batches: [DoughBatch], plans: [ProductionPlan] = [], kitchenPresets: [KitchenPreset] = [], activePresetID: UUID? = nil, ovenProfiles: [OvenProfile] = [], activeOvenID: UUID? = nil, mixerCapacityKg: Double = 32) throws -> Data {
        let backup = AppBackup(version: 1, exportedAt: Date(), recipes: recipes, batches: batches, plans: plans, kitchenPresets: kitchenPresets, activePresetID: activePresetID, ovenProfiles: ovenProfiles, activeOvenID: activeOvenID, mixerCapacityKg: mixerCapacityKg)
        return try encoder.encode(backup)
    }

    func decodeBackup(_ data: Data) throws -> AppBackup {
        try decoder.decode(AppBackup.self, from: data)
    }
}
