import Foundation
import ContactsCore
import ContactsStoreContacts
import ContactsTUI

@main
struct ContactsCLI {
    static func main() async {
        do {
            let arguments = Array(CommandLine.arguments.dropFirst())
            guard !arguments.isEmpty else {
                printHelp()
                return
            }

            let store = ContactsFrameworkStore()
            let cli = CLI(store: store)
            try await cli.run(arguments: arguments)
        } catch {
            fputs("\(error.localizedDescription)\n", stderr)
            exit(1)
        }
    }

    static func printHelp() {
        let lines = [
            "contacts <command> [options]",
            "",
            "Commands:",
            "  auth status",
            "  auth request",
            "  list [--limit N] [--query TEXT] [--show-id] [--show-all] [--format json] [--sort-by FIELD]",
            "  show <id>",
            "  search <query> [--limit N] [--show-id] [--show-all] [--sort-by FIELD]",
            "  export --format vcard|json|csv --output PATH [--query TEXT]",
            "  tui"
        ]
        print(lines.joined(separator: "\n"))
    }
}

private struct CLI {
    let store: ContactStore

    func run(arguments: [String]) async throws {
        guard let command = arguments.first else {
            throw ContactError.invalidCommand("Missing command.")
        }
        let rest = Array(arguments.dropFirst())

        switch command {
        case "auth":
            try await runAuth(arguments: rest)
        case "list":
            try await runList(arguments: rest)
        case "show":
            try await runShow(arguments: rest)
        case "search":
            try await runSearch(arguments: rest)
        case "export":
            try await runExport(arguments: rest)
        case "tui":
            try await ContactsTUI().run(store: store)
        case "help", "--help", "-h":
            ContactsCLI.printHelp()
        default:
            throw ContactError.invalidCommand("Unknown command: \(command)")
        }
    }

    private func runAuth(arguments: [String]) async throws {
        guard let subcommand = arguments.first else {
            throw ContactError.invalidCommand("Missing auth subcommand.")
        }
        switch subcommand {
        case "status":
            print("Contacts authorization: \(store.authorizationStatus().rawValue)")
        case "request":
            let result = try await store.requestAccess()
            print(result ? "Contacts access granted." : "Contacts access denied.")
        default:
            throw ContactError.invalidCommand("Unknown auth subcommand: \(subcommand)")
        }
    }

    private func runList(arguments: [String]) async throws {
        let parsed = try ParsedListArguments(arguments: arguments)
        let contacts = try await loadContacts(query: parsed.query)
        try printList(contacts, limit: parsed.limit, sortBy: parsed.sortBy, showID: parsed.showID, showAll: parsed.showAll, format: parsed.format)
    }

    private func runShow(arguments: [String]) async throws {
        guard let id = arguments.first else {
            throw ContactError.invalidCommand("show requires a contact identifier.")
        }
        try await ensureAccess()
        guard let contact = try store.fetchContact(id: ContactID(id)) else {
            throw ContactError.contactNotFound(ContactID(id))
        }
        print(ContactFormatting.detailDescription(for: contact))
    }

    private func runSearch(arguments: [String]) async throws {
        let parsed = try ParsedSearchArguments(arguments: arguments)
        let contacts = try await loadContacts(query: ContactQuery(text: parsed.query, limit: parsed.limit, sortBy: parsed.sortBy))
        try printList(contacts, limit: parsed.limit, sortBy: parsed.sortBy, showID: parsed.showID, showAll: parsed.showAll, format: .text)
    }

    private func runExport(arguments: [String]) async throws {
        let parsed = try ParsedExportArguments(arguments: arguments)
        let contacts = try await loadContacts(query: parsed.query)
        let data = try ContactExporter.export(contacts, format: parsed.format)
        try data.write(to: URL(fileURLWithPath: parsed.output), options: .atomic)
        print("Exported \(contacts.count) contacts to \(parsed.output)")
    }

    private func loadContacts(query: ContactQuery?) async throws -> [ContactDetail] {
        try await ensureAccess()
        let contacts = try store.fetchAllContacts()
        if let query {
            return ContactSearch.filter(contacts, matching: query)
        }
        return ContactSearch.sort(contacts)
    }

    private func ensureAccess() async throws {
        switch store.authorizationStatus() {
        case .authorized:
            return
        case .notDetermined:
            guard try await store.requestAccess() else {
                throw ContactError.authorizationDenied
            }
        case .denied:
            throw ContactError.authorizationDenied
        case .restricted:
            throw ContactError.authorizationRestricted
        case .unknown:
            return
        }
    }

    private func printList(_ contacts: [ContactDetail], limit: Int?, sortBy: ContactSortField, showID: Bool, showAll: Bool, format: ListOutputFormat) throws {
        let output = ContactSearch.sort(contacts, by: sortBy, limit: limit)
        switch format {
        case .text:
            let rows = output.map { contact in
                var columns: [String] = []
                if showID {
                    columns.append(contact.id.value)
                }
                columns.append(ContactFormatting.displayLine(for: contact, showAll: showAll))
                return columns.joined(separator: " | ")
            }
            print(rows.joined(separator: "\n"))
        case .json:
            let data = try ContactExporter.export(output, format: .json)
            print(String(decoding: data, as: UTF8.self))
        }
    }

}

