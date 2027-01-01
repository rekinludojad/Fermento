import Foundation

enum KitchenChecklistStore {
    static func key(batchID: UUID, stepID: UUID) -> String {
        "fermento.kitchen.checklist.\(batchID.uuidString).\(stepID.uuidString)"
    }

    static func checkedIDs(batchID: UUID, stepID: UUID, defaults: UserDefaults = .standard) -> Set<String> {
        Set(defaults.stringArray(forKey: key(batchID: batchID, stepID: stepID)) ?? [])
    }

    static func setChecked(_ ids: Set<String>, batchID: UUID, stepID: UUID, defaults: UserDefaults = .standard) {
        defaults.set(Array(ids).sorted(), forKey: key(batchID: batchID, stepID: stepID))
    }

    static func toggle(_ ingredientID: String, batchID: UUID, stepID: UUID, defaults: UserDefaults = .standard) -> Set<String> {
        var ids = checkedIDs(batchID: batchID, stepID: stepID, defaults: defaults)
        if ids.contains(ingredientID) {
            ids.remove(ingredientID)
        } else {
            ids.insert(ingredientID)
        }
        setChecked(ids, batchID: batchID, stepID: stepID, defaults: defaults)
        return ids
    }
}

enum AcademyProgressStore {
    static let key = "fermento.academy.completed"

    static func completed(defaults: UserDefaults = .standard) -> Set<Int> {
        Set(defaults.array(forKey: key) as? [Int] ?? [])
    }

    static func isComplete(_ stageID: Int, defaults: UserDefaults = .standard) -> Bool {
        completed(defaults: defaults).contains(stageID)
    }

    static func toggle(_ stageID: Int, defaults: UserDefaults = .standard) -> Set<Int> {
        var ids = completed(defaults: defaults)
        if ids.contains(stageID) {
            ids.remove(stageID)
        } else {
            ids.insert(stageID)
        }
        defaults.set(Array(ids).sorted(), forKey: key)
        return ids
    }
}
