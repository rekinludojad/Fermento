import Foundation

enum AppGroup {
    static let identifier = "group.com.rekinludojad.fermento"
    static let snapshotKey = "fermento.widget.snapshot"

    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}
