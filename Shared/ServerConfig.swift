import Foundation

enum ServerConfig {
    static let defaultURL: URL = {
        #if DEBUG
        URL(string: "http://localhost:4040")!
        #else
        URL(string: "https://narrator.metaebene.me")!
        #endif
    }()

    private static let apiBasePath = "/api/json"

    static var serverURL: URL {
        SettingsStore.shared.serverURL ?? defaultURL
    }

    static var apiEndpoint: URL {
        serverURL.appendingPathComponent(apiBasePath)
    }

    static var signInEndpoint: URL {
        serverURL.appendingPathComponent("\(apiBasePath)/sign_in")
    }
}
