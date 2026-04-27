import XCTest
@testable import ContactsStoreContacts

final class ContactsFrameworkStoreTests: XCTestCase {
    func testResolvedDisplayNameUsesPersonalNameFirst() {
        let name = ContactsFrameworkStore.resolvedDisplayName(
            givenName: "Ada",
            middleName: "Byron",
            familyName: "Lovelace",
            nickname: "Enchantress",
            organizationName: "Analytical Engines",
            identifier: "123"
        )

        XCTAssertEqual(name, "Ada Byron Lovelace")
    }

    func testResolvedDisplayNameFallsBackToNicknameThenOrganizationThenIdentifier() {
        XCTAssertEqual(
            ContactsFrameworkStore.resolvedDisplayName(
                givenName: "",
                middleName: "",
                familyName: "",
                nickname: "Ada",
                organizationName: "Analytical Engines",
                identifier: "123"
            ),
            "Ada"
        )

        XCTAssertEqual(
            ContactsFrameworkStore.resolvedDisplayName(
                givenName: "",
                middleName: "",
                familyName: "",
                nickname: "",
                organizationName: "Analytical Engines",
                identifier: "123"
            ),
            "Analytical Engines"
        )

        XCTAssertEqual(
            ContactsFrameworkStore.resolvedDisplayName(
                givenName: "",
                middleName: "",
                familyName: "",
                nickname: "",
                organizationName: "",
                identifier: "123"
            ),
            "123"
        )
    }
}
