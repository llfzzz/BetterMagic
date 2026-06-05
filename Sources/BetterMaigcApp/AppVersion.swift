import Foundation

struct AppVersion: Equatable {
    let displayVersion: String

    static var current: AppVersion {
        AppVersion(displayVersion: displayVersion(infoDictionary: Bundle.main.infoDictionary ?? [:]))
    }

    static func displayVersion(infoDictionary: [String: Any]) -> String {
        infoDictionary["CFBundleShortVersionString"] as? String ?? "0.0.0"
    }
}
