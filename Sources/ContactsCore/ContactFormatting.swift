import Foundation

public enum ContactFormatting {
    public static func displayLine(for contact: ContactDetail, showAll: Bool = false) -> String {
        var parts = [contact.displayName]
        let emails = emailValues(for: contact)
        let phones = phoneValues(for: contact)

        if showAll {
            if !emails.isEmpty {
                parts.append(emails.joined(separator: "; "))
            }
            if !phones.isEmpty {
                parts.append(phones.joined(separator: "; "))
            }
        } else {
            if let email = emails.first {
                parts.append(email)
            }
            if let phone = phones.first {
                parts.append(phone)
            }
        }

        if let org = contact.organization, !org.isEmpty {
            parts.append(org)
        }
        return parts.joined(separator: " | ")
    }

    public static func detailDescription(for contact: ContactDetail) -> String {
        var lines: [String] = []
        lines.append("Name: \(contact.displayName)")
        if let email = contact.primaryEmail {
            lines.append("Email: \(email)")
        }
        if let phone = contact.primaryPhone {
            lines.append("Phone: \(phone)")
        }
        if let org = contact.organization {
            lines.append("Organization: \(org)")
        }
        if !contact.groupNames.isEmpty {
            lines.append("Groups: \(contact.groupNames.joined(separator: ", "))")
        }

        for field in contact.fields {
            switch field {
            case .email(let value):
                lines.append("Email: \(format(value))")
            case .phone(let value):
                lines.append("Phone: \(format(value))")
            case .url(let value):
                lines.append("URL: \(format(value))")
            case .address(let value):
                lines.append("Address: \(format(value))")
            case .socialProfile(let value):
                lines.append("Social: \(format(value))")
            case .instantMessage(let value):
                lines.append("IM: \(format(value))")
            case .relatedName(let value):
                lines.append("Related: \(format(value))")
            case .date(let value):
                lines.append("Date: \(format(value))")
            case .note(let value):
                lines.append("Note: \(value)")
            case .organization(let value):
                lines.append("Organization: \(value)")
            case .jobTitle(let value):
                lines.append("Job Title: \(value)")
            case .department(let value):
                lines.append("Department: \(value)")
            case .nickname(let value):
                lines.append("Nickname: \(value)")
            case .birthday(let value):
                lines.append("Birthday: \(value)")
            case .displayName:
                continue
            }
        }

        return lines.joined(separator: "\n")
    }

    private static func format(_ value: ContactLabeledValue) -> String {
        if let label = value.label, !label.isEmpty {
            return "\(label): \(value.value)"
        }
        return value.value
    }

    private static func emailValues(for contact: ContactDetail) -> [String] {
        let values = contact.fields.compactMap { field -> String? in
            if case .email(let value) = field {
                return value.value
            }
            return nil
        }
        return deduplicated(values, fallback: contact.primaryEmail)
    }

    private static func phoneValues(for contact: ContactDetail) -> [String] {
        let values = contact.fields.compactMap { field -> String? in
            if case .phone(let value) = field {
                return value.value
            }
            return nil
        }
        return deduplicated(values, fallback: contact.primaryPhone)
    }

    private static func deduplicated(_ values: [String], fallback: String?) -> [String] {
        let source = values.isEmpty ? [fallback].compactMap { $0 } : values
        var seen = Set<String>()
        var ordered: [String] = []

        for value in source {
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, seen.insert(trimmed).inserted else {
                continue
            }
            ordered.append(trimmed)
        }

        return ordered
    }
}
