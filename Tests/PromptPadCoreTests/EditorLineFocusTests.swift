import Foundation
import XCTest
@testable import PromptPadCore

final class EditorLineFocusTests: XCTestCase {
    private func range(_ text: String, _ location: Int, _ length: Int = 0) -> NSRange {
        EditorLineFocus.activeLineRange(in: text, selection: EditorSelection(location: location, length: length))
    }

    func testCursorInMiddleLineCoversOnlyThatLine() {
        // "one\ntwo\nthree": "two" is 4..<7
        XCTAssertEqual(range("one\ntwo\nthree", 5), NSRange(location: 4, length: 3))
    }

    func testCursorAtEndOfLineStaysOnThatLine() {
        XCTAssertEqual(range("one\ntwo", 3), NSRange(location: 0, length: 3))
    }

    func testCursorAtStartOfNextLineMovesToIt() {
        XCTAssertEqual(range("one\ntwo", 4), NSRange(location: 4, length: 3))
    }

    func testEmptyTrailingLineIsEmptyRangeAtCursor() {
        XCTAssertEqual(range("one\n", 4), NSRange(location: 4, length: 0))
    }

    func testEmptyDocument() {
        XCTAssertEqual(range("", 0), NSRange(location: 0, length: 0))
    }

    func testSelectionAcrossLinesCoversEveryTouchedLine() {
        XCTAssertEqual(range("one\ntwo\nthree", 1, 5), NSRange(location: 0, length: 7))
    }

    func testCountsUTF16LikeNSTextView() {
        // "😀" is two UTF-16 units; second line starts at 3.
        XCTAssertEqual(range("😀\nhi", 3), NSRange(location: 3, length: 2))
    }

    func testCRLFTerminatorExcluded() {
        XCTAssertEqual(range("one\r\ntwo", 1), NSRange(location: 0, length: 3))
    }

    func testOutOfRangeSelectionIsClamped() {
        XCTAssertEqual(range("one", 99), NSRange(location: 0, length: 3))
    }

    func testActiveLineIsDarkerThanText() {
        XCTAssertGreaterThan(PromptPadStyle.editorActiveLineOpacity, PromptPadStyle.editorTextOpacity)
    }
}
