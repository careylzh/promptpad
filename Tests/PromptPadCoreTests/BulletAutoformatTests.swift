import XCTest
@testable import PromptPadCore

final class BulletAutoformatTests: XCTestCase {
    private func type(_ text: String, at cursor: Int? = nil) -> String {
        BulletAutoformat.typeSpace(in: text, cursor: cursor ?? (text as NSString).length).text
    }

    func testDashAtStartOfDocumentBecomesBullet() {
        XCTAssertEqual(type("-"), "‣ ")
        XCTAssertEqual(BulletAutoformat.typeSpace(in: "-", cursor: 1).cursor, 2)
    }

    func testDashAtStartOfLaterLineBecomesBullet() {
        XCTAssertEqual(type("first line\n-"), "first line\n‣ ")
    }

    func testIndentedDashBecomesIndentedBullet() {
        XCTAssertEqual(type("  -"), "  ‣ ")
        XCTAssertEqual(type("\t-"), "\t‣ ")
    }

    func testDashInsideSentenceStaysADash() {
        XCTAssertEqual(type("well -"), "well - ")
        XCTAssertEqual(type("x-"), "x- ")
    }

    func testDoubleDashStaysDashes() {
        XCTAssertEqual(type("--"), "-- ")
    }

    func testSpaceNotAfterDashIsPlainSpace() {
        XCTAssertEqual(type("hello"), "hello ")
        XCTAssertEqual(type(""), " ")
    }

    func testCursorInMiddleOfDocument() {
        // "a\n-|b"  → cursor after the dash on line 2
        XCTAssertEqual(type("a\n-b", at: 3), "a\n‣ b")
    }

    func testCRLFLines() {
        XCTAssertEqual(type("a\r\n-"), "a\r\n‣ ")
    }
}
