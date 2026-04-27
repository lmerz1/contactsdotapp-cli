import XCTest
@testable import ContactsCore

final class ContactSearchTests: XCTestCase {
    func testSearchMatchesAcrossNameAndMetadata() {
        let contact = ContactDetail(
            summary: ContactSummary(id: "1", displayName: "Ada Lovelace", primaryEmail: "ada@example.com", primaryPhone: nil, organization: "Analytical Engines"),
            fields: [
                .note("First programmer"),
                .phone(.init(label: "mobile", value: "+49 123")),
                .url(.init(label: "homepage", value: "https://example.com"))
            ]
        )

        XCTAssertTrue(contact.matches(query: ContactQuery(text: "programmer")))
        XCTAssertTrue(contact.matches(query: ContactQuery(text: "example.com")))
        XCTAssertTrue(contact.matches(query: ContactQuery(text: "ada@example.com")))
        XCTAssertFalse(contact.matches(query: ContactQuery(text: "grace hopper")))
    }

    func testSortOrdersByLocalizedStandardCompare() {
        let contacts = [
            ContactDetail(summary: ContactSummary(id: "2", displayName: "Zoe"), fields: []),
            ContactDetail(summary: ContactSummary(id: "1", displayName: "Alice"), fields: [])
        ]

        let sorted = ContactSearch.sort(contacts)
        XCTAssertEqual(sorted.map(\.displayName), ["Alice", "Zoe"])
    }
}
