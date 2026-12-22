import PromptPadCore
#if os(macOS)
import AppKit
#elseif os(iOS)
import UIKit
#endif
import SwiftUI

struct PromptEditorView: View {
    @Binding var text: String
    @Binding var selection: EditorSelection

    var body: some View {
        PlainTextEditor(text: $text, selection: $selection)
            .accessibilityLabel("Prompt editor")
    }
}

#if os(macOS)
private struct PlainTextEditor: NSViewRepresentable {
    @Binding var text: String
    @Binding var selection: EditorSelection

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, selection: $selection)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = false
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true

        // TextKit 1: the current-line shading uses layout-manager temporary attributes,
        // which colour the display only and never touch the stored text.
        let textView = MarkdownTextView(usingTextLayoutManager: false)
        textView.delegate = context.coordinator
        textView.onApplyMarkdownBold = {
            context.coordinator.applyMarkdownBold()
        }
        textView.string = text
        textView.isEditable = true
        textView.isSelectable = true
        textView.isRichText = false
        textView.importsGraphics = false
        textView.allowsUndo = true
        textView.drawsBackground = false
        textView.textColor = Self.textColor
        textView.insertionPointColor = .clear  // MarkdownTextView draws its own pulsing bar
        textView.font = Self.editorFont()
        textView.defaultParagraphStyle = Self.paragraphStyle()
        textView.typingAttributes = Self.typingAttributes()
        textView.textContainerInset = NSSize(
            width: PromptPadStyle.editorPadding,
            height: PromptPadStyle.editorPadding
        )
        textView.textContainer?.lineFragmentPadding = 0
        textView.textContainer?.widthTracksTextView = true
        textView.textContainer?.containerSize = NSSize(
            width: scrollView.contentSize.width,
            height: .greatestFiniteMagnitude
        )
        textView.minSize = NSSize(width: 0, height: scrollView.contentSize.height)
        textView.maxSize = NSSize(
            width: CGFloat.greatestFiniteMagnitude,
            height: CGFloat.greatestFiniteMagnitude
        )
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.autoresizingMask = [.width]

        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false
        textView.isAutomaticSpellingCorrectionEnabled = false
        textView.isAutomaticDataDetectionEnabled = false
        textView.enabledTextCheckingTypes = 0

        scrollView.documentView = textView
        context.coordinator.textView = textView
        context.coordinator.requestFocusIfNeeded()
        context.coordinator.updateActiveLine(in: textView)

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else {
            return
        }

        context.coordinator.text = $text
        context.coordinator.selection = $selection

        if textView.string != text {
            let selectedRange = textView.selectedRange()
            textView.string = text
            textView.setSelectedRange(Self.clampedRange(selectedRange, textLength: textView.string.utf16.count))
        }

        let expectedRange = NSRange(location: selection.location, length: selection.length)
        let clampedRange = Self.clampedRange(expectedRange, textLength: textView.string.utf16.count)
        if textView.selectedRange() != clampedRange {
            textView.setSelectedRange(clampedRange)
        }

        context.coordinator.updateActiveLine(in: textView)
        context.coordinator.requestFocusIfNeeded()
    }

    static let textColor = NSColor.labelColor.withAlphaComponent(PromptPadStyle.editorTextOpacity)
    static let activeLineColor = NSColor.labelColor.withAlphaComponent(PromptPadStyle.editorActiveLineOpacity)

    private static func editorFont() -> NSFont {
        NSFont(name: PromptPadStyle.editorFontName, size: PromptPadStyle.editorFontSize)
            ?? PromptPadStyle.editorFontFallbacks.lazy.compactMap {
                NSFont(name: $0, size: PromptPadStyle.editorFontSize)
            }.first
            ?? .systemFont(ofSize: PromptPadStyle.editorFontSize)
    }

    private static func paragraphStyle() -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = PromptPadStyle.editorLineSpacing
        return style
    }

    private static func typingAttributes() -> [NSAttributedString.Key: Any] {
        [
            .font: editorFont(),
            .foregroundColor: textColor,
            .paragraphStyle: paragraphStyle()
        ]
    }

    private static func clampedRange(_ range: NSRange, textLength: Int) -> NSRange {
        let location = min(max(0, range.location), textLength)
        let length = min(max(0, range.length), textLength - location)
        return NSRange(location: location, length: length)
    }

    @MainActor
    final class Coordinator: NSObject, NSTextViewDelegate {
        var text: Binding<String>
        var selection: Binding<EditorSelection>
        weak var textView: NSTextView?
        private var didRequestInitialFocus = false

        init(text: Binding<String>, selection: Binding<EditorSelection>) {
            self.text = text
            self.selection = selection
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else {
                return
            }

            text.wrappedValue = textView.string
            updateSelection(from: textView)
            updateActiveLine(in: textView)
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else {
                return
            }

            updateSelection(from: textView)
            updateActiveLine(in: textView)
        }

        /// Light grey everywhere, darker grey on the cursor's line — display-only colouring.
        func updateActiveLine(in textView: NSTextView) {
            guard let layoutManager = textView.layoutManager else {
                return
            }
            let fullRange = NSRange(location: 0, length: (textView.string as NSString).length)
            layoutManager.removeTemporaryAttribute(.foregroundColor, forCharacterRange: fullRange)

            let range = textView.selectedRange()
            let activeRange = EditorLineFocus.activeLineRange(
                in: textView.string,
                selection: EditorSelection(location: range.location, length: range.length)
            )
            if activeRange.length > 0 {
                layoutManager.addTemporaryAttribute(
                    .foregroundColor,
                    value: PlainTextEditor.activeLineColor,
                    forCharacterRange: activeRange
                )
            }
        }

        func requestFocusIfNeeded() {
            guard !didRequestInitialFocus, let textView else {
                return
            }

            DispatchQueue.main.async { [weak self, weak textView] in
                guard let self, let textView, !self.didRequestInitialFocus else {
                    return
                }

                if textView.window?.makeFirstResponder(textView) == true {
                    self.didRequestInitialFocus = true
                }
            }
        }

        func applyMarkdownBold() {
            guard let textView else {
                return
            }

            updateSelection(from: textView)
            let edit = MarkdownBoldEdit.apply(
                to: textView.string,
                selection: selection.wrappedValue
            )
            textView.string = edit.text
            textView.setSelectedRange(
                NSRange(location: edit.selection.location, length: edit.selection.length)
            )
            text.wrappedValue = edit.text
            selection.wrappedValue = edit.selection
        }

        private func updateSelection(from textView: NSTextView) {
            let range = textView.selectedRange()
            let editorSelection = EditorSelection(location: range.location, length: range.length)
            if selection.wrappedValue != editorSelection {
                selection.wrappedValue = editorSelection
            }
        }
    }
}

