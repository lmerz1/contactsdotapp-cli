import Foundation

public enum ContactSearch {
    public static func filter(_ contacts: [ContactDetail], matching query: ContactQuery) -> [ContactDetail] {
        let filtered = contacts.filter { $0.matches(query: query) }
        return sort(filtered, limit: query.limit)
    }

    public static func sort(_ contacts: [ContactDetail], limit: Int? = nil) -> [ContactDetail] {
        let sorted = contacts.sorted {
            let left = $0.summary.sortKey
            let right = $1.summary.sortKey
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
}
