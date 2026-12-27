import Foundation

final class Persistence {
    private let fileURL: URL
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let dir = folder.appendingPathComponent("PizzApp", isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            self.fileURL = dir.appendingPathComponent("store.json")
        }
        encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }

    func load() -> AppBackup? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        guard let data = try? Data(contentsOf: fileURL) else { return nil }
        return try? decoder.decode(AppBackup.self, from: data)
    }

    func save(recipes: [DoughRecipe], batches: [DoughBatch]) {
        let backup = AppBackup(version: 1, exportedAt: Date(), recipes: recipes, batches: batches)
        guard let data = try? encoder.encode(backup) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }

    func exportData(recipes: [DoughRecipe], batches: [DoughBatch]) throws -> Data {
        let backup = AppBackup(version: 1, exportedAt: Date(), recipes: recipes, batches: batches)
        return try encoder.encode(backup)
    }

    func decodeBackup(_ data: Data) throws -> AppBackup {
        try decoder.decode(AppBackup.self, from: data)
    }
}
