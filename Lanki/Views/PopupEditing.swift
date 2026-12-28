import AppKit
import SwiftUI

// MARK: - Flow layout for synonym chips

/// Wraps chips onto new lines with equal horizontal/vertical spacing.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var widest: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: maxWidth.isFinite ? maxWidth : widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > bounds.width {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            subview.place(
                at: CGPoint(x: bounds.minX + x, y: bounds.minY + y),
                proposal: ProposedViewSize(size)
            )
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Editor buttons (Cancel / Cancel esc / Done)

struct EditorButtonStyle: ButtonStyle {
    enum Kind { case secondary, primary }
    var kind: Kind
    var width: CGFloat
    var disabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: kind == .primary ? .semibold : .regular))
            .foregroundStyle(.white)
            .frame(width: width, height: 26)
            .background {
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(kind == .primary ? PopupTheme.cta : PopupTheme.editSecondaryButton)
            }
            .opacity(disabled ? 0.45 : (configuration.isPressed ? 0.85 : 1))
    }
}

// MARK: - Text editor used inside edit blocks

/// Self-editing AppKit text view for the edit blocks. `Return` commits (unless
/// Shift is held in multiline mode, which inserts a newline); Escape cancels.
struct EditorTextView: NSViewRepresentable {
    @Binding var text: String
    var font: NSFont
    var color: NSColor
    var lineSpacing: CGFloat = 0
    var multiline: Bool = false
    var onCommit: () -> Void
    var onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    private func paragraphStyle() -> NSParagraphStyle? {
        guard lineSpacing > 0 else { return nil }
        let style = NSMutableParagraphStyle()
        style.lineSpacing = lineSpacing
        return style
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        guard let editor = scroll.documentView as? NSTextView else {
            return scroll
        }
        editor.delegate = context.coordinator
        editor.font = font
        editor.textColor = color
        editor.insertionPointColor = color
        var attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        if let style = paragraphStyle() { attributes[.paragraphStyle] = style }
        editor.typingAttributes = attributes
        editor.defaultParagraphStyle = paragraphStyle()
        editor.string = text
        if !text.isEmpty {
            editor.textStorage?.setAttributes(attributes, range: NSRange(location: 0, length: text.utf16.count))
        }
        editor.isRichText = false
        editor.importsGraphics = false
        editor.drawsBackground = false
        editor.isEditable = true
        editor.isSelectable = true
        editor.allowsUndo = true
        editor.textContainerInset = .zero
        editor.textContainer?.lineFragmentPadding = 0
        editor.isHorizontallyResizable = false
        editor.isVerticallyResizable = true
        editor.textContainer?.widthTracksTextView = true
        editor.textContainer?.lineBreakMode = .byWordWrapping

        scroll.borderType = .noBorder
        scroll.drawsBackground = false
        scroll.hasHorizontalScroller = false
        scroll.hasVerticalScroller = multiline
        scroll.autohidesScrollers = true
        scroll.documentView = editor
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let editor = scroll.documentView as? NSTextView else { return }
        editor.font = font
        editor.textColor = color
        editor.insertionPointColor = color
        var attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color
        ]
        if let style = paragraphStyle() { attributes[.paragraphStyle] = style }
        editor.typingAttributes = attributes
        editor.defaultParagraphStyle = paragraphStyle()
        if editor.string != text, !editor.hasMarkedText() {
            editor.string = text
            if !text.isEmpty {
                editor.textStorage?.setAttributes(attributes, range: NSRange(location: 0, length: text.utf16.count))
            }
            editor.selectedRange = NSRange(location: editor.string.utf16.count, length: 0)
        }
        guard !context.coordinator.didFocus else { return }
        context.coordinator.didFocus = true
        DispatchQueue.main.async {
            guard let window = editor.window else { return }
            if !window.isKeyWindow {
                (window as? PopupPanel)?.allowsKey = true
                window.makeKey()
            }
            window.makeFirstResponder(editor)
            editor.selectedRange = NSRange(location: editor.string.utf16.count, length: 0)
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSScrollView, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? 220,
               height: proposal.height ?? NSLayoutManager().defaultLineHeight(for: font))
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: EditorTextView
        var didFocus = false

