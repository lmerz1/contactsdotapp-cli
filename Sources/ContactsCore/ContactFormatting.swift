import Foundation

public enum ContactFormatting {
    public static func displayLine(for contact: ContactDetail) -> String {
        var parts = [contact.displayName]
        if let email = contact.primaryEmail, !email.isEmpty {
            parts.append(email)
        }
        if let phone = contact.primaryPhone, !phone.isEmpty {
            parts.append(phone)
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
}
