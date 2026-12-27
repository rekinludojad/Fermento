import Foundation

enum AppGroup {
    static let identifier = "group.com.rekinludojad.pizzapp"
    static let snapshotKey = "pizzapp.widget.snapshot"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}
