import Foundation

struct WidgetBatchSnapshot: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var styleName: String
    var phaseName: String
    var nextAction: String
    var nextActionDate: Date
    var progress: Double
    var readyDate: Date
}

struct WidgetSnapshot: Codable, Hashable {
    var updatedAt: Date
    var batches: [WidgetBatchSnapshot]

    static let empty = WidgetSnapshot(updatedAt: Date(timeIntervalSince1970: 0), batches: [])

    static func load() -> WidgetSnapshot {
        guard let data = AppGroup.defaults.data(forKey: AppGroup.snapshotKey) else {
            return .empty
        }
        return (try? JSONDecoder().decode(WidgetSnapshot.self, from: data)) ?? .empty
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            AppGroup.defaults.set(data, forKey: AppGroup.snapshotKey)
        }
    }
}