        init(_ parent: EditorTextView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let editor = notification.object as? NSTextView else { return }
            if editor.string != parent.text {
                parent.text = editor.string
            }
        }

        func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
                DispatchQueue.main.async { self.parent.onCancel() }
                return true
            }
            if commandSelector == #selector(NSResponder.insertNewline(_:)), !textView.hasMarkedText() {
                // Shift+Return inserts a newline in multiline fields; plain
                // Return saves the field.
                if parent.multiline, NSEvent.modifierFlags.contains(.shift) {
                    return false
                }
                DispatchQueue.main.async { self.parent.onCommit() }
                return true
            }
            return false
        }
    }
}

// MARK: - Single-line input for adding synonyms

/// Single-line text input for the synonym editor: Return submits the typed
/// text, Backspace on an empty field removes the last chip.
struct SynonymInputView: NSViewRepresentable {
    @Binding var text: String
    var font: NSFont
    var color: NSColor
    var onSubmit: () -> Void
    var onDeleteLast: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView()
        guard let editor = scroll.documentView as? NSTextView else { return scroll }
        editor.delegate = context.coordinator
        editor.string = text
        editor.font = font
        editor.textColor = color
        editor.insertionPointColor = color
        editor.typingAttributes = [.font: font, .foregroundColor: color]
        editor.isRichText = false
        editor.importsGraphics = false
        editor.drawsBackground = false
        editor.isEditable = true
        editor.isSelectable = true
        editor.allowsUndo = true
        editor.textContainerInset = .zero
        editor.textContainer?.lineFragmentPadding = 0
        editor.isHorizontallyResizable = false
        editor.isVerticallyResizable = true
        editor.textContainer?.widthTracksTextView = true
        editor.textContainer?.maximumNumberOfLines = 1
        editor.textContainer?.lineBreakMode = .byClipping

        scroll.borderType = .noBorder
        scroll.drawsBackground = false
        scroll.hasHorizontalScroller = false
        scroll.hasVerticalScroller = false
        scroll.documentView = editor
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let editor = scroll.documentView as? NSTextView else { return }
        editor.font = font
        editor.textColor = color
        editor.insertionPointColor = color
        editor.typingAttributes = [.font: font, .foregroundColor: color]
        if editor.string != text, !editor.hasMarkedText() {
            editor.string = text
            editor.selectedRange = NSRange(location: editor.string.utf16.count, length: 0)
        }
        guard !context.coordinator.didFocus else { return }
        context.coordinator.didFocus = true
        DispatchQueue.main.async {
            guard let window = editor.window else { return }
            if !window.isKeyWindow {
                (window as? PopupPanel)?.allowsKey = true
                window.makeKey()
            }
            window.makeFirstResponder(editor)
            editor.selectedRange = NSRange(location: editor.string.utf16.count, length: 0)
        }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSScrollView, context: Context) -> CGSize? {
        CGSize(width: proposal.width ?? 220,
               height: proposal.height ?? NSLayoutManager().defaultLineHeight(for: font))
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: SynonymInputView
        var didFocus = false

        init(_ parent: SynonymInputView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let editor = notification.object as? NSTextView else { return }
            if editor.string != parent.text {
                parent.text = editor.string
            }
        }

        func textView(_ textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
            if commandSelector == #selector(NSResponder.insertNewline(_:)), !textView.hasMarkedText() {
                DispatchQueue.main.async { self.parent.onSubmit() }
                return true
            }
            if commandSelector == #selector(NSResponder.deleteBackward(_:)) {
                if textView.string.isEmpty {
                    DispatchQueue.main.async { self.parent.onDeleteLast() }
                    return true
                }
            }
            return false
        }
    }
}
