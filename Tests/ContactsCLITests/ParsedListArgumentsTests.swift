import XCTest
@testable import contacts

final class ParsedListArgumentsTests: XCTestCase {
    func testDefaultsToTextWithoutID() throws {
        let parsed = try ParsedListArguments(arguments: [])

        XCTAssertEqual(parsed.limit, nil)
        XCTAssertEqual(parsed.query?.text, nil)
        XCTAssertFalse(parsed.showID)
        XCTAssertEqual(parsed.format, .text)
    }

    func testParsesShowIDAndJSONFormat() throws {
        let parsed = try ParsedListArguments(arguments: ["--show-id", "--format", "json", "--limit", "5"])

        XCTAssertTrue(parsed.showID)
        XCTAssertEqual(parsed.format, .json)
        XCTAssertEqual(parsed.limit, 5)
    }

    func testRejectsUnknownFormat() {
        XCTAssertThrowsError(try ParsedListArguments(arguments: ["--format", "yaml"])) { error in
            XCTAssertEqual(error.localizedDescription, "list supports --format text|json")
        }
    }
}
