import Foundation

/// Which part of the text the editor shows darker: the line(s) holding the cursor or selection.
/// "Line" means the source line between newlines, so a wrapped sentence darkens as one unit.
public enum EditorLineFocus {
    /// UTF-16 range (NSString/NSTextView units) of the full lines touched by `selection`,
    /// excluding the trailing newline. Empty range at the cursor for an empty line.
    public static func activeLineRange(in text: String, selection: EditorSelection) -> NSRange {
        let string = text as NSString
        let length = string.length
        let location = min(selection.location, length)
        let end = min(location + selection.length, length)
        var lineRange = string.lineRange(for: NSRange(location: location, length: end - location))

        // Strip the trailing line terminator so only visible characters are coloured.
        while lineRange.length > 0 {
            let last = string.character(at: lineRange.location + lineRange.length - 1)
            guard last == 0x0A || last == 0x0D else { break }
            lineRange.length -= 1
        }
        return lineRange
    }
}
