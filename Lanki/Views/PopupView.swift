import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// Reports the card's natural height so a compact (failed) card can size to it.
private struct CardHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

/// Spacing and sizing for the floating lookup card, in points.
private enum PopupMetrics {
    // Header
    static let headerTop: CGFloat = 7.5
    static let headerHeight: CGFloat = 28
    static let iconHitSize: CGFloat = 28
    static let headerTrailing: CGFloat = 9

    // Loaded content
    static let wordTop: CGFloat = 5.5
    static let wordToPhonetics: CGFloat = 3
    static let phoneticsToTranslation: CGFloat = 4.5
    static let translationToDivider: CGFloat = 17.4
    static let dividerToSectionTitle: CGFloat = 11.35
    static let sectionTitleToBody: CGFloat = 5.5
    static let sectionToDivider: CGFloat = 17.6
    static let synonymsToImage: CGFloat = 25.6
    static let imageToFooter: CGFloat = 14
    static let footerHeight: CGFloat = 54
    static let footerLeading: CGFloat = 18
    static let footerTrailing: CGFloat = 14

    // Editing
    static let translationToDefinitionEditor: CGFloat = 20.4
    static let definitionEditorToDivider: CGFloat = 8
    static let exampleToSynonymsEditor: CGFloat = 21.5
    static let synonymsEditorToImage: CGFloat = 16

    // Image
    static let imageHeight: CGFloat = 136
    static let imageRadius: CGFloat = 10
    static let ctaHeight: CGFloat = 30
    static let ctaRadius: CGFloat = 7.5
}

/// The floating card shown near the cursor. Renders the looked-up word with
/// pronunciation, translation, definition, example and an "Add to Anki" action.
struct PopupView: View {
    @StateObject var viewModel: PopupViewModel
    var onClose: () -> Void
    var onPinChange: (Bool) -> Void

    @State private var isPinned: Bool
    @State private var editing: EditableField?
    @State private var draft = ""
    @State private var isHoveringTranslation = false
    @State private var synonymChips: [String] = []
    @State private var synonymInput = ""

    private enum EditableField: Hashable { case word, translation, definition, example, synonyms }

