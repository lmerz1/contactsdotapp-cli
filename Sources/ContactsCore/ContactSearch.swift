import Foundation

public enum ContactSearch {
    public static func filter(_ contacts: [ContactDetail], matching query: ContactQuery) -> [ContactDetail] {
        let filtered = contacts.filter { $0.matches(query: query) }
        return sort(filtered, by: query.sortBy, limit: query.limit)
    }

    public static func sort(_ contacts: [ContactDetail], by field: ContactSortField = .displayName, limit: Int? = nil) -> [ContactDetail] {
        let sorted = contacts.sorted {
            let left = sortValue(for: $0, field: field)
            let right = sortValue(for: $1, field: field)
            let comparison = left.localizedStandardCompare(right)
            if comparison == .orderedSame {
                return $0.summary.displayName.localizedStandardCompare($1.summary.displayName) == .orderedAscending
            }
            return comparison == .orderedAscending
        }

        guard let limit, limit >= 0 else {
            return sorted
        }
        return Array(sorted.prefix(limit))
    }

    private static func sortValue(for contact: ContactDetail, field: ContactSortField) -> String {
        let rawValue: String
        switch field {
        case .displayName:
            rawValue = contact.summary.sortKey
        case .givenName:
            rawValue = contact.givenName ?? contact.displayName
        case .familyName:
            rawValue = contact.familyName ?? contact.displayName
        case .organization:
            rawValue = contact.organization ?? contact.displayName
        case .email:
            rawValue = contact.primaryEmail ?? contact.displayName
        }

        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return contact.displayName.lowercased()
        }
        return trimmed.lowercased()
    }
}
