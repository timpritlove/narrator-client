import Foundation

enum AuthError: Error, LocalizedError {
    case invalidServerURL
    case invalidCredentials
    case tokenNotFound
    case networkError(Error)
    case serverError(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .invalidServerURL:
            "Invalid server URL"
        case .invalidCredentials:
            "Invalid email or password"
        case .tokenNotFound:
            "Authentication token not found in response"
        case .networkError(let error):
            error.localizedDescription
        case .serverError(let statusCode):
            "Server returned status \(statusCode)"
        }
    }
}

enum AuthService {
    private static let tokenKey = "narrator_jwt"

    static var isAuthenticated: Bool {
        KeychainHelper.read(key: tokenKey) != nil
    }

    static var currentToken: String? {
        guard let data = KeychainHelper.read(key: tokenKey) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func signIn(serverURL: URL, email: String, password: String) async throws -> User {
        SettingsStore.shared.serverURL = serverURL
        let signInURL = ServerConfig.signInEndpoint
        var request = URLRequest(url: signInURL)
        request.httpMethod = "POST"
        request.setValue("application/vnd.api+json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/vnd.api+json", forHTTPHeaderField: "Accept")

        let body = JSONAPISignInRequest(email: email, password: password)
        request.httpBody = try JSONEncoder().encode(body)

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw AuthError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.networkError(URLError(.badServerResponse))
        }

        if httpResponse.statusCode == 401 {
            throw AuthError.invalidCredentials
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw AuthError.serverError(statusCode: httpResponse.statusCode)
        }

        let document = try JSONDecoder().decode(JSONAPIDocument<JSONAPIUserResource>.self, from: data)
        let user = document.data.toUser

        guard let token = document.meta?["token"]?.stringValue else {
            throw AuthError.tokenNotFound
        }

        guard let tokenData = token.data(using: .utf8) else {
            throw AuthError.tokenNotFound
        }
        try KeychainHelper.save(key: tokenKey, data: tokenData)

        SettingsStore.shared.serverURL = serverURL
        SettingsStore.shared.userDisplayName = user.displayName

        return user
    }

    static func signOut() {
        KeychainHelper.delete(key: tokenKey)
        SettingsStore.shared.userDisplayName = nil
    }
}