    init(
        viewModel: PopupViewModel,
        isPinned: Bool = false,
        onPinChange: @escaping (Bool) -> Void = { _ in },
        onClose: @escaping () -> Void
    ) {
        _viewModel = StateObject(wrappedValue: viewModel)
        _isPinned = State(initialValue: isPinned)
        self.onPinChange = onPinChange
        self.onClose = onClose
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            switch viewModel.loadState {
            case .loading:
                loadingContent
                Spacer(minLength: 0)
                loadingFooter
            case .failed:
                failedContent
            case .loaded:
                loadedContent
                Spacer(minLength: 0)
                footer
            }
        }
        .frame(width: PopupTheme.width, height: isFailed ? nil : PopupTheme.height, alignment: .top)
        .popupGlassCard()
        .focusEffectDisabled()
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: CardHeightKey.self, value: proxy.size.height)
            }
        }
        .onPreferenceChange(CardHeightKey.self) { height in
            // Only the failed card is sized to its content; it is measured here.
            guard isFailed, height > 0 else { return }
            PopupWindowService.shared.setCardHeight(height)
        }
        .onReceive(viewModel.$loadState) { _ in
            if !isFailed { PopupWindowService.shared.setCardHeight(PopupTheme.height) }
        }
        .task { await viewModel.load() }
        .onExitCommand {
            if editing != nil {
                cancelEditing()
            } else if !isPinned {
                onClose()
            }
        }
        .onChange(of: editing) { _, new in
            PopupWindowService.shared.setTranslationEditing(new != nil)
        }
        .onReceive(NotificationCenter.default.publisher(for: .lankiEndTranslationEdit)) { _ in
            if editing != nil { cancelEditing() }
        }
        .onDisappear {
            PopupWindowService.shared.setTranslationEditing(false)
        }
    }

    private var isFailed: Bool {
        if case .failed = viewModel.loadState { return true }
        return false
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 0) {
            // Title and the empty stretch of the header are the drag surface.
            HStack(spacing: 0) {
                Text("Lanki")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(PopupTheme.secondaryText)
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity)
            .overlay(WindowDragHandle(enabled: !isPinned))
            .help(isPinned ? "Unpin to move" : "Drag to move")

            Button {
                isPinned.toggle()
                onPinChange(isPinned)
            } label: {
                Image(systemName: isPinned ? "pin.fill" : "pin")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(isPinned ? PopupTheme.accent : PopupTheme.secondaryText)
                    .frame(width: PopupMetrics.iconHitSize, height: PopupMetrics.iconHitSize)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(isPinned ? "Unpin" : "Pin")

            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(PopupTheme.secondaryText)
                    .frame(width: PopupMetrics.iconHitSize, height: PopupMetrics.iconHitSize)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Close")
        }
        .padding(.leading, PopupTheme.contentInset)
        .padding(.trailing, PopupMetrics.headerTrailing)
        .frame(height: PopupMetrics.headerHeight)
        .padding(.top, PopupMetrics.headerTop)
    }

    // MARK: - Loading (skeleton)

    private var loadingContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(viewModel.word)
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(PopupTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, PopupTheme.contentInset)
                .padding(.top, PopupMetrics.wordTop)

            skeletonBar(110, height: 14)
                .padding(.horizontal, PopupTheme.contentInset)
                .padding(.top, 9.5)
            skeletonBar(170, height: 30)
                .padding(.horizontal, PopupTheme.contentInset)
                .padding(.top, 14)

            sectionDivider.padding(.top, 16)
            loadingSection("Definition", widths: [nil, 223.5])
            sectionDivider.padding(.top, 6.5)
            loadingSection("Example", widths: [316.5, 172])
            sectionDivider.padding(.top, 6.5)
            loadingSection("Synonyms", widths: [292.5, 137.5])

            RoundedRectangle(cornerRadius: PopupMetrics.imageRadius, style: .continuous)
                .fill(PopupTheme.skeletonPhoto)
                .frame(height: PopupMetrics.imageHeight)
                .padding(.horizontal, PopupTheme.contentInset)
                .padding(.top, 14.5)
                .padding(.bottom, 38)
        }
    }

    private func loadingSection(_ title: String, widths: [CGFloat?]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            sectionTitle(title)
                .padding(.top, PopupMetrics.dividerToSectionTitle)
            skeletonBar(widths[0], height: 12).padding(.top, 9.7)
            skeletonBar(widths[1], height: 12).padding(.top, 8)
        }
        .padding(.horizontal, PopupTheme.contentInset)
    }

    private func skeletonBar(_ width: CGFloat?, height: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 5, style: .continuous)
            .fill(PopupTheme.skeleton)
            .frame(maxWidth: width ?? .infinity)
            .frame(height: height)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var loadingFooter: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(PopupTheme.footerDivider)
                .frame(height: PopupTheme.dividerHeight)
                .frame(maxWidth: .infinity)
            HStack(spacing: 0) {
                deckMenu
                Spacer(minLength: 8)
                HStack(spacing: 8) {
                    LoadingSpinner()
                    Text("Looking up...")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 14)
                .frame(height: PopupMetrics.ctaHeight)
                .background(
                    RoundedRectangle(cornerRadius: PopupMetrics.ctaRadius, style: .continuous)
                        .fill(PopupTheme.mutedButton)
                )
            }
            .padding(.leading, PopupMetrics.footerLeading)
            .padding(.trailing, PopupMetrics.footerTrailing)
            .frame(height: PopupMetrics.footerHeight)
        }
        .background { Rectangle().fill(PopupTheme.footer) }
    }

    // MARK: - Failure

    private var failedContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(viewModel.word)
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(PopupTheme.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text("Couldn’t load this word")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(PopupTheme.errorTitle)
                .padding(.top, 15)
            Text("Check your internet connection or API key.")
                .font(.system(size: 13))
                .foregroundStyle(PopupTheme.hintText)
                .padding(.top, 2.5)
            HStack(spacing: 0) {
                Spacer(minLength: 0)
                Button {
                    Task { await viewModel.load() }
                } label: {
                    Text("Try again")
                        .font(.system(size: 13, weight: .semibold))
                }
                .buttonStyle(FooterButtonStyle(muted: false))
            }
            .padding(.top, 20)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, PopupTheme.contentInset)
        .padding(.top, PopupMetrics.wordTop)
        .padding(.bottom, 17.5)
    }

    // MARK: - Loaded

    private var loadedContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            if editing == .word { wordEditorBlock } else { wordBlock }
            if editing == .translation { translationEditorBlock } else { translationBlock }

            if editing == .definition {
                definitionEditorBlock
                    .padding(.top, PopupMetrics.translationToDefinitionEditor)
                sectionDivider.padding(.top, PopupMetrics.definitionEditorToDivider)
            } else {
                sectionDivider.padding(.top, PopupMetrics.translationToDivider)
                definitionBlock
            }

            if editing == .example {
                exampleEditorBlock
                    .padding(.top, PopupMetrics.translationToDefinitionEditor)
                sectionDivider.padding(.top, PopupMetrics.definitionEditorToDivider)
            } else if editing == .definition {
                if !viewModel.example.isEmpty {
                    exampleBlock
                    sectionDivider.padding(.top, PopupMetrics.sectionToDivider)
                }
            } else if !viewModel.example.isEmpty {
                sectionDivider.padding(.top, PopupMetrics.sectionToDivider)
                exampleBlock
                if editing != .synonyms {
                    sectionDivider.padding(.top, PopupMetrics.sectionToDivider)
                }
            } else if editing != .synonyms {
                sectionDivider.padding(.top, PopupMetrics.sectionToDivider)
            }

            if editing == .synonyms {
                synonymsEditorBlock
                    .padding(.top, PopupMetrics.exampleToSynonymsEditor)
            } else {
                synonymsBlock
            }

            // The photo block is hidden while a field is being edited so the
            // editor fits inside the fixed-height card without scrolling.
            if viewModel.imagesEnabled && editing == nil { imageSection }
            if case .failed(let message) = viewModel.saveState { saveError(message) }
        }
        .padding(.bottom, viewModel.imagesEnabled && editing == nil ? 0 : PopupMetrics.sectionToDivider)
    }

    private func saveError(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.orange)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, PopupTheme.contentInset)
            .padding(.bottom, 10)
    }

    // MARK: - Content blocks

    private var wordBlock: some View {
        VStack(alignment: .leading, spacing: PopupMetrics.wordToPhonetics) {
            editableText(
                .word,
                value: viewModel.word,
                placeholder: "Add word",
                font: .systemFont(ofSize: 36, weight: .bold),
                color: PopupTheme.primaryText
            )
            phoneticsRow
        }
        .padding(.horizontal, PopupTheme.contentInset)
        .padding(.top, PopupMetrics.wordTop)
    }

    private var phoneticsRow: some View {
        let parts = [viewModel.pronunciation, viewModel.partOfSpeech?.lowercased()]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
        return HStack(spacing: 10) {
            if !parts.isEmpty {
                Text(parts.joined(separator: " · "))
                    .font(.system(size: 13))
                    .foregroundStyle(PopupTheme.secondaryText)
            }
            PronunciationButton(
                url: viewModel.audioURL,
                word: viewModel.word,
                language: viewModel.sourceLanguage.code
            )
            Spacer(minLength: 0)
        }
    }

    private var translationBlock: some View {
        VStack(alignment: .leading, spacing: 4) {
            ZStack(alignment: .trailing) {
                editableText(
                    .translation,
                    value: viewModel.translation,
                    placeholder: "Add translation",
                    font: .systemFont(ofSize: 30, weight: .bold),
                    color: PopupTheme.accent
                )
                // Refresh stays out of the way until the translation is hovered.
                refreshTranslationButton
                    .opacity(isHoveringTranslation ? 1 : 0)
                    .allowsHitTesting(isHoveringTranslation)
            }
            .onHover { isHoveringTranslation = $0 }
            if let refreshError = viewModel.refreshError {
                Text(refreshError)
                    .font(.system(size: 11))
                    .foregroundStyle(.orange)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, PopupTheme.contentInset)
        .padding(.top, PopupMetrics.phoneticsToTranslation)
    }

    private var refreshTranslationButton: some View {
        Button {
            guard finishEditing() else { return }
            Task { await viewModel.refreshTranslation() }
        } label: {
            Group {
                if viewModel.isRefreshingTranslation {
                    ProgressView()
                        .controlSize(.small)
                } else {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(PopupTheme.secondaryText)
                }
            }
            .frame(width: 22, height: 22)
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isRefreshingTranslation)
        .help("Refresh translation")
        .accessibilityLabel("Refresh translation")
    }

    private var definitionBlock: some View {
        VStack(alignment: .leading, spacing: PopupMetrics.sectionTitleToBody) {
            sectionTitle("Definition")
            editableText(
                .definition,
                value: viewModel.definition,
                placeholder: "Add definition",
                font: .systemFont(ofSize: 13),
                color: PopupTheme.primaryText,
                lineSpacing: 2.7
            )
        }
        .padding(.horizontal, PopupTheme.contentInset)
        .padding(.top, PopupMetrics.dividerToSectionTitle)
    }

    /// Italic SF Pro used for the Example text and its editor.
    private static let exampleFont: NSFont = {
        NSFontManager.shared.convert(NSFont.systemFont(ofSize: 13), toHaveTrait: .italicFontMask)
    }()

    private var exampleBlock: some View {
        VStack(alignment: .leading, spacing: PopupMetrics.sectionTitleToBody) {
            sectionTitle("Example")
            editableText(
                .example,
                value: viewModel.example,
                placeholder: "Add example",
                font: Self.exampleFont,
                color: PopupTheme.exampleText,
                lineSpacing: 2.7
            )
        }
        .padding(.horizontal, PopupTheme.contentInset)
        .padding(.top, PopupMetrics.dividerToSectionTitle)
    }

    private var synonymsBlock: some View {
        VStack(alignment: .leading, spacing: PopupMetrics.sectionTitleToBody) {
            sectionTitle("Synonyms")
            editableText(
                .synonyms,
                value: viewModel.synonyms,
                placeholder: "Add synonyms",
                font: .systemFont(ofSize: 13),
                color: PopupTheme.primaryText,
                lineSpacing: 2.7
            )
        }
        .padding(.horizontal, PopupTheme.contentInset)
        .padding(.top, PopupMetrics.dividerToSectionTitle)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(PopupTheme.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var sectionDivider: some View {
        Rectangle()
            .fill(PopupTheme.divider)
            .frame(height: PopupTheme.dividerHeight)
            .padding(.horizontal, PopupTheme.contentInset)
    }

    // MARK: - Inline editing: display text

    private func editableText(
        _ field: EditableField,
        value: String,
        placeholder: String,
        font: NSFont,
        color: Color,
        lineSpacing: CGFloat = 0
    ) -> some View {
        let displayed = value.isEmpty ? placeholder : value
        let title = title(for: field)

        return Text(displayed)
            .font(Font(font))
            .lineSpacing(lineSpacing)
            .foregroundStyle(value.isEmpty ? PopupTheme.secondaryText : color)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { if canEdit(field) { beginEditing(field, value: value) } }
            .help(field == .synonyms ? "Click to edit synonyms, separated by commas" : "Click to edit \(title.lowercased())")
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel("Edit \(title.lowercased())")
            .accessibilityValue(value)
            .accessibilityAction {
                if canEdit(field) { beginEditing(field, value: value) }
            }
    }

    private func title(for field: EditableField) -> String {
        switch field {
        case .word: return "Word"
        case .translation: return "Translation"
        case .definition: return "Definition"
        case .example: return "Example"
        case .synonyms: return "Synonyms"
        }
    }

    private func canEdit(_ field: EditableField) -> Bool {
        viewModel.saveState != .saving &&
        !((field == .definition || field == .example) && viewModel.isLoadingDefinition) &&
        !(field == .word && (viewModel.isLoadingDefinition || viewModel.isRefreshingTranslation)) &&
        !(field == .translation && viewModel.isRefreshingTranslation)
    }

    // MARK: - Inline editing: editors

    private func editorTitle(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(PopupTheme.accent)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func editChrome<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(10)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(PopupTheme.editBackground)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(PopupTheme.editBorder, lineWidth: 2)
            }
            .padding(.horizontal, 8)
    }

    private func editorBottomRow(hint: String, cancelTitle: String, doneDisabled: Bool = false) -> some View {
        HStack(spacing: 0) {
            Text(hint)
                .font(.system(size: 11))
                .foregroundStyle(PopupTheme.secondaryText)
            Spacer(minLength: 8)
            Button(cancelTitle) { cancelEditing() }
                .buttonStyle(EditorButtonStyle(kind: .secondary, width: cancelTitle == "Cancel esc" ? 90.5 : 69))
            Button("Done") { commitEditing() }
                .buttonStyle(EditorButtonStyle(kind: .primary, width: 57, disabled: doneDisabled))
                .padding(.leading, 8)
                .disabled(doneDisabled)
        }
    }

    private var wordEditorBlock: some View {
        editChrome {
            VStack(alignment: .leading, spacing: 0) {
                editorTitle("Word")
                EditorTextView(
                    text: $draft,
                    font: .systemFont(ofSize: 36, weight: .bold),
                    color: NSColor(PopupTheme.primaryText),
                    multiline: false,
                    onCommit: { commitEditing() },
                    onCancel: { cancelEditing() }
                )
                .frame(height: 43)
                .padding(.top, 4)
                editorBottomRow(hint: "↩ save", cancelTitle: "Cancel")
            }
        }
        .padding(.top, PopupMetrics.wordTop)
    }

    private var translationEditorBlock: some View {
        editChrome {
            VStack(alignment: .leading, spacing: 0) {
                editorTitle("Translation")
                EditorTextView(
                    text: $draft,
                    font: .systemFont(ofSize: 30, weight: .bold),
                    color: NSColor(PopupTheme.accent),
                    multiline: false,
                    onCommit: { commitEditing() },
                    onCancel: { cancelEditing() }
                )
                .frame(height: 36)
                .padding(.top, 4)
                editorBottomRow(hint: "↩ save", cancelTitle: "Cancel")
            }
        }
        .padding(.top, PopupMetrics.phoneticsToTranslation)
    }

    private var definitionEditorBlock: some View {
        editChrome {
            VStack(alignment: .leading, spacing: 0) {
                editorTitle("Definition")
                EditorTextView(
                    text: $draft,
                    font: .systemFont(ofSize: 13),
                    color: NSColor(PopupTheme.primaryText),
                    lineSpacing: 3.5,
                    multiline: true,
                    onCommit: { commitEditing() },
                    onCancel: { cancelEditing() }
                )
                .frame(height: 67)
                .padding(.top, 8)
                editorBottomRow(hint: "↩ save · ⇧↩ new line", cancelTitle: "Cancel", doneDisabled: definitionOverLimit)
            }
        }
    }

    private var exampleEditorBlock: some View {
        editChrome {
            VStack(alignment: .leading, spacing: 0) {
                editorTitle("Example")
                EditorTextView(
                    text: $draft,
                    font: Self.exampleFont,
                    color: NSColor(PopupTheme.exampleText),
                    lineSpacing: 3.5,
                    multiline: true,
                    onCommit: { commitEditing() },
                    onCancel: { cancelEditing() }
                )
                .frame(height: 67)
                .padding(.top, 8)
                editorBottomRow(hint: "↩ save · ⇧↩ new line", cancelTitle: "Cancel")
            }
        }
    }

    private var synonymsEditorBlock: some View {
        editChrome {
            VStack(alignment: .leading, spacing: 0) {
                editorTitle("Synonyms")
                FlowLayout(spacing: 6) {
                    ForEach(Array(synonymChips.enumerated()), id: \.offset) { index, chip in
                        SynonymChip(text: chip) { removeSynonym(at: index) }
                    }
                }
                .padding(.top, 9)
                ZStack(alignment: .leading) {
                    if synonymInput.isEmpty {
                        Text("Add synonym...")
                            .font(.system(size: 13))
                            .foregroundStyle(PopupTheme.editPlaceholder)
                    }
                    SynonymInputView(
                        text: $synonymInput,
                        font: .systemFont(ofSize: 13),
                        color: NSColor(PopupTheme.primaryText),
                        onSubmit: { addSynonymFromInput() },
                        onDeleteLast: { removeLastSynonym() }
                    )
                    .frame(height: 16)
                }
                .padding(.top, 8.5)
                editorBottomRow(hint: "↩ add · ⌫ remove last", cancelTitle: "Cancel esc", doneDisabled: synonymsOverLimit)
                    .padding(.top, 12.5)
            }
        }
    }

    // MARK: - Editing limits

    /// Definition may span at most three wrapped lines; the Done button is
    /// disabled while the draft is longer. No counters are shown.
    private var definitionOverLimit: Bool {
        editing == .definition &&
        Self.wrappedLineCount(draft, font: .systemFont(ofSize: 13), lineSpacing: 3.5, width: 344) > 3
    }

    /// At most five synonym chips may be saved.
    private var synonymsOverLimit: Bool {
        editing == .synonyms &&
        synonymChips.count + Self.parseSynonyms(synonymInput).count > 5
    }

    private static func wrappedLineCount(_ text: String, font: NSFont, lineSpacing: CGFloat, width: CGFloat) -> Int {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = lineSpacing
        let attributed = NSAttributedString(string: text, attributes: [
            .font: font,
            .paragraphStyle: paragraph
        ])
        let storage = NSTextStorage(attributedString: attributed)
        let layout = NSLayoutManager()
        let container = NSTextContainer(containerSize: CGSize(width: width, height: .greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        storage.addLayoutManager(layout)
        layout.addTextContainer(container)
        layout.ensureLayout(for: container)
        let glyphRange = layout.glyphRange(for: container)
        guard glyphRange.length > 0 else { return 1 }
        var lines = 0
        var index = glyphRange.location
        while index < NSMaxRange(glyphRange) {
            var lineRange = NSRange(location: 0, length: 0)
            layout.lineFragmentRect(forGlyphAt: index, effectiveRange: &lineRange)
            if lineRange.length == 0 { break }
            index = NSMaxRange(lineRange)
            lines += 1
        }
        if text.hasSuffix("\n") { lines += 1 }
        return max(lines, 1)
    }

    // MARK: - Editing state helpers

    private func beginEditing(_ field: EditableField, value: String) {
        guard editing != field, finishEditing() else { return }
        if field == .synonyms {
            synonymChips = Self.parseSynonyms(value)
            synonymInput = ""
        } else {
            draft = value
        }
        editing = field
    }

    private func commitEditing() {
        guard editing != nil else { return }
        _ = finishEditing()
    }

    private func cancelEditing() {
        editing = nil
        synonymInput = ""
    }

    private static func parseSynonyms(_ raw: String) -> [String] {
        raw.split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func addSynonymFromInput() {
        let parts = Self.parseSynonyms(synonymInput)
        synonymChips.append(contentsOf: parts)
        synonymInput = ""
    }

    private func removeSynonym(at index: Int) {
        guard synonymChips.indices.contains(index) else { return }
        synonymChips.remove(at: index)
    }

    private func removeLastSynonym() {
        guard !synonymChips.isEmpty else { return }
        synonymChips.removeLast()
    }

    @discardableResult
    private func finishEditing() -> Bool {
        guard let field = editing else { return true }
        switch field {
        case .word:
            guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return false }
            viewModel.word = draft
            viewModel.commitWordEdit()
        case .translation:
            viewModel.translation = draft
            viewModel.commitTranslationEdit()
        case .definition:
            guard !definitionOverLimit else { return false }
            viewModel.definition = draft
            viewModel.commitDefinitionEdit()
        case .example:
            viewModel.example = draft
            viewModel.commitExampleEdit()
        case .synonyms:
            var chips = synonymChips
            chips.append(contentsOf: Self.parseSynonyms(synonymInput))
            guard chips.count <= 5 else { return false }
            synonymInput = ""
            viewModel.synonyms = chips.joined(separator: ", ")
            viewModel.commitSynonymsEdit()
        }
        editing = nil
        return true
    }

    // MARK: - Image

    private var imageSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack {
                if viewModel.isLoadingImage, viewModel.imageURL == nil {
                    ImageShimmer()
                } else if let url = viewModel.imageURL {
                    MorphingCardImage(url: url)
                } else {
                    dropZone
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: PopupMetrics.imageHeight)
            .clipShape(RoundedRectangle(cornerRadius: PopupMetrics.imageRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: PopupMetrics.imageRadius, style: .continuous)
                    .strokeBorder(viewModel.isDropTargeted ? PopupTheme.accent : Color.clear, lineWidth: 2)
            }
            .overlay(alignment: .topTrailing) {
                if viewModel.imageURL != nil {
                    Button(role: .destructive) { viewModel.clearImage() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(
                                PopupTheme.imageCloseBackground,
                                in: RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(4)
                    .help("Remove image")
                    .accessibilityLabel("Remove image")
                    .disabled(viewModel.saveState == .saving)
                }
            }
            .onDrop(of: [.fileURL, .image, .url], isTargeted: $viewModel.isDropTargeted) { providers in
                viewModel.handleDrop(providers: providers)
            }
            .onChange(of: viewModel.isDropTargeted) { _, targeted in
                PopupWindowService.shared.noteDropTargeted(targeted)
            }
            .help("Drop an image to replace")

            if let imageDropError = viewModel.imageDropError {
                Text(imageDropError)
                    .font(.system(size: 11))
                    .foregroundStyle(.orange)
            }
        }
        .padding(.horizontal, PopupTheme.contentInset)
        .padding(.top, editing == .synonyms ? PopupMetrics.synonymsEditorToImage : PopupMetrics.synonymsToImage)
        .padding(.bottom, PopupMetrics.imageToFooter)
    }

    private var dropZone: some View {
        ZStack {
            PopupTheme.dropzoneFill
            VStack(spacing: 9) {
                PictureIcon(color: PopupTheme.secondaryText)
                Text("Drop an image or click to choose")
                    .font(.system(size: 13))
                    .foregroundStyle(PopupTheme.secondaryText)
            }
            .offset(y: 1)
        }
        .contentShape(Rectangle())
        .onTapGesture { viewModel.chooseImage() }
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("Choose image")
        .accessibilityAction { viewModel.chooseImage() }
    }

    // MARK: - Footer (deck picker + add action)

    private var footer: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(PopupTheme.footerDivider)
                .frame(height: PopupTheme.dividerHeight)
                .frame(maxWidth: .infinity)
            if viewModel.ankiAvailable == false {
                ankiClosedFooterRow
            } else {
                HStack(spacing: 0) {
                    deckMenu
                    Spacer(minLength: 8)
                    addButton
                }
                .padding(.leading, PopupMetrics.footerLeading)
                .padding(.trailing, PopupMetrics.footerTrailing)
                .frame(height: PopupMetrics.footerHeight)
            }
        }
        .background { Rectangle().fill(PopupTheme.footer) }
    }

    private var ankiClosedFooterRow: some View {
        HStack(spacing: 0) {
            HStack(spacing: 8) {
                Circle()
                    .fill(PopupTheme.ankiClosedDot)
                    .frame(width: 8, height: 8)
                Text("Anki is closed")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(PopupTheme.ankiClosedText)
            }
            Spacer(minLength: 8)
            Button {
                Task { await viewModel.openAnkiAndAdd() }
            } label: {
                if viewModel.isOpeningAnki {
                    HStack(spacing: 8) {
                        LoadingSpinner()
                        Text("Opening Anki...")
                            .font(.system(size: 13, weight: .semibold))
                    }
                } else {
                    Text("Open Anki & add")
                        .font(.system(size: 13, weight: .semibold))
                }
            }
            .buttonStyle(FooterButtonStyle(muted: viewModel.isOpeningAnki))
            .disabled(viewModel.isOpeningAnki || viewModel.saveState == .saving)
        }
        .padding(.leading, PopupMetrics.footerLeading)
        .padding(.trailing, PopupMetrics.footerTrailing)
        .frame(height: PopupMetrics.footerHeight)
    }

    private var deckMenu: some View {
        Menu {
            ForEach(deckOptions, id: \.self) { option in
                Button {
                    viewModel.deck = option
                } label: {
                    if option == viewModel.deck {
                        Label(option, systemImage: "checkmark")
                    } else {
                        Text(option)
                    }
                }
            }
        } label: {
            HStack(spacing: 0) {
                Text("Deck")
                    .font(.system(size: 13))
                    .foregroundStyle(PopupTheme.secondaryText)
                Text(viewModel.deck)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(PopupTheme.primaryText)
                    .lineLimit(1)
                    .padding(.leading, 12)
                Image(systemName: "chevron.down")
                    .font(.system(size: 10.5, weight: .regular))
                    .foregroundStyle(PopupTheme.primaryText)
                    .padding(.leading, 1.5)
            }
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Deck")
        .accessibilityLabel("Deck")
        .accessibilityValue(viewModel.deck)
    }

    private var deckOptions: [String] {
        var decks = viewModel.decks
        if !decks.contains(viewModel.deck) {
            decks.insert(viewModel.deck, at: 0)
        }
        return decks
    }

    private var addButton: some View {
        Button {
            guard finishEditing() else { return }
            Task { await viewModel.addToAnki() }
        } label: {
            HStack(spacing: 7.5) {
                switch viewModel.saveState {
                case .saving:
                    LoadingSpinner()
                    Text("Adding...")
                case .saved:
                    Image(systemName: "checkmark.circle.fill")
                    Text("Added to Anki")
                default:
                    Text("Add to Anki")
                    Text("⌘↩")
                }
            }
            .font(.system(size: 13, weight: .semibold))
        }
        .buttonStyle(FooterButtonStyle(muted: addButtonMuted))
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(addDisabled)
        .help(viewModel.isLoadingDefinition ? "Waiting for the definition…" : "Add to Anki")
    }

    private var addButtonMuted: Bool {
        viewModel.saveState == .saving || viewModel.isLoadingDefinition || editing != nil
    }

    private var addDisabled: Bool {
        viewModel.saveState == .saving || viewModel.isLoadingDefinition ||
        (editing == .word && draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }
}

/// Bright blue call-to-action in the popup footer; `muted` renders the neutral
/// grey variant used while editing / loading / saving.
private struct FooterButtonStyle: ButtonStyle {
    var muted: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(PopupTheme.ctaText)
            .padding(.horizontal, 14)
            .frame(height: PopupMetrics.ctaHeight)
            .background {
                RoundedRectangle(cornerRadius: PopupMetrics.ctaRadius, style: .continuous)
                    .fill(muted ? PopupTheme.mutedButton : PopupTheme.cta)
            }
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// Small ring spinner used in the footer buttons.
private struct LoadingSpinner: View {
    @State private var spinning = false

    var body: some View {
        ZStack {
            Circle()
                .strokeBorder(PopupTheme.spinnerTrack, lineWidth: 1.5)
            Circle()
                .trim(from: 0, to: 0.24)
                .stroke(Color.white, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                .rotationEffect(.degrees(spinning ? 360 + 110 : 110))
        }
        .frame(width: 12, height: 12)
        .onAppear {
            withAnimation(.linear(duration: 0.9).repeatForever(autoreverses: false)) {
                spinning = true
            }
        }
    }
}

/// Outline picture glyph (frame + two mountains) for the empty image dropzone.
private struct PictureIcon: View {
    var color: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 1.25, style: .continuous)
                .strokeBorder(color, lineWidth: 2)
            MountainsShape()
                .stroke(color, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
        .frame(width: 18, height: 16)
    }
}

private struct MountainsShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 18
        let sy = rect.height / 16
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        var path = Path()
        path.move(to: pt(2.1, 11.15))
        path.addLine(to: pt(6.25, 7.0))
        path.addLine(to: pt(11.6, 12.9))
        path.move(to: pt(11.3, 12.4))
        path.addLine(to: pt(12.9, 9.9))
        path.addLine(to: pt(16.2, 11.8))
        return path
    }
}

/// Synonym chip in the synonyms editor.
private struct SynonymChip: View {
    let text: String
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 7) {
            Text(text)
                .font(.system(size: 13, weight: .regular))
                .foregroundStyle(PopupTheme.primaryText)
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 8.5, weight: .medium))
                    .foregroundStyle(PopupTheme.editChipX)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove \(text)")
        }
        .padding(.leading, 8)
        .padding(.trailing, 6.5)
        .frame(height: 23)
        .background(
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(PopupTheme.editChip)
        )
    }
}

