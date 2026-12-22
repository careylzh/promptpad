import Foundation

public enum PromptPadStyle {
    public static let appName = "PromptPad"
    public static let editorFontName = "Georgia"
    public static let editorFontFallbacks = ["Charter", "New York", "Times New Roman"]
    public static let editorFontSize: Double = 22
    /// Extra space between lines. Georgia 22 pt has a 25 pt natural line height; 11.3 makes the
    /// line pitch 36.3 pt — 10% more than the original 33 pt (spacing 8), per user 2026-12-22.
    public static let editorLineSpacing: Double = 11.3
    public static let editorPadding: Double = 44
    /// Custom cursor: a thick grey bar that pulses (fades out and back) instead of blinking.
    public static let caretWidth: Double = 3
    public static let caretOpacity: Double = 0.5          // grey = label colour at this opacity
    public static let caretPulseHalfPeriod: Double = 1.0  // seconds to fade out (and again to fade in)
    public static let caretPulseMinimumOpacity: Double = 0.12

    /// Placeholder shown centred on an empty page.
    public static let emptyPagePrompt = "What's on your mind right now?"
    public static let emptyPagePromptFontSize: Double = 30
    public static let emptyPagePromptOpacity: Double = 0.16  // very light grey

    /// Navbar items are icon-only SF Symbols at this point size.
    public static let navbarIconSize: Double = 19
    /// Text sits in a centred column this fraction of the window wide (poetry-style margins).
    public static let editorTextColumnFraction: Double = 0.5

    /// Left/right inset that centres a column of `editorTextColumnFraction` in `width`,
    /// never narrower than the base padding.
    public static func editorHorizontalInset(forWidth width: Double) -> Double {
        max(editorPadding, (width * (1 - editorTextColumnFraction)) / 2)
    }
    /// Editor text is light grey; the line with the cursor is a darker grey. Values are the
    /// opacity of the system label colour, so both adapt to Dark Mode.
    public static let editorTextOpacity: Double = 0.32
    public static let editorActiveLineOpacity: Double = 0.78
}
