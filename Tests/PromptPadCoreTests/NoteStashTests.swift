import Foundation
import XCTest
@testable import PromptPadCore

final class NoteStashTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Singapore")!
        return calendar
    }()

    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    // MARK: Policy

    func testStartsFreshWheneverThereIsText() {
        XCTAssertTrue(NoteStashPolicy.shouldStartFresh(text: "notes from five minutes ago"))
    }

    func testNothingToStashWhenTextIsBlank() {
        XCTAssertFalse(NoteStashPolicy.shouldStartFresh(text: ""))
        XCTAssertFalse(NoteStashPolicy.shouldStartFresh(text: " \n\n\t"))
    }

    // MARK: Model

    func testStartFreshStashesTextUnderItsLastEditedDateAndClearsEditor() throws {
        let persistence = StubPersistence(text: "earlier prompt")
        let stash = InMemoryNoteStash()
        let model = try PromptEditorModel(loadingFrom: persistence)

        let started = try model.startFresh(lastModified: date(22, 8, 55), now: date(22, 9), stash: stash)

        XCTAssertTrue(started)
        XCTAssertEqual(model.text, "")
        XCTAssertEqual(persistence.text, "")
        let notes = try stash.notes()
        XCTAssertEqual(notes.map(\.text), ["earlier prompt"])
        XCTAssertEqual(notes.map(\.date), [date(22, 8, 55)])
    }

    func testStartFreshFallsBackToNowWhenLastEditUnknown() throws {
        let stash = InMemoryNoteStash()
        let model = PromptEditorModel(text: "x", persistence: StubPersistence(text: "x"))

        try model.startFresh(lastModified: nil, now: date(22, 9), stash: stash)

        XCTAssertEqual(try stash.notes().map(\.date), [date(22, 9)])
    }

    func testStartFreshWithEmptyPageStashesNothing() throws {
        let stash = InMemoryNoteStash()
        let model = PromptEditorModel(text: "  \n", persistence: StubPersistence(text: "  \n"))

        XCTAssertFalse(try model.startFresh(lastModified: date(22, 8), now: date(22, 9), stash: stash))
        XCTAssertTrue(try stash.notes().isEmpty)
    }

    func testStashAndClearKeepsTextWhenStashFails() {
        let persistence = StubPersistence(text: "precious")
        let model = PromptEditorModel(text: "precious", persistence: persistence)

        XCTAssertThrowsError(try model.stashAndClear(into: FailingStash(), date: date(22, 9)))
        XCTAssertEqual(model.text, "precious")
        XCTAssertEqual(persistence.text, "precious")
    }

    func testStashAndClearResetsSelection() throws {
        let model = PromptEditorModel(
            text: "abc", selection: EditorSelection(location: 1, length: 2), persistence: StubPersistence()
        )
        try model.stashAndClear(into: InMemoryNoteStash(), date: date(22, 9))
        XCTAssertEqual(model.selection, .zero)
    }

    func testRestoreSwapsNoteInAndStashesCurrentText() throws {
        let persistence = StubPersistence()
        let stash = InMemoryNoteStash()
        let old = try XCTUnwrap(try stash.stash("old idea", date: date(20, 9)))
        let model = PromptEditorModel(text: "today", persistence: persistence)

        try model.restore(old, from: stash, date: date(22, 9))

        XCTAssertEqual(model.text, "old idea")
        XCTAssertEqual(persistence.text, "old idea")
        XCTAssertEqual(try stash.notes().map(\.text), ["today"])
    }

    // MARK: File stash

    func testFileStashRoundTripsNewestFirstWithoutOverwriting() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("NoteStashTests-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let stash = FileNoteStash(directoryURL: directory)

        try stash.stash("older", date: date(20, 9))
        try stash.stash("newer", date: date(21, 9))
        try stash.stash("same second", date: date(21, 9))
        XCTAssertNil(try stash.stash("   \n", date: date(21, 10)))

        let notes = try stash.notes()
        XCTAssertEqual(notes.count, 3)
        XCTAssertEqual(Set(notes.prefix(2).map(\.text)), ["newer", "same second"])
        XCTAssertEqual(notes.last?.text, "older")
        XCTAssertTrue(notes.allSatisfy { $0.id.hasSuffix(".md") })
    }

    func testFileStashRemoveDeletesOnlyThatNote() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("NoteStashTests-rm-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let stash = FileNoteStash(directoryURL: directory)
        let keep = try XCTUnwrap(try stash.stash("keep", date: date(20, 9)))
        let drop = try XCTUnwrap(try stash.stash("drop", date: date(21, 9)))

        try stash.remove(drop)

        XCTAssertEqual(try stash.notes(), [keep])
    }

    func testFileStashIsEmptyBeforeFirstUse() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("NoteStashTests-missing-\(UUID().uuidString)", isDirectory: true)
        XCTAssertEqual(try FileNoteStash(directoryURL: directory).notes(), [])
    }

    func testStashedNoteTitleIsFirstNonEmptyLine() {
        let note = StashedNote(id: "x", date: .distantPast, text: "\n\n  # Plan for Monday  \nbody")
        XCTAssertEqual(note.title, "# Plan for Monday")
    }

    func testFilePersistenceReportsLastModified() throws {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("NoteStashTests-doc-\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let persistence = FileEditorPersistence(fileURL: directory.appendingPathComponent("prompt.txt"))

        XCTAssertNil(persistence.lastModified())
        try persistence.saveText("hello")
        XCTAssertNotNil(persistence.lastModified())
    }
}

private final class StubPersistence: EditorPersistence {
    var text: String
    init(text: String = "") { self.text = text }
    func loadText() throws -> String { text }
    func saveText(_ text: String) throws { self.text = text }
}

private struct FailingStash: NoteStash {
    struct Failure: Error {}
    func stash(_ text: String, date: Date) throws -> StashedNote? { throw Failure() }
    func notes() throws -> [StashedNote] { [] }
    func remove(_ note: StashedNote) throws {}
}