private final class MarkdownTextView: NSTextView {
    var onApplyMarkdownBold: (() -> Void)?

    // MARK: Pulsing bar cursor
    // The system caret is hidden (insertionPointColor = .clear); this layer-backed view replaces
    // it with a thick grey bar that fades in and out.

    private let caretView: NSView = {
        let view = NSView()
        view.wantsLayer = true
        view.isHidden = true
        return view
    }()
    private var lastCaretFrame: NSRect = .zero

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if caretView.superview == nil {
            addSubview(caretView)
        }
        NotificationCenter.default.removeObserver(self, name: NSWindow.didBecomeKeyNotification, object: nil)
        NotificationCenter.default.removeObserver(self, name: NSWindow.didResignKeyNotification, object: nil)
        if let window {
            for name in [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification] {
                NotificationCenter.default.addObserver(
                    self, selector: #selector(windowKeyStateChanged), name: name, object: window
                )
            }
        }
        updateCaretColor()
        updateCaret(restartPulse: true)
    }

    @objc private func windowKeyStateChanged() {
        updateCaret(restartPulse: true)
    }

    override func becomeFirstResponder() -> Bool {
        let accepted = super.becomeFirstResponder()
        updateCaret(restartPulse: true)
        return accepted
    }

    override func resignFirstResponder() -> Bool {
        let resigned = super.resignFirstResponder()
        updateCaret(restartPulse: true)
        return resigned
    }

    override func setSelectedRanges(
        _ ranges: [NSValue], affinity: NSSelectionAffinity, stillSelecting: Bool
    ) {
        super.setSelectedRanges(ranges, affinity: affinity, stillSelecting: stillSelecting)
        updateCaret(restartPulse: true)
    }

    override func didChangeText() {
        super.didChangeText()
        updateCaret(restartPulse: true)
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateCaretColor()
    }

    private func updateCaretColor() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            caretView.layer?.backgroundColor = NSColor.labelColor
                .withAlphaComponent(PromptPadStyle.caretOpacity).cgColor
        }
    }

    override func layout() {
        super.layout()
        updateCaret(restartPulse: false)
    }

    /// Positions the bar now and again on the next run-loop turn: inset/width changes and
    /// edits can leave TextKit's layout one pass behind, which would strand the bar.
    private func updateCaret(restartPulse: Bool) {
        positionCaret(restartPulse: restartPulse)
        DispatchQueue.main.async { [weak self] in
            self?.positionCaret(restartPulse: false)
        }
    }

    private func positionCaret(restartPulse: Bool) {
        guard let window else {
            caretView.isHidden = true
            return
        }
        let selection = selectedRange()
        let visible = selection.length == 0 && window.isKeyWindow && window.firstResponder === self
        caretView.isHidden = !visible
        guard visible else {
            caretView.layer?.removeAnimation(forKey: "pulse")
            return
        }

        let frame = caretRect(at: selection.location)
        if frame != lastCaretFrame {
            caretView.frame = frame
        }
        if frame != lastCaretFrame || restartPulse || caretView.layer?.animation(forKey: "pulse") == nil {
            lastCaretFrame = frame
            startPulse()
        }
    }

    /// Fully visible right after the cursor moves (like the system caret), then a slow fade
    /// out and back, forever. Steady when Reduce Motion is on.
    private func startPulse() {
        guard let layer = caretView.layer else { return }
        layer.removeAnimation(forKey: "pulse")
        layer.opacity = 1
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }

        let pulse = CABasicAnimation(keyPath: "opacity")
        pulse.fromValue = 1
        pulse.toValue = PromptPadStyle.caretPulseMinimumOpacity
        pulse.duration = PromptPadStyle.caretPulseHalfPeriod
        pulse.autoreverses = true
        pulse.repeatCount = .infinity
        pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        pulse.beginTime = CACurrentMediaTime() + 0.5  // hold solid briefly after each move
        layer.add(pulse, forKey: "pulse")
    }

    /// Caret rectangle in view coordinates for an insertion point at `location` (TextKit 1).
    private func caretRect(at location: Int) -> NSRect {
        guard let layoutManager, let textContainer else { return .zero }
        layoutManager.ensureLayout(for: textContainer)

        let text = string as NSString
        let lineHeight = layoutManager.defaultLineHeight(
            for: font ?? .systemFont(ofSize: PromptPadStyle.editorFontSize)
        )
        var x: CGFloat = 0
        var y: CGFloat = 0
        let endsWithNewline = text.length > 0
            && [0x0A, 0x0D].contains(text.character(at: text.length - 1))

        if text.length == 0 || (location >= text.length && endsWithNewline) {
            let extra = layoutManager.extraLineFragmentRect
            x = extra.minX
            y = extra.minY
        } else {
            let characterIndex = min(location, text.length - 1)
            let glyphIndex = layoutManager.glyphIndexForCharacter(at: characterIndex)
            let lineRect = layoutManager.lineFragmentRect(forGlyphAt: glyphIndex, effectiveRange: nil)
            let glyphRect = layoutManager.boundingRect(
                forGlyphRange: NSRange(location: glyphIndex, length: 1), in: textContainer
            )
            y = lineRect.minY
            x = location >= text.length ? glyphRect.maxX : glyphRect.minX
        }

        let origin = textContainerOrigin
        return NSRect(
            x: (origin.x + x).rounded(),
            y: (origin.y + y).rounded(),
            width: PromptPadStyle.caretWidth,
            height: lineHeight.rounded()
        )
    }

    /// Keep the text in a centred column as the window resizes.
    override func setFrameSize(_ newSize: NSSize) {
        let inset = NSSize(
            width: PromptPadStyle.editorHorizontalInset(forWidth: newSize.width),
            height: PromptPadStyle.editorPadding
        )
        if textContainerInset != inset {
            textContainerInset = inset
        }
        super.setFrameSize(newSize)
        updateCaret(restartPulse: false)
    }

    /// "-" then space at the start of a line becomes "‣ ". Routed through insertText with a
    /// replacement range so it is one undoable edit and delegates see a normal text change.
    override func insertText(_ string: Any, replacementRange: NSRange) {
        let typed = (string as? String) ?? (string as? NSAttributedString)?.string
        let selected = selectedRange()
        if typed == " ", replacementRange.location == NSNotFound, selected.length == 0,
           let dash = BulletAutoformat.dashRangeToReplace(in: self.string, cursor: selected.location) {
            super.insertText(BulletAutoformat.bullet + " ", replacementRange: dash)
            return
        }
        super.insertText(string, replacementRange: replacementRange)
    }

    override func keyDown(with event: NSEvent) {
        if event.isCommandB {
            onApplyMarkdownBold?()
            return
        }

        super.keyDown(with: event)
    }
}

