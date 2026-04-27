import XCTest
@testable import contacts

final class ParsedListArgumentsTests: XCTestCase {
    func testDefaultsToTextWithoutID() throws {
        let parsed = try ParsedListArguments(arguments: [])

        XCTAssertEqual(parsed.limit, nil)
        XCTAssertEqual(parsed.query?.text, nil)
        XCTAssertFalse(parsed.showID)
        XCTAssertFalse(parsed.showAll)
        XCTAssertEqual(parsed.format, .text)
        XCTAssertEqual(parsed.sortBy, .displayName)
    }

    func testParsesShowIDAndJSONFormat() throws {
        let parsed = try ParsedListArguments(arguments: ["--show-id", "--format", "json", "--limit", "5"])

        XCTAssertTrue(parsed.showID)
        XCTAssertEqual(parsed.format, .json)
        XCTAssertEqual(parsed.limit, 5)
        XCTAssertFalse(parsed.showAll)
        XCTAssertEqual(parsed.sortBy, .displayName)
    }

    func testRejectsUnknownFormat() {
        XCTAssertThrowsError(try ParsedListArguments(arguments: ["--format", "yaml"])) { error in
            XCTAssertEqual(error.localizedDescription, "list supports --format text|json")
        }
    }

    func testSearchDefaultsToNoID() {
        let parsed = try? ParsedSearchArguments(arguments: ["Ada"])

        XCTAssertEqual(parsed?.query, "Ada")
        XCTAssertEqual(parsed?.limit, nil)
        XCTAssertEqual(parsed?.sortBy, .displayName)
        XCTAssertEqual(parsed?.showID, false)
        XCTAssertEqual(parsed?.showAll, false)
    }

    func testSearchParsesShowIDAndLimit() throws {
        let parsed = try ParsedSearchArguments(arguments: ["Ada", "--show-id", "--show-all", "--limit", "5"])

        XCTAssertEqual(parsed.query, "Ada")
        XCTAssertEqual(parsed.limit, 5)
        XCTAssertTrue(parsed.showID)
        XCTAssertTrue(parsed.showAll)
        XCTAssertEqual(parsed.sortBy, .displayName)
    }

    func testSearchParsesInterleavedFlagsAndMultiWordQuery() throws {
        let parsed = try ParsedSearchArguments(arguments: ["Ada", "--show-id", "Lovelace", "--limit", "5"])

        XCTAssertEqual(parsed.query, "Ada Lovelace")
        XCTAssertEqual(parsed.limit, 5)
        XCTAssertTrue(parsed.showID)
    }

    func testListParsesSortByFamilyName() throws {
        let parsed = try ParsedListArguments(arguments: ["--sort-by", "last-name"])

        XCTAssertEqual(parsed.sortBy, .familyName)
        XCTAssertEqual(parsed.query?.sortBy, .familyName)
    }

    func testSearchParsesSortByFamilyName() throws {
        let parsed = try ParsedSearchArguments(arguments: ["Ada", "--sort-by", "last-name"])

        XCTAssertEqual(parsed.query, "Ada")
        XCTAssertEqual(parsed.sortBy, .familyName)
    }

    func testListParsesShowAll() throws {
        let parsed = try ParsedListArguments(arguments: ["--show-all"])

        XCTAssertTrue(parsed.showAll)
    }
}
