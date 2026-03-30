import Foundation

enum BookmarkServiceError: Error, LocalizedError, Equatable {
    case notAuthenticated
    case unauthorized
    case requestFailed(statusCode: Int)
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .notAuthenticated:
            "Not signed in. Please sign in via the Narrator app."
        case .unauthorized:
            "Session expired. Please sign in again via the Narrator app."
        case .requestFailed(let statusCode):
            "Server returned status \(statusCode)"
        case .networkError(let error):
            error.localizedDescription
        }
    }

    static func == (lhs: BookmarkServiceError, rhs: BookmarkServiceError) -> Bool {
        switch (lhs, rhs) {
        case (.notAuthenticated, .notAuthenticated): true
        case (.unauthorized, .unauthorized): true
        case (.requestFailed(let a), .requestFailed(let b)): a == b
        case (.networkError, .networkError): true
        default: false
        }
    }
}

enum BookmarkService {
    static func send(url: String, title: String?, description: String?) async throws {
        guard let token = AuthService.currentToken else {
            throw BookmarkServiceError.notAuthenticated
        }

        let endpoint = ServerConfig.apiEndpoint
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/vnd.api+json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/vnd.api+json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let body = JSONAPICreateBookmarkRequest(
            url: url,
            title: title?.isEmpty == true ? nil : title,
            description: description?.isEmpty == true ? nil : description
        )
        request.httpBody = try JSONEncoder().encode(body)

        let (_, response): (Data, URLResponse)
        do {
            (_, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw BookmarkServiceError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw BookmarkServiceError.networkError(URLError(.badServerResponse))
        }

        if httpResponse.statusCode == 401 {
            throw BookmarkServiceError.unauthorized
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw BookmarkServiceError.requestFailed(statusCode: httpResponse.statusCode)
        }
    }

    static func fetchBookmarks() async throws -> [Bookmark] {
        guard let token = AuthService.currentToken else {
            throw BookmarkServiceError.notAuthenticated
        }

        let endpoint = ServerConfig.apiEndpoint
        var request = URLRequest(url: endpoint)
        request.httpMethod = "GET"
        request.setValue("application/vnd.api+json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw BookmarkServiceError.networkError(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw BookmarkServiceError.networkError(URLError(.badServerResponse))
        }

        if httpResponse.statusCode == 401 {
            throw BookmarkServiceError.unauthorized
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw BookmarkServiceError.requestFailed(statusCode: httpResponse.statusCode)
        }

        let document = try JSONDecoder().decode(JSONAPIListDocument<JSONAPIResource>.self, from: data)
        return document.data.map(\.toBookmark)
    }
}