private extension NSEvent {
    var isCommandB: Bool {
        let flags = modifierFlags.intersection(.deviceIndependentFlagsMask)
        return flags.subtracting([.capsLock, .numericPad, .function]) == .command
            && charactersIgnoringModifiers?.lowercased() == "b"
    }
}
#elseif os(iOS)
private struct PlainTextEditor: UIViewRepresentable {
    @Binding var text: String
    @Binding var selection: EditorSelection

    func makeCoordinator() -> Coordinator {
        Coordinator(text: $text, selection: $selection)
    }

    func makeUIView(context: Context) -> UITextView {
        let textView = ColumnTextView()
        textView.delegate = context.coordinator
        textView.text = text
        textView.backgroundColor = .clear
        textView.textColor = Self.textColor
        textView.tintColor = .label
        textView.font = Self.editorFont()
        textView.typingAttributes = Self.typingAttributes()
        textView.textContainerInset = UIEdgeInsets(
            top: PromptPadStyle.editorPadding,
            left: PromptPadStyle.editorPadding,
            bottom: PromptPadStyle.editorPadding,
            right: PromptPadStyle.editorPadding
        )
        textView.textContainer.lineFragmentPadding = 0
        textView.autocorrectionType = .no
        textView.autocapitalizationType = .none
        textView.smartQuotesType = .no
        textView.smartDashesType = .no
        textView.smartInsertDeleteType = .no
        textView.keyboardDismissMode = .interactive
        textView.alwaysBounceVertical = true
        context.coordinator.textView = textView
        context.coordinator.requestFocusIfNeeded()
        context.coordinator.updateActiveLine(in: textView)
        return textView
    }