/// Speaker control that swaps to a native circular ProgressView while the
/// remote pronunciation is buffering, then back to the speaker glyph when
/// playback starts (or after it ends / fails).
struct PronunciationButton: View {
    /// Remote/cached dictionary clip, if any. When missing (or if it fails to
    /// load) the button falls back to system text-to-speech.
    let url: URL?
    let word: String
    let language: String?

    @ObservedObject private var player = AudioPlayer.shared
    @ObservedObject private var speech = SpeechService.shared

    private var isActiveClip: Bool { url != nil && player.activeURL == url }
    private var isSpeaking: Bool { speech.speakingText == word }

    private var showsSpinner: Bool {
        isActiveClip && player.state == .loading
    }

    var body: some View {
        Button(action: playPronunciation) {
            ZStack {
                if showsSpinner {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.85)
                } else {
                    Image(systemName: "speaker.wave.1")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(PopupTheme.secondaryText)
                        .symbolEffect(.bounce, value: isPlaying)
                }
            }
            .frame(width: 18, height: 18)
            .contentTransition(.symbolEffect(.replace))
            .animation(.easeInOut(duration: 0.15), value: showsSpinner)
        }
        .buttonStyle(.plain)
        .disabled(showsSpinner)
        .help(showsSpinner ? "Loading pronunciation…" : "Play pronunciation")
    }

    private var isPlaying: Bool {
        (isActiveClip && player.state == .playing) || isSpeaking
    }

    private func playPronunciation() {
        if let url {
            // Try the real clip; on load failure, speak the word instead.
            player.play(url) {
                SpeechService.shared.speak(word, language: language)
            }
        } else {
            SpeechService.shared.speak(word, language: language)
        }
    }
}

