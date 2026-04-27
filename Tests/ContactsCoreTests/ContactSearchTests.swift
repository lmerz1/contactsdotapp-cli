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

    func testSortByFamilyNameUsesNameComponents() {
        let contacts = [
            ContactDetail(summary: ContactSummary(id: "1", displayName: "Ada Lovelace", givenName: "Ada", familyName: "Lovelace"), fields: []),
            ContactDetail(summary: ContactSummary(id: "2", displayName: "Grace Hopper", givenName: "Grace", familyName: "Hopper"), fields: [])
        ]

        let sorted = ContactSearch.sort(contacts, by: .familyName)
        XCTAssertEqual(sorted.map(\.displayName), ["Grace Hopper", "Ada Lovelace"])
    }

    func testSortByOrganizationFallsBackToDisplayName() {
        let contacts = [
            ContactDetail(summary: ContactSummary(id: "2", displayName: "Zoe"), fields: []),
            ContactDetail(summary: ContactSummary(id: "1", displayName: "Alice", organization: "Acme"), fields: [])
        ]

        let sorted = ContactSearch.sort(contacts, by: .organization)
        XCTAssertEqual(sorted.map(\.displayName), ["Alice", "Zoe"])
    }
}
