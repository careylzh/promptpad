import Foundation

public enum PromptPadStyle {
    public static let appName = "PromptPad"
    public static let editorFontName = "Georgia"
    public static let editorFontFallbacks = ["Charter", "New York", "Times New Roman"]
    public static let editorFontSize: Double = 22
    public static let editorLineSpacing: Double = 8
    public static let editorPadding: Double = 44
    /// Editor text is light grey; the line with the cursor is a darker grey. Values are the
    /// opacity of the system label colour, so both adapt to Dark Mode.
    public static let editorTextOpacity: Double = 0.32
    public static let editorActiveLineOpacity: Double = 0.78
}
