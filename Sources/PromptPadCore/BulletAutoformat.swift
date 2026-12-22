import Foundation

/// Typing a space right after a line-leading "-" turns the dash into a "‣" bullet.
/// Only a dash that is the first non-blank character of its line converts, so hyphens and
/// dashes inside sentences ("well - maybe", "x-ray") are never touched.
public enum BulletAutoformat {
    public static let bullet = "‣"

    /// For a space typed with the cursor at `cursor` (UTF-16 offset, empty selection), the range
    /// of the "-" to replace with "‣ ", or nil if the space should be inserted as-is.
    public static func dashRangeToReplace(in text: String, cursor: Int) -> NSRange? {
        let string = text as NSString
        guard cursor > 0, cursor <= string.length,
              string.character(at: cursor - 1) == 0x2D /* - */ else {
            return nil
        }
        let lineStart = string.lineRange(for: NSRange(location: cursor - 1, length: 0)).location
        let leading = string.substring(with: NSRange(location: lineStart, length: cursor - 1 - lineStart))
        guard leading.allSatisfy({ $0 == " " || $0 == "\t" }) else {
            return nil
        }
        return NSRange(location: cursor - 1, length: 1)
    }

    /// The whole edit, for callers working on plain strings: text and cursor after typing a space.
    public static func typeSpace(in text: String, cursor: Int) -> (text: String, cursor: Int) {
        let string = text as NSString
        if let dash = dashRangeToReplace(in: text, cursor: cursor) {
            return (string.replacingCharacters(in: dash, with: bullet + " "), dash.location + 2)
        }
        let at = min(max(0, cursor), string.length)
        return (string.replacingCharacters(in: NSRange(location: at, length: 0), with: " "), at + 1)
    }
}
