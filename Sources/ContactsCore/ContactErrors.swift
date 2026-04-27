import Foundation

public extension ContactError {
    static func deniedMessage() -> String {
        "Contacts access was denied. Open System Settings > Privacy & Security > Contacts and allow this app."
    }
}
