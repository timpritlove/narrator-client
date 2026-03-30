import Foundation

final class SettingsStore: @unchecked Sendable {
    static let shared = SettingsStore()

    private nonisolated(unsafe) let defaults: UserDefaults?

    private init() {
        defaults = UserDefaults(suiteName: "group.com.timpritlove.NarratorClient")
    }

    var serverURL: URL? {
        get { defaults?.url(forKey: "serverURL") }
        set { defaults?.set(newValue, forKey: "serverURL") }
    }

    var userDisplayName: String? {
        get { defaults?.string(forKey: "userDisplayName") }
        set { defaults?.set(newValue, forKey: "userDisplayName") }
    }
}