struct ParsedListArguments {
    let query: ContactQuery?
    let limit: Int?
    let showID: Bool
    let showAll: Bool
    let format: ListOutputFormat
    let sortBy: ContactSortField

    init(arguments: [String]) throws {
        var remaining = arguments
        var query: String?
        var limit: Int?
        var captureQuery = false
        var showID = false
        var showAll = false
        var format = ListOutputFormat.text
        var sortBy = ContactSortField.displayName

        while let token = remaining.first {
            remaining.removeFirst()
            switch token {
            case "--query":
                captureQuery = true
                query = remaining.first
                if !remaining.isEmpty { remaining.removeFirst() }
            case "--limit":
                if let value = remaining.first {
                    limit = Int(value)
                    remaining.removeFirst()
                }
            case "--show-id":
                showID = true
            case "--show-all":
                showAll = true
            case "--sort-by":
                if let value = remaining.first {
                    sortBy = try parseSortField(value, command: "list")
                    remaining.removeFirst()
                } else {
                    throw ContactError.invalidCommand("list requires a value after --sort-by")
                }
            case "--format":
                if let value = remaining.first {
                    switch value.lowercased() {
                    case "text":
                        format = .text
                    case "json":
                        format = .json
                    default:
                        throw ContactError.invalidCommand("list supports --format text|json")
                    }
                    remaining.removeFirst()
                } else {
                    throw ContactError.invalidCommand("list requires a value after --format")
                }
            default:
                if captureQuery || query == nil {
                    query = [query, token].compactMap { $0 }.joined(separator: " ")
                    captureQuery = true
                }
            }
        }

        self.query = ContactQuery(text: query, limit: limit, sortBy: sortBy)
        self.limit = limit
        self.showID = showID
        self.showAll = showAll
        self.format = format
        self.sortBy = sortBy
    }
}

enum ListOutputFormat: Equatable {
    case text
    case json
}

struct ParsedSearchArguments {
    let query: String?
    let limit: Int?
    let showID: Bool
    let showAll: Bool
    let sortBy: ContactSortField

    init(arguments: [String]) throws {
        var remaining = arguments
        var queryParts: [String] = []
        var limit: Int?
        var showID = false
        var showAll = false
        var sortBy = ContactSortField.displayName

        while let token = remaining.first {
            remaining.removeFirst()
            switch token {
            case "--limit":
                if let value = remaining.first {
                    limit = Int(value)
                    remaining.removeFirst()
                }
            case "--show-id":
                showID = true
            case "--show-all":
                showAll = true
            case "--sort-by":
                if let value = remaining.first {
                    sortBy = try parseSortField(value, command: "search")
                    remaining.removeFirst()
                } else {
                    throw ContactError.invalidCommand("search requires a value after --sort-by")
                }
            default:
                queryParts.append(token)
            }
        }

        self.query = queryParts.isEmpty ? nil : queryParts.joined(separator: " ")
        self.limit = limit
        self.showID = showID
        self.showAll = showAll
        self.sortBy = sortBy
    }
}

private func parseSortField(_ value: String, command: String) throws -> ContactSortField {
    switch value.lowercased() {
    case "display", "display-name", "name":
        return .displayName
    case "first", "first-name", "given", "given-name":
        return .givenName
    case "last", "last-name", "family", "family-name":
        return .familyName
    case "organization", "company":
        return .organization
    case "email":
        return .email
    default:
        throw ContactError.invalidCommand("\(command) supports --sort-by display-name|given-name|family-name|organization|email")
    }
}

private struct ParsedExportArguments {
    let format: ContactExportFormat
    let output: String
    let query: ContactQuery?

    init(arguments: [String]) throws {
        var remaining = arguments
        var format: ContactExportFormat?
        var output: String?
        var query: String?
        var captureQuery = false

        while let token = remaining.first {
            remaining.removeFirst()
            switch token {
            case "--format":
                if let value = remaining.first {
                    format = ContactExportFormat(rawValue: value.lowercased())
                    remaining.removeFirst()
                }
            case "--output":
                if let value = remaining.first {
                    output = value
                    remaining.removeFirst()
                }
            case "--query":
                captureQuery = true
                if let value = remaining.first {
                    query = value
                    remaining.removeFirst()
                }
            default:
                if captureQuery || query == nil {
                    query = [query, token].compactMap { $0 }.joined(separator: " ")
                    captureQuery = true
                }
            }
        }

        guard let format else {
            throw ContactError.invalidCommand("export requires --format vcard|json|csv")
        }
        guard let output else {
            throw ContactError.invalidCommand("export requires --output PATH")
        }

        self.format = format
        self.output = output
        self.query = ContactQuery(text: query)
    }
}
