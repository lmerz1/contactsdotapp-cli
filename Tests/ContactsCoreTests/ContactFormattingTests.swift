import XCTest
@testable import ContactsCore

final class ContactFormattingTests: XCTestCase {
    func testDisplayLineIncludesCoreFields() {
        let contact = ContactDetail(
            summary: ContactSummary(id: "1", displayName: "Ada Lovelace", primaryEmail: "ada@example.com", primaryPhone: "+49 123", organization: "Analytical Engines"),
            fields: []
        )

        let line = ContactFormatting.displayLine(for: contact)
        XCTAssertTrue(line.contains("Ada Lovelace"))
        XCTAssertTrue(line.contains("ada@example.com"))
        XCTAssertTrue(line.contains("+49 123"))
        XCTAssertTrue(line.contains("Analytical Engines"))
    }
}
