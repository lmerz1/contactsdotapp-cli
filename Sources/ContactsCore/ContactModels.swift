import Foundation

public struct ContactID: Hashable, Codable, Sendable, ExpressibleByStringLiteral, CustomStringConvertible {
    public let value: String

    public init(_ value: String) {
        self.value = value
    }

    public init(stringLiteral value: StringLiteralType) {
        self.value = value
    }

    public var description: String {
        value
    }
}

public enum ContactAuthorizationStatus: String, Codable, Sendable {
    case notDetermined
    case restricted
    case denied
    case authorized
    case unknown
}

public struct ContactQuery: Hashable, Codable, Sendable {
    public var text: String?
    public var limit: Int?
    public var sortBy: ContactSortField

    public init(text: String? = nil, limit: Int? = nil, sortBy: ContactSortField = .displayName) {
        self.text = text?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == true ? nil : text
        self.limit = limit
        self.sortBy = sortBy
    }
}

public enum ContactSortField: String, Codable, CaseIterable, Sendable {
    case displayName
    case givenName
    case familyName
    case organization
    case email
}

public struct ContactLabeledValue: Hashable, Codable, Sendable {
    public var label: String?
    public var value: String

    public init(label: String? = nil, value: String) {
        self.label = label
        self.value = value
    }
}

public enum ContactField: Hashable, Codable, Sendable {
    case email(ContactLabeledValue)
    case phone(ContactLabeledValue)
    case url(ContactLabeledValue)
    case address(ContactLabeledValue)
    case socialProfile(ContactLabeledValue)
    case instantMessage(ContactLabeledValue)
    case relatedName(ContactLabeledValue)
    case date(ContactLabeledValue)
    case note(String)
    case organization(String)
    case jobTitle(String)
    case department(String)
    case nickname(String)
    case birthday(String)
    case displayName(String)
}

public struct ContactSummary: Hashable, Codable, Sendable {
    public var id: ContactID
    public var displayName: String
    public var givenName: String?
    public var familyName: String?
    public var primaryEmail: String?
    public var primaryPhone: String?
    public var organization: String?
    public var groupNames: [String]
    public var sortKey: String

    public init(
        id: ContactID,
        displayName: String,
        givenName: String? = nil,
        familyName: String? = nil,
        primaryEmail: String? = nil,
        primaryPhone: String? = nil,
        organization: String? = nil,
        groupNames: [String] = [],
        sortKey: String? = nil
    ) {
        self.id = id
        self.displayName = displayName
        self.givenName = givenName
        self.familyName = familyName
        self.primaryEmail = primaryEmail
        self.primaryPhone = primaryPhone
        self.organization = organization
        self.groupNames = groupNames
        self.sortKey = sortKey ?? displayName.lowercased()
    }
}

public struct ContactDetail: Hashable, Codable, Sendable {
    public var summary: ContactSummary
    public var fields: [ContactField]

    public init(summary: ContactSummary, fields: [ContactField]) {
        self.summary = summary
        self.fields = fields
    }

    public var id: ContactID {
        summary.id
    }

    public var displayName: String {
        summary.displayName
    }

    public var primaryEmail: String? {
        summary.primaryEmail
    }

    public var givenName: String? {
        summary.givenName
    }

    public var familyName: String? {
        summary.familyName
    }

    public var primaryPhone: String? {
        summary.primaryPhone
    }

    public var organization: String? {
        summary.organization
    }

    public var groupNames: [String] {
        summary.groupNames
    }
}

public enum ContactError: Error, LocalizedError, Sendable {
    case authorizationDenied
    case authorizationRestricted
    case authorizationNotDetermined
    case contactNotFound(ContactID)
    case fetchFailed(String)
    case exportFailed(String)
    case invalidCommand(String)
    case unsupportedField(String)

    public var errorDescription: String? {
        switch self {
        case .authorizationDenied:
            return "Contacts access was denied. Open System Settings > Privacy & Security > Contacts and allow this app."
        case .authorizationRestricted:
            return "Contacts access is restricted by system policy."
        case .authorizationNotDetermined:
            return "Contacts access has not been requested yet."
        case .contactNotFound(let id):
            return "No contact found for identifier \(id.value)."
        case .fetchFailed(let message):
            return "Failed to fetch contacts: \(message)"
        case .exportFailed(let message):
            return "Failed to export contacts: \(message)"
        case .invalidCommand(let message):
            return message
        case .unsupportedField(let message):
            return message
        }
    }
}

public protocol ContactStore {
    func authorizationStatus() -> ContactAuthorizationStatus
    func requestAccess() async throws -> Bool
    func fetchAllContacts() throws -> [ContactDetail]
    func fetchContact(id: ContactID) throws -> ContactDetail?
}

public extension ContactDetail {
    func matches(query: ContactQuery) -> Bool {
        guard let text = query.text?.lowercased(), !text.isEmpty else {
            return true
        }

        let haystacks: [String] = [
            summary.displayName,
            summary.primaryEmail ?? "",
            summary.primaryPhone ?? "",
            summary.organization ?? "",
            summary.groupNames.joined(separator: " "),
            fields.map(\.searchText).joined(separator: " ")
        ]

        return haystacks.joined(separator: " ").lowercased().contains(text)
    }
}

public extension ContactField {
    var searchText: String {
        switch self {
        case .email(let value), .phone(let value), .url(let value), .address(let value), .socialProfile(let value), .instantMessage(let value), .relatedName(let value), .date(let value):
            return [value.label ?? "", value.value].joined(separator: " ")
        case .note(let value), .organization(let value), .jobTitle(let value), .department(let value), .nickname(let value), .birthday(let value), .displayName(let value):
            return value
        }
    }
}