    func updateUIView(_ textView: UITextView, context: Context) {
        context.coordinator.text = $text
        context.coordinator.selection = $selection

        if textView.text != text {
            let selectedRange = textView.selectedRange
            textView.text = text
            textView.selectedRange = Self.clampedRange(selectedRange, textLength: textView.text.utf16.count)
        }

        let expectedRange = NSRange(location: selection.location, length: selection.length)
        let clampedRange = Self.clampedRange(expectedRange, textLength: textView.text.utf16.count)
        if textView.selectedRange != clampedRange {
            textView.selectedRange = clampedRange
        }

        context.coordinator.updateActiveLine(in: textView)
        context.coordinator.requestFocusIfNeeded()
    }

    static let textColor = UIColor.label.withAlphaComponent(PromptPadStyle.editorTextOpacity)
    static let activeLineColor = UIColor.label.withAlphaComponent(PromptPadStyle.editorActiveLineOpacity)

    private static func editorFont() -> UIFont {
        UIFont(name: PromptPadStyle.editorFontName, size: PromptPadStyle.editorFontSize)
            ?? PromptPadStyle.editorFontFallbacks.lazy.compactMap {
                UIFont(name: $0, size: PromptPadStyle.editorFontSize)
            }.first
            ?? .preferredFont(forTextStyle: .title3)
    }

