import Foundation
import Darwin
import ContactsCore

public struct ContactsTUI {
    public init() {}

    public func run(store: ContactStore) async throws {
        let contacts = try await loadContacts(store: store)
        var session = TerminalSession()
        try session.enter()
        defer { session.exit() }

        var state = TUIState(contacts: contacts)
        render(state)

        while true {
            let input = try session.readKey()
            if try handle(input: input, state: &state) {
                break
            }
            render(state)
        }
    }

    private func loadContacts(store: ContactStore) async throws -> [ContactDetail] {
        switch store.authorizationStatus() {
        case .authorized:
            break
        case .notDetermined:
            guard try await store.requestAccess() else {
                throw ContactError.authorizationDenied
            }
        case .denied:
            throw ContactError.authorizationDenied
        case .restricted:
            throw ContactError.authorizationRestricted
        case .unknown:
            break
        }
        return try store.fetchAllContacts()
    }

    private func handle(input: KeyInput, state: inout TUIState) throws -> Bool {
        switch state.mode {
        case .browse:
            switch input {
            case .quit:
                return true
            case .down:
                state.moveSelection(1)
            case .up:
                state.moveSelection(-1)
            case .search:
                state.mode = .search(prompt: "")
            case .backspace, .character("r"):
                state.reload()
            case .character("j"):
                state.moveSelection(1)
            case .character("k"):
                state.moveSelection(-1)
            default:
                break
            }
        case .search(var prompt):
            var shouldStayInSearch = true
            switch input {
            case .quit:
                return true
            case .enter:
                state.applyFilter()
                state.mode = .browse
                shouldStayInSearch = false
            case .escape:
                state.mode = .browse
                shouldStayInSearch = false
            case .backspace:
                prompt.removeLastIfPossible()
                state.searchText = prompt
            case .character(let character):
                prompt.append(character)
                state.searchText = prompt
            case .down:
                state.mode = .browse
                state.moveSelection(1)
            case .up:
                state.mode = .browse
                state.moveSelection(-1)
            default:
                break
            }
            if shouldStayInSearch {
                state.mode = .search(prompt: prompt)
            }
        }
        return false
    }

    private func render(_ state: TUIState) {
        print("\u{001B}[2J\u{001B}[H", terminator: "")
        print("Contacts")
        print("Search: \(state.searchText)")
        print(String(repeating: "-", count: 80))

        let width = max(25, (TerminalSession.columns() / 2) - 2)
        let listCount = min(state.visibleContacts.count, 20)

        for index in 0..<listCount {
            let contact = state.visibleContacts[index]
            let marker = index == state.selectedIndex ? ">" : " "
            print("\(marker) \(truncate(contact.displayName, to: width))")
        }

        print(String(repeating: "-", count: 80))
        if let selected = state.selectedContact {
            print(ContactFormatting.detailDescription(for: selected))
        } else {
            print("No contact selected")
        }
        print(String(repeating: "-", count: 80))
        print("j/k or arrows to move, / to search, enter to apply, q to quit")
        fflush(stdout)
    }

    private func truncate(_ string: String, to width: Int) -> String {
        guard string.count > width else { return string }
        return String(string.prefix(max(0, width - 1))) + "…"
    }
}

private final class TUIState {
    enum Mode {
        case browse
        case search(prompt: String)
    }

    private let originalContacts: [ContactDetail]
    var visibleContacts: [ContactDetail]
    var selectedIndex: Int = 0
    var mode: Mode = .browse
    var searchText: String = ""

    init(contacts: [ContactDetail]) {
        self.originalContacts = contacts
        self.visibleContacts = contacts
    }

    func moveSelection(_ offset: Int) {
        guard !visibleContacts.isEmpty else {
            selectedIndex = 0
            return
        }
        selectedIndex = max(0, min(visibleContacts.count - 1, selectedIndex + offset))
    }

    func applyFilter() {
        let query = ContactQuery(text: searchText)
        visibleContacts = ContactSearch.filter(originalContacts, matching: query)
        selectedIndex = 0
    }

    func reload() {
        visibleContacts = originalContacts
        searchText = ""
        selectedIndex = 0
    }

    var selectedContact: ContactDetail? {
        guard visibleContacts.indices.contains(selectedIndex) else { return nil }
        return visibleContacts[selectedIndex]
    }
}

private struct TerminalSession {
    private var original = termios()
    private var isActive = false

    mutating func enter() throws {
        guard !isActive else { return }
        if tcgetattr(STDIN_FILENO, &original) != 0 {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }

        var raw = original
        cfmakeraw(&raw)

        if tcsetattr(STDIN_FILENO, TCSAFLUSH, &raw) != 0 {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        isActive = true
    }

    mutating func exit() {
        guard isActive else { return }
        tcsetattr(STDIN_FILENO, TCSAFLUSH, &original)
        isActive = false
    }

    func readKey() throws -> KeyInput {
        var buffer = [UInt8](repeating: 0, count: 1)
        let count = read(STDIN_FILENO, &buffer, 1)
        if count < 0 {
            throw POSIXError(POSIXErrorCode(rawValue: errno) ?? .EIO)
        }
        if count == 0 {
            return .quit
        }

        let byte = buffer[0]
        switch byte {
        case 0x71:
            return .quit
        case 0x2F:
            return .search
        case 0x0D, 0x0A:
            return .enter
        case 0x7F:
            return .backspace
        case 0x1B:
            return try readEscapeSequence()
        default:
            if byte >= 32, byte < 127 {
                let scalar = UnicodeScalar(byte)
                return .character(Character(scalar))
            }
            return .unknown
        }
    }

    private func readEscapeSequence() throws -> KeyInput {
        var buffer = [UInt8](repeating: 0, count: 2)
        let count = read(STDIN_FILENO, &buffer, 2)
        if count <= 0 {
            return .escape
        }
        if buffer[0] == 91 {
            switch buffer[1] {
            case 65:
                return .up
            case 66:
                return .down
            case 67:
                return .right
            case 68:
                return .left
            default:
                return .escape
            }
        }
        return .escape
    }

    static func columns() -> Int {
        let env = ProcessInfo.processInfo.environment["COLUMNS"].flatMap(Int.init)
        return env ?? 120
    }
}

private enum KeyInput {
    case up
    case down
    case left
    case right
    case enter
    case escape
    case backspace
    case search
    case quit
    case character(Character)
    case unknown
}

private extension String {
    mutating func removeLastIfPossible() {
        guard !isEmpty else { return }
        removeLast()
    }
}
