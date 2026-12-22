import PromptPadCore
import SwiftUI
import UniformTypeIdentifiers

@main
struct PromptPadApp: App {
    var body: some Scene {
        #if os(macOS)
        Window(PromptPadStyle.appName, id: "primary-editor") {
            EditorWindow()
                .frame(minWidth: 720, minHeight: 520)
        }
        .defaultSize(width: 920, height: 680)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .newItem) {}
        }
        #else
        WindowGroup {
            EditorWindow()
        }
        #endif
    }
}

private struct EditorWindow: View {
    @StateObject private var editor: PromptEditorModel
    @State private var exportError: ExportError?
    @State private var importError: ImportError?
    @State private var pendingImportDocument: PromptDocument?
    @State private var isConfirmingImport = false
    @State private var isImporting = false
    @State private var isExporting = false
    @State private var exportDocument = PromptDocument(text: "")
    @State private var exportFormat: PromptExportFormat = .markdown
    @State private var isCrumpling = false
    @State private var stashedNotes: [StashedNote] = []
    @State private var stashError: StashError?
    private let stash: NoteStash
    private let stashDirectory: URL?

    init() {
        let setup = Self.makeEditorSetup()
        _editor = StateObject(wrappedValue: setup.editor)
        stash = setup.stash
        stashDirectory = setup.stashDirectory
    }

    var body: some View {
        ZStack {
            editorBackgroundColor
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Spacer()

                    StashMenu(
                        notes: stashedNotes,
                        stashDirectory: stashDirectory,
                        onRestore: restoreStashedNote
                    )
                    .padding(.top, 18)
                    .padding(.trailing, 14)

                    Button {
                        isImporting = true
                    } label: {
                        NavbarLabel(title: "Import", systemImage: "square.and.arrow.down")
                    }
                    .buttonStyle(.plain)
                    .help("Import")
                    .padding(.top, 18)
                    .padding(.trailing, 14)

                    Menu {
                        Button("Markdown...") {
                            exportCurrentPrompt(as: .markdown)
                        }
                        Button("Plain Text...") {
                            exportCurrentPrompt(as: .plainText)
                        }
                    } label: {
                        NavbarLabel(title: "Export", systemImage: "square.and.arrow.up", showsMenuIndicator: true)
                    }
                    .navbarMenuStyle()
                    .help("Export")
                    .padding(.top, 18)
                    .padding(.trailing, 14)

                    DisplayModeToggle(mode: $editor.displayMode)
                    .padding(.top, 18)
                    .padding(.trailing, 22)
                }

                Group {
                    switch editor.displayMode {
                    case .edit:
                        PromptEditorView(text: $editor.text, selection: $editor.selection)
                    case .preview:
                        StructuredMarkdownPreviewView(markdown: editor.text)
                    }
                }
                .modifier(CrumpleIntoBin(isCrumpling: isCrumpling))
                .overlay {
                    if editor.displayMode == .edit && editor.text.isEmpty && !isCrumpling {
                        EmptyPagePrompt()
                            .transition(.opacity)
                    }
                }
                .animation(.easeInOut(duration: 0.35), value: editor.text.isEmpty)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            DustbinButton(isEnabled: !NoteStashPolicy.isBlank(editor.text) && !isCrumpling) {
                throwPageInBin()
            }
            .padding(18)
        }
        .onAppear(perform: refreshStashedNotes)
        .alert(item: $stashError) { error in
            Alert(
                title: Text("Couldn't Stash Notes"),
                message: Text("Your text was left in place. \(error.message)"),
                dismissButton: .default(Text("OK"))
            )
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .onChange(of: editor.text) {
            try? editor.save()
        }
        .alert(item: $exportError) { error in
            Alert(
                title: Text("Export Failed"),
                message: Text(error.message),
                dismissButton: .default(Text("OK"))
            )
        }
        .fileImporter(
            isPresented: $isImporting,
            allowedContentTypes: PromptImportFormat.allCases.map(\.contentType),
            allowsMultipleSelection: false
        ) { result in
            handleImportSelection(result)
        }
        .fileExporter(
            isPresented: $isExporting,
            document: exportDocument,
            contentType: exportFormat.contentType,
            defaultFilename: exportFormat.defaultFileName
        ) { result in
            if case .failure(let error) = result {
                exportError = ExportError(message: error.localizedDescription)
            }
        }
        .alert("Replace Current Prompt?", isPresented: $isConfirmingImport, presenting: pendingImportDocument) { document in
            Button("Cancel", role: .cancel) {
                pendingImportDocument = nil
            }
            Button("Replace", role: .destructive) {
                importPrompt(document)
                pendingImportDocument = nil
            }
        } message: { _ in
            Text("Importing this file will replace the current prompt.")
        }
        .alert(item: $importError) { error in
            Alert(
                title: Text("Import Failed"),
                message: Text(error.message),
                dismissButton: .default(Text("OK"))
            )
        }
    }