    private static func paragraphStyle() -> NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.lineSpacing = PromptPadStyle.editorLineSpacing
        return style
    }

    private static func typingAttributes() -> [NSAttributedString.Key: Any] {
        [
            .font: editorFont(),
            .foregroundColor: textColor,
            .paragraphStyle: paragraphStyle()
        ]
    }

    private static func clampedRange(_ range: NSRange, textLength: Int) -> NSRange {
        let location = min(max(0, range.location), textLength)
        let length = min(max(0, range.length), textLength - location)
        return NSRange(location: location, length: length)
    }

    /// Keeps the text in a centred column as the view resizes.
    final class ColumnTextView: UITextView {
        override func layoutSubviews() {
            let side = PromptPadStyle.editorHorizontalInset(forWidth: bounds.width)
            let inset = UIEdgeInsets(
                top: PromptPadStyle.editorPadding, left: side,
                bottom: PromptPadStyle.editorPadding, right: side
            )
            if textContainerInset != inset {
                textContainerInset = inset
            }
            super.layoutSubviews()
        }
    }

    @MainActor
    final class Coordinator: NSObject, UITextViewDelegate {
        var text: Binding<String>
        var selection: Binding<EditorSelection>
        weak var textView: UITextView?
        private var didRequestInitialFocus = false

        init(text: Binding<String>, selection: Binding<EditorSelection>) {
            self.text = text
            self.selection = selection
        }

        func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText replacement: String) -> Bool {
            guard replacement == " ", range.length == 0,
                  let dash = BulletAutoformat.dashRangeToReplace(in: textView.text, cursor: range.location),
                  let start = textView.position(from: textView.beginningOfDocument, offset: dash.location),
                  let end = textView.position(from: start, offset: dash.length),
                  let dashRange = textView.textRange(from: start, to: end) else {
                return true
            }
            textView.replace(dashRange, withText: BulletAutoformat.bullet + " ")
            return false
        }

        func textViewDidChange(_ textView: UITextView) {
            text.wrappedValue = textView.text
            updateSelection(from: textView)
            updateActiveLine(in: textView)
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            updateSelection(from: textView)
            updateActiveLine(in: textView)
        }

        /// UIKit has no temporary attributes; recolouring the storage changes attributes only,
        /// never the characters, and the plain-text binding ignores attributes.
        func updateActiveLine(in textView: UITextView) {
            let storage = textView.textStorage
            let fullRange = NSRange(location: 0, length: storage.length)
            let range = textView.selectedRange
            let activeRange = EditorLineFocus.activeLineRange(
                in: textView.text,
                selection: EditorSelection(location: range.location, length: range.length)
            )
            storage.beginEditing()
            storage.addAttribute(.foregroundColor, value: PlainTextEditor.textColor, range: fullRange)
            if activeRange.length > 0 {
                storage.addAttribute(.foregroundColor, value: PlainTextEditor.activeLineColor, range: activeRange)
            }
            storage.endEditing()
        }

        func requestFocusIfNeeded() {
            guard !didRequestInitialFocus, let textView else {
                return
            }

            DispatchQueue.main.async { [weak self, weak textView] in
                guard let self, let textView, !self.didRequestInitialFocus else {
                    return
                }

                if textView.window != nil {
                    textView.becomeFirstResponder()
                    self.didRequestInitialFocus = true
                }
            }
        }

        private func updateSelection(from textView: UITextView) {
            let range = textView.selectedRange
            let editorSelection = EditorSelection(location: range.location, length: range.length)
            if selection.wrappedValue != editorSelection {
                selection.wrappedValue = editorSelection
            }
        }
    }
}
#endif
