import XCTest
@testable import PromptPadCore

final class PromptPadStyleTests: XCTestCase {
    func testStyleMatchesNativeAppShellRequirements() {
        XCTAssertEqual(PromptPadStyle.appName, "PromptPad")
        XCTAssertEqual(PromptPadStyle.editorFontName, "Georgia")
        XCTAssertTrue(PromptPadStyle.editorFontFallbacks.contains("Charter"))
        XCTAssertTrue(PromptPadStyle.editorFontFallbacks.contains("New York"))
        XCTAssertGreaterThanOrEqual(PromptPadStyle.editorFontSize, 20)
        XCTAssertGreaterThanOrEqual(PromptPadStyle.editorPadding, 32)
    }

    func testTextColumnIsCentredHalfOfWindow() {
        // 920 pt default window: 230 pt each side leaves a 460 pt column.
        XCTAssertEqual(PromptPadStyle.editorHorizontalInset(forWidth: 920), 230, accuracy: 0.001)
        XCTAssertEqual(PromptPadStyle.editorHorizontalInset(forWidth: 1600), 400, accuracy: 0.001)
    }

    func testTextColumnNeverLosesBasePadding() {
        XCTAssertEqual(PromptPadStyle.editorHorizontalInset(forWidth: 60), PromptPadStyle.editorPadding)
        XCTAssertEqual(PromptPadStyle.editorHorizontalInset(forWidth: 0), PromptPadStyle.editorPadding)
    }

    func testLinePitchIsTenPercentAboveOriginal() {
        let georgiaNaturalLineHeight = 25.0
        let original = georgiaNaturalLineHeight + 8
        XCTAssertEqual(georgiaNaturalLineHeight + PromptPadStyle.editorLineSpacing, original * 1.1, accuracy: 0.001)
    }

    func testCaretIsAThickSlowPulse() {
        XCTAssertGreaterThanOrEqual(PromptPadStyle.caretWidth, 2, "thicker than the 1 pt system caret")
        XCTAssertGreaterThanOrEqual(PromptPadStyle.caretPulseHalfPeriod * 2, 1.5, "slower than the ~1 s system blink")
        XCTAssertLessThan(PromptPadStyle.caretPulseMinimumOpacity, PromptPadStyle.caretOpacity)
    }

    func testEmptyPagePromptIsVeryLightGrey() {
        XCTAssertEqual(PromptPadStyle.emptyPagePrompt, "What's on your mind right now?")
        XCTAssertLessThan(PromptPadStyle.emptyPagePromptOpacity, PromptPadStyle.editorTextOpacity,
                          "lighter than typed text")
    }
}