    private struct EditorSetup {
        let editor: PromptEditorModel
        let stash: NoteStash
        let stashDirectory: URL?
    }

    private static func makeEditorSetup() -> EditorSetup {
        if let smokeFixture = previewSmokeFixture(for: ProcessInfo.processInfo.arguments) {
            // Smoke runs never touch the real document or the real stash.
            return EditorSetup(
                editor: PromptEditorModel(
                    text: smokeFixture,
                    displayMode: ProcessInfo.processInfo.arguments.contains(where: { ["--smoke-edit-mode", "--empty-page-smoke"].contains($0) })
                        ? .edit : .preview,
                    persistence: TransientEditorPersistence()
                ),
                stash: InMemoryNoteStash(),
                stashDirectory: nil
            )
        }

        let fileManager = FileManager.default

        do {
            let supportDirectory = try fileManager.url(
                for: .applicationSupportDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let documentURL = PromptPadDocumentStore.documentURL(
                inApplicationSupportDirectory: supportDirectory
            )
            let persistence = FileEditorPersistence(fileURL: documentURL, fileManager: fileManager)
            let stashDirectory = FileNoteStash.directoryURL(inApplicationSupportDirectory: supportDirectory)
            let stash = FileNoteStash(directoryURL: stashDirectory, fileManager: fileManager)
            let editor = (try? PromptEditorModel(loadingFrom: persistence))
                ?? PromptEditorModel(persistence: persistence)
            // Every launch opens empty: the previous page moves to the stash, never deleted.
            // If stashing fails the text stays on the page.
            try? editor.startFresh(
                lastModified: persistence.lastModified(),
                now: Date(),
                stash: stash
            )
            return EditorSetup(editor: editor, stash: stash, stashDirectory: stashDirectory)
        } catch {
            preconditionFailure("Unable to resolve Application Support storage: \(error)")
        }
    }

    private static func previewSmokeFixture(for arguments: [String]) -> String? {
        if arguments.contains("--empty-page-smoke") {
            return ""
        }
        if arguments.contains("--line-break-smoke") {
            return lineBreakSmokeFixture
        }
        if arguments.contains("--markdown-preview-smoke") {
            return markdownPreviewSmokeFixture
        }
        return nil
    }

    private func throwPageInBin() {
        guard !isCrumpling else { return }
        withAnimation(.easeIn(duration: DustbinAnimation.crumpleDuration)) {
            isCrumpling = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + DustbinAnimation.crumpleDuration) {
            do {
                try editor.stashAndClear(into: stash, date: Date())
            } catch {
                stashError = StashError(message: error.localizedDescription)
            }
            refreshStashedNotes()
            withAnimation(.easeOut(duration: 0.2)) {
                isCrumpling = false
            }
        }
    }

    private func restoreStashedNote(_ note: StashedNote) {
        do {
            try editor.restore(note, from: stash, date: Date())
            editor.displayMode = .edit
        } catch {
            stashError = StashError(message: error.localizedDescription)
        }
        refreshStashedNotes()
    }

    private func refreshStashedNotes() {
        stashedNotes = (try? stash.notes()) ?? []
    }

    private func exportCurrentPrompt(as format: PromptExportFormat) {
        exportFormat = format
        exportDocument = PromptDocument(text: editor.text, contentType: format.contentType)
        isExporting = true
    }

    private func handleImportSelection(_ result: Result<[URL], Error>) {
        do {
            guard let fileURL = try result.get().first else {
                return
            }

            let canAccessSecurityScopedResource = fileURL.startAccessingSecurityScopedResource()
            defer {
                if canAccessSecurityScopedResource {
                    fileURL.stopAccessingSecurityScopedResource()
                }
            }

            let document = PromptDocument(text: try PromptTextImport.read(from: fileURL))
            if editor.text.isEmpty {
                importPrompt(document)
            } else {
                pendingImportDocument = document
                isConfirmingImport = true
            }
        } catch {
            importError = ImportError(message: error.localizedDescription)
        }
    }

    private func importPrompt(_ document: PromptDocument) {
        do {
            editor.text = document.text
            try editor.save()
            editor.selection = .zero
            editor.displayMode = .edit
        } catch {
            importError = ImportError(message: error.localizedDescription)
        }
    }
}

/// Centred, very light invitation on an empty page; clicks pass through to the editor.
private struct EmptyPagePrompt: View {
    var body: some View {
        Text(PromptPadStyle.emptyPagePrompt)
            .font(.custom(PromptPadStyle.editorFontName, size: PromptPadStyle.emptyPagePromptFontSize))
            .foregroundStyle(Color.primary.opacity(PromptPadStyle.emptyPagePromptOpacity))
            .multilineTextAlignment(.center)
            .padding(.horizontal, PromptPadStyle.editorPadding)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private struct TransientEditorPersistence: EditorPersistence {
    func loadText() throws -> String { "" }
    func saveText(_ text: String) throws {}
}

private let markdownPreviewSmokeFixture = """
# PromptPad Markdown Preview

**Bold**, *italic*, ***combined***, ~~strikethrough~~, and `inline code`.

> A blockquote with a [link](https://example.com).

- Unordered item
  - Nested item
1. Ordered item
- [ ] Pending task
- [x] Completed task

```swift
let greeting = "Hello"

print(greeting)
```

| Syntax | Status |
| --- | --- |
| Preview | Working |

---

Hard break here\\
Next line with escaped \\*markers\\* and <https://example.com>.
"""

private let lineBreakSmokeFixture = """
[8:22 pm, 07/06/2026] Alif: Hey Carey
[8:22 pm, 07/06/2026] Alif: Alif (KKH) here
[8:26 am, 08/06/2026] Lzhc: Selamat Pagi Alif!
[8:27 am, 08/06/2026] Lzhc: I heard from Gabe that you were asking for my number. How may I help you?
"""

private var editorBackgroundColor: Color {
    #if os(macOS)
    Color(nsColor: .textBackgroundColor)
    #else
    Color(uiColor: .systemBackground)
    #endif
}

private struct ExportError: Identifiable {
    let id = UUID()
    let message: String
}

private struct StashError: Identifiable {
    let id = UUID()
    let message: String
}

private struct ImportError: Identifiable {
    let id = UUID()
    let message: String
}

private extension PromptExportFormat {
    var contentType: UTType {
        UTType(filenameExtension: fileExtension) ?? .plainText
    }
}

private extension PromptImportFormat {
    var contentType: UTType {
        UTType(filenameExtension: fileExtension) ?? .plainText
    }
}

private struct PromptDocument: FileDocument, Identifiable {
    static var readableContentTypes: [UTType] {
        PromptImportFormat.allCases.map(\.contentType)
    }

    let id = UUID()
    var text: String
    var contentType: UTType = .plainText

    init(text: String, contentType: UTType = .plainText) {
        self.text = text
        self.contentType = contentType
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents,
              let text = String(data: data, encoding: .utf8) else {
            throw CocoaError(.fileReadCorruptFile)
        }

        self.text = text
        self.contentType = configuration.contentType
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

private struct MarkdownPreviewView: View {
    let markdown: String

    var body: some View {
        ScrollView {
            Text(Self.renderedMarkdown(from: markdown))
                .font(.custom(PromptPadStyle.editorFontName, size: PromptPadStyle.editorFontSize))
                .foregroundStyle(.secondary)
                .lineSpacing(PromptPadStyle.editorLineSpacing)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(PromptPadStyle.editorPadding)
        }
        .accessibilityLabel("Markdown preview")
    }

    private static func renderedMarkdown(from markdown: String) -> AttributedString {
        do {
            return try AttributedString(
                markdown: markdown,
                options: AttributedString.MarkdownParsingOptions(
                    interpretedSyntax: .full
                )
            )
        } catch {
            return AttributedString(markdown)
        }
    }
}
