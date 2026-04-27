import XCTest
@testable import ContactsCore

final class ContactExporterTests: XCTestCase {
    func testJsonExportIncludesDisplayName() throws {
        let contacts = [
            ContactDetail(
                summary: ContactSummary(id: "1", displayName: "Ada Lovelace", primaryEmail: "ada@example.com"),
                fields: [.note("Scientist")]
            )
        ]

        let data = try ContactExporter.export(contacts, format: .json)
        let json = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(json.contains("Ada Lovelace"))
        XCTAssertTrue(json.contains("Scientist"))
    }

    func testCsvExportIncludesHeaderAndRows() throws {
        let contacts = [
            ContactDetail(
                summary: ContactSummary(id: "1", displayName: "Ada Lovelace", primaryEmail: "ada@example.com"),
                fields: []
            )
        ]

        let data = try ContactExporter.export(contacts, format: .csv)
        let csv = String(decoding: data, as: UTF8.self)
        XCTAssertTrue(csv.contains("displayName"))
        XCTAssertTrue(csv.contains("Ada Lovelace"))
    }
}
