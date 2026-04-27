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

    func testDisplayLineShowAllIncludesAllEmailsAndPhones() {
        let contact = ContactDetail(
            summary: ContactSummary(id: "1", displayName: "Ada Lovelace", primaryEmail: "ada@example.com", primaryPhone: "+49 123", organization: "Analytical Engines"),
            fields: [
                .email(.init(label: "work", value: "ada@example.com")),
                .email(.init(label: "home", value: "ada@home.example")),
                .phone(.init(label: "mobile", value: "+49 123")),
                .phone(.init(label: "home", value: "+49 456"))
            ]
        )

        let line = ContactFormatting.displayLine(for: contact, showAll: true)
        XCTAssertTrue(line.contains("ada@example.com; ada@home.example"))
        XCTAssertTrue(line.contains("+49 123; +49 456"))
    }
}
