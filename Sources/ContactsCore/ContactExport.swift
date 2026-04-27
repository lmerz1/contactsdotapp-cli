import Foundation

public enum ContactExportFormat: String, CaseIterable, Codable, Sendable {
    case vcard
    case json
    case csv
}

public enum ContactExporter {
    public static func export(_ contacts: [ContactDetail], format: ContactExportFormat) throws -> Data {
        switch format {
        case .json:
            return try JSONEncoder.prettyPrinted.encodeData(contacts)
        case .csv:
            return csvData(from: contacts)
        case .vcard:
            return vcardData(from: contacts)
        }
    }

    private static func csvData(from contacts: [ContactDetail]) -> Data {
        let header = [
            "id",
            "displayName",
            "primaryEmail",
            "primaryPhone",
            "organization",
            "groupNames",
            "emails",
            "phones",
            "urls",
            "addresses",
            "socialProfiles",
            "instantMessages",
            "relatedNames",
            "dates",
            "note",
            "jobTitle",
            "department",
            "nickname",
            "birthday"
        ]

        var lines = [header.csvRow()]
        for contact in contacts {
            let row: [String] = [
                contact.id.value,
                contact.displayName,
                contact.primaryEmail ?? "",
                contact.primaryPhone ?? "",
                contact.organization ?? "",
                contact.groupNames.joined(separator: ";"),
                labeledValues(from: contact.fields, matching: contactFieldEmail),
                labeledValues(from: contact.fields, matching: contactFieldPhone),
                labeledValues(from: contact.fields, matching: contactFieldURL),
                labeledValues(from: contact.fields, matching: contactFieldAddress),
                labeledValues(from: contact.fields, matching: contactFieldSocialProfile),
                labeledValues(from: contact.fields, matching: contactFieldInstantMessage),
                labeledValues(from: contact.fields, matching: contactFieldRelatedName),
                labeledValues(from: contact.fields, matching: contactFieldDate),
                firstString(from: contact.fields, matching: contactFieldNote) ?? "",
                firstString(from: contact.fields, matching: contactFieldJobTitle) ?? "",
                firstString(from: contact.fields, matching: contactFieldDepartment) ?? "",
                firstString(from: contact.fields, matching: contactFieldNickname) ?? "",
                firstString(from: contact.fields, matching: contactFieldBirthday) ?? ""
            ]
            lines.append(row.csvRow())
        }

        let output = lines.joined(separator: "\n") + "\n"
        return Data(output.utf8)
    }

    private static func vcardData(from contacts: [ContactDetail]) -> Data {
        var cards: [String] = []
        for contact in contacts {
            cards.append(vcardCard(from: contact))
        }
        return Data(cards.joined(separator: "\n").utf8)
    }

    private static func vcardCard(from contact: ContactDetail) -> String {
        var lines = [
            "BEGIN:VCARD",
            "VERSION:3.0",
            "FN:\(escapeVCard(contact.displayName))"
        ]

        let nameParts = splitName(contact.displayName)
        lines.append("N:\(escapeVCard(nameParts.family));\(escapeVCard(nameParts.given));;;")

        if let organization = contact.organization, !organization.isEmpty {
            lines.append("ORG:\(escapeVCard(organization))")
        }

        if let jobTitle = firstString(from: contact.fields, matching: contactFieldJobTitle), !jobTitle.isEmpty {
            lines.append("TITLE:\(escapeVCard(jobTitle))")
        }

        if let note = firstString(from: contact.fields, matching: contactFieldNote), !note.isEmpty {
            lines.append("NOTE:\(escapeVCard(note))")
        }

        for field in contact.fields {
            switch field {
            case .email(let value):
                lines.append(vcardLabeledLine(prefix: "EMAIL", value: value))
            case .phone(let value):
                lines.append(vcardLabeledLine(prefix: "TEL", value: value))
            case .url(let value):
                lines.append(vcardLabeledLine(prefix: "URL", value: value))
            case .address(let value):
                lines.append(vcardLabeledLine(prefix: "ADR", value: value))
            case .socialProfile(let value):
                lines.append(vcardLabeledLine(prefix: "X-SOCIALPROFILE", value: value))
            case .instantMessage(let value):
                lines.append(vcardLabeledLine(prefix: "IMPP", value: value))
            case .relatedName(let value):
                lines.append(vcardLabeledLine(prefix: "X-RELATEDNAME", value: value))
            case .date(let value):
                lines.append(vcardLabeledLine(prefix: "X-DATE", value: value))
            case .note, .organization, .jobTitle, .department, .nickname, .birthday, .displayName:
                continue
            }
        }

        lines.append("END:VCARD")
        return lines.joined(separator: "\n")
    }

