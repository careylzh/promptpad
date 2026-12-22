import Foundation

/// A stashed note: earlier editor text kept out of sight instead of deleted.
public struct StashedNote: Equatable, Sendable, Identifiable {
    public let id: String
    public let date: Date
    public let text: String

    public init(id: String, date: Date, text: String) {
        self.id = id
        self.date = date
        self.text = text
    }

    /// First non-empty line, trimmed — used as a menu title.
    public var title: String {
        let firstLine = text
            .split(whereSeparator: \.isNewline)
            .lazy
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? ""
        return firstLine.count > 60 ? String(firstLine.prefix(57)) + "..." : firstLine
    }
}

public protocol NoteStash {
    /// Keeps `text` dated `date`. Whitespace-only text is not stashed (returns nil).
    @discardableResult
    func stash(_ text: String, date: Date) throws -> StashedNote?
    /// Newest first.
    func notes() throws -> [StashedNote]
    /// Takes a note out of the stash (it has been restored to the editor).
    func remove(_ note: StashedNote) throws
}

public enum NoteStashPolicy {
    /// True when the document holds text that was last edited on an earlier calendar day than
    /// `now`, so the app should open on a clean slate.
    public static func shouldStartFresh(
        text: String,
        lastModified: Date?,
        now: Date,
        calendar: Calendar = .current
    ) -> Bool {
        guard let lastModified, !isBlank(text) else {
            return false
        }
        return calendar.startOfDay(for: lastModified) < calendar.startOfDay(for: now)
    }

    public static func isBlank(_ text: String) -> Bool {
        text.allSatisfy(\.isWhitespace)
    }
}

/// Stores each stashed note as its own UTF-8 Markdown file named by date, e.g.
/// `2026-12-21 091503.md`, so the folder stays readable in Finder.
public struct FileNoteStash: NoteStash {
    public static let directoryName = "Stash"

    public let directoryURL: URL
    private let fileManager: FileManager

    public init(directoryURL: URL, fileManager: FileManager = .default) {
        self.directoryURL = directoryURL
        self.fileManager = fileManager
    }

    public static func directoryURL(inApplicationSupportDirectory supportDirectory: URL) -> URL {
        supportDirectory
            .appendingPathComponent(PromptPadDocumentStore.appDirectoryName, isDirectory: true)
            .appendingPathComponent(directoryName, isDirectory: true)
    }

    @discardableResult
    public func stash(_ text: String, date: Date) throws -> StashedNote? {
        guard !NoteStashPolicy.isBlank(text) else {
            return nil
        }
        try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)

        let baseName = Self.fileNameFormatter.string(from: date)
        var name = "\(baseName).md"
        var suffix = 2
        while fileManager.fileExists(atPath: directoryURL.appendingPathComponent(name).path) {
            name = "\(baseName)-\(suffix).md"
            suffix += 1
        }

        let fileURL = directoryURL.appendingPathComponent(name, isDirectory: false)
        try text.write(to: fileURL, atomically: true, encoding: .utf8)
        try? fileManager.setAttributes([.modificationDate: date], ofItemAtPath: fileURL.path)
        return StashedNote(id: name, date: date, text: text)
    }

    public func notes() throws -> [StashedNote] {
        guard fileManager.fileExists(atPath: directoryURL.path) else {
            return []
        }
        let urls = try fileManager.contentsOfDirectory(
            at: directoryURL,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        )
        return urls
            .filter { $0.pathExtension == "md" }
            .compactMap { url -> StashedNote? in
                guard let text = try? String(contentsOf: url, encoding: .utf8) else {
                    return nil
                }
                let name = url.lastPathComponent
                let date = Self.date(fromFileName: name)
                    ?? (try? url.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate
                    ?? .distantPast
                return StashedNote(id: name, date: date, text: text)
            }
            .sorted { ($0.date, $0.id) > ($1.date, $1.id) }
    }

    public func remove(_ note: StashedNote) throws {
        let url = fileURL(for: note)
        if fileManager.fileExists(atPath: url.path) {
            try fileManager.removeItem(at: url)
        }
    }

    public func fileURL(for note: StashedNote) -> URL {
        directoryURL.appendingPathComponent(note.id, isDirectory: false)
    }

    private static func date(fromFileName name: String) -> Date? {
        let stem = (name as NSString).deletingPathExtension
        return fileNameFormatter.date(from: String(stem.prefix(17)))
    }

    private static let fileNameFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd HHmmss"
        return formatter
    }()
}

public final class InMemoryNoteStash: NoteStash {
    public private(set) var stored: [StashedNote] = []

    public init() {}

    @discardableResult
    public func stash(_ text: String, date: Date) throws -> StashedNote? {
        guard !NoteStashPolicy.isBlank(text) else {
            return nil
        }
        let note = StashedNote(id: UUID().uuidString, date: date, text: text)
        stored.append(note)
        return note
    }

    public func notes() throws -> [StashedNote] {
        stored.reversed()
    }

    public func remove(_ note: StashedNote) throws {
        stored.removeAll { $0.id == note.id }
    }
}
