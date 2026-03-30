import Foundation

// MARK: - Domain Models

struct Bookmark: Identifiable, Sendable {
    let id: String
    let url: String
    let title: String?
    let description: String?
}

struct User: Sendable {
    let id: String
    let email: String
    let nickname: String?

    var displayName: String {
        nickname ?? email
    }
}

// MARK: - JSON:API Response Envelopes

struct JSONAPIDocument<T: Decodable & Sendable>: Decodable, Sendable {
    let data: T
    let meta: [String: JSONValue]?
}

struct JSONAPIListDocument<T: Decodable & Sendable>: Decodable, Sendable {
    let data: [T]
    let meta: [String: JSONValue]?
}

// MARK: - JSON:API Resource Objects

struct JSONAPIResource: Decodable, Sendable {
    let type: String
    let id: String
    let attributes: BookmarkAttributes

    struct BookmarkAttributes: Decodable, Sendable {
        let url: String
        let title: String?
        let description: String?
    }

    var toBookmark: Bookmark {
        Bookmark(id: id, url: attributes.url, title: attributes.title, description: attributes.description)
    }
}

struct JSONAPIUserResource: Decodable, Sendable {
    let type: String
    let id: String
    let attributes: UserAttributes

    struct UserAttributes: Decodable, Sendable {
        let email: String
        let nickname: String?
    }

    var toUser: User {
        User(id: id, email: attributes.email, nickname: attributes.nickname)
    }
}

// MARK: - JSON:API Request Bodies

struct JSONAPICreateBookmarkRequest: Encodable {
    let data: ResourceData

    struct ResourceData: Encodable {
        let type = "bookmark"
        let attributes: Attributes
    }

    struct Attributes: Encodable {
        let url: String
        let title: String?
        let description: String?
    }

    init(url: String, title: String?, description: String?) {
        data = ResourceData(
            attributes: Attributes(url: url, title: title, description: description)
        )
    }
}

struct JSONAPISignInRequest: Encodable {
    let data: ResourceData

    struct ResourceData: Encodable {
        let type = "user"
        let attributes: Attributes
    }

    struct Attributes: Encodable {
        let email: String
        let password: String
    }

    init(email: String, password: String) {
        data = ResourceData(
            attributes: Attributes(email: email, password: password)
        )
    }
}

// MARK: - Flexible JSON Value (for parsing meta)

enum JSONValue: Decodable, Sendable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case object([String: JSONValue])
    case array([JSONValue])
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(String.self) {
            self = .string(value)
        } else if let value = try? container.decode(Int.self) {
            self = .int(value)
        } else if let value = try? container.decode(Double.self) {
            self = .double(value)
        } else if let value = try? container.decode(Bool.self) {
            self = .bool(value)
        } else if let value = try? container.decode([String: JSONValue].self) {
            self = .object(value)
        } else if let value = try? container.decode([JSONValue].self) {
            self = .array(value)
        } else if container.decodeNil() {
            self = .null
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported JSON value")
        }
    }

    var stringValue: String? {
        if case .string(let value) = self { return value }
        return nil
    }
}