    private static func vcardLabeledLine(prefix: String, value: ContactLabeledValue) -> String {
        if let label = value.label, !label.isEmpty {
            return "\(prefix);TYPE=\(escapeVCard(label)):\(escapeVCard(value.value))"
        }
        return "\(prefix):\(escapeVCard(value.value))"
    }

    private static func escapeVCard(_ value: String) -> String {
        value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: ";", with: "\\;")
            .replacingOccurrences(of: ",", with: "\\,")
            .replacingOccurrences(of: "\n", with: "\\n")
            .replacingOccurrences(of: "\r", with: "")
    }

    private static func splitName(_ value: String) -> (given: String, family: String) {
        let parts = value.split(separator: " ", maxSplits: 1, omittingEmptySubsequences: true)
        if parts.count == 2 {
            return (String(parts[0]), String(parts[1]))
        }
        return (value, "")
    }

    private static func labeledValues(from fields: [ContactField], matching matcher: (ContactField) -> ContactLabeledValue?) -> String {
        fields.compactMap { matcher($0)?.value }.joined(separator: ";")
    }

    private static func firstString(from fields: [ContactField], matching matcher: (ContactField) -> String?) -> String? {
        for field in fields {
            if let value = matcher(field) {
                return value
            }
        }
        return nil
    }

    private static func contactFieldEmail(_ field: ContactField) -> ContactLabeledValue? {
        if case .email(let value) = field { return value }
        return nil
    }

    private static func contactFieldPhone(_ field: ContactField) -> ContactLabeledValue? {
        if case .phone(let value) = field { return value }
        return nil
    }

    private static func contactFieldURL(_ field: ContactField) -> ContactLabeledValue? {
        if case .url(let value) = field { return value }
        return nil
    }

    private static func contactFieldAddress(_ field: ContactField) -> ContactLabeledValue? {
        if case .address(let value) = field { return value }
        return nil
    }

    private static func contactFieldSocialProfile(_ field: ContactField) -> ContactLabeledValue? {
        if case .socialProfile(let value) = field { return value }
        return nil
    }

    private static func contactFieldInstantMessage(_ field: ContactField) -> ContactLabeledValue? {
        if case .instantMessage(let value) = field { return value }
        return nil
    }

    private static func contactFieldRelatedName(_ field: ContactField) -> ContactLabeledValue? {
        if case .relatedName(let value) = field { return value }
        return nil
    }

    private static func contactFieldDate(_ field: ContactField) -> ContactLabeledValue? {
        if case .date(let value) = field { return value }
        return nil
    }

    private static func contactFieldNote(_ field: ContactField) -> String? {
        if case .note(let value) = field { return value }
        return nil
    }

    private static func contactFieldJobTitle(_ field: ContactField) -> String? {
        if case .jobTitle(let value) = field { return value }
        return nil
    }

    private static func contactFieldDepartment(_ field: ContactField) -> String? {
        if case .department(let value) = field { return value }
        return nil
    }

    private static func contactFieldNickname(_ field: ContactField) -> String? {
        if case .nickname(let value) = field { return value }
        return nil
    }

    private static func contactFieldBirthday(_ field: ContactField) -> String? {
        if case .birthday(let value) = field { return value }
        return nil
    }
}

private extension JSONEncoder {
    static var prettyPrinted: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    func encodeData<T: Encodable>(_ value: T) throws -> Data {
        try encode(value)
    }
}

private extension Array where Element == String {
    func csvRow() -> String {
        map { value in
            let escaped = value
                .replacingOccurrences(of: "\"", with: "\"\"")
            if escaped.contains(",") || escaped.contains("\"") || escaped.contains("\n") {
                return "\"\(escaped)\""
            }
            return escaped
        }
        .joined(separator: ",")
    }
}