/// Placeholder that pulses while a card image URL or pixels are loading.
private struct ImageShimmer: View {
    @State private var phase: CGFloat = -1

    var body: some View {
        PopupTheme.skeletonPhoto
            .overlay {
                LinearGradient(
                    colors: [
                        Color.white.opacity(0),
                        Color.white.opacity(0.38),
                        Color.white.opacity(0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .offset(x: phase * 180)
                .blendMode(.plusLighter)
            }
            .frame(height: PopupMetrics.imageHeight)
            .frame(maxWidth: .infinity)
            .onAppear {
                withAnimation(.easeInOut(duration: 1.05).repeatForever(autoreverses: false)) {
                    phase = 1
                }
            }
            .accessibilityLabel("Loading image")
    }
}

/// Keeps the previous photo on screen and eases the new one in over it.
private struct MorphingCardImage: View {
    let url: URL

    @State private var current: NSImage?
    @State private var previous: NSImage?
    @State private var revealed = false

    var body: some View {
        ZStack {
            if let previous {
                photo(previous)
                    .scaleEffect(revealed ? 1.035 : 1)
                    .opacity(revealed ? 0 : 1)
            }
            if let current {
                photo(current)
                    .scaleEffect(revealed ? 1 : 0.97)
                    .opacity(revealed ? 1 : 0)
                    .blur(radius: revealed ? 0 : 6)
            }
            if current == nil && previous == nil {
                ImageShimmer()
            }
        }
        .animation(.easeInOut(duration: 0.32), value: revealed)
        .task(id: url) { await load(url) }
    }

    private func photo(_ image: NSImage) -> some View {
        Image(nsImage: image)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(height: PopupMetrics.imageHeight)
            .frame(maxWidth: .infinity)
            .clipped()
    }

    private func load(_ url: URL) async {
        let image: NSImage?
        if url.isFileURL {
            image = NSImage(contentsOf: url)
        } else {
            guard let (data, response) = try? await URLSession.shared.data(from: url),
                  let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else { return }
            image = NSImage(data: data)
        }
        guard let image, !Task.isCancelled else { return }
        if current == nil {
            current = image
            revealed = true
            return
        }
        previous = current
        current = image
        revealed = false
        DispatchQueue.main.async {
            withAnimation(.easeInOut(duration: 0.32)) {
                revealed = true
            }
        }
        try? await Task.sleep(nanoseconds: 360_000_000)
        guard !Task.isCancelled else { return }
        previous = nil
    }
}
