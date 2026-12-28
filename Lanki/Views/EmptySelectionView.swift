import SwiftUI

/// Shown when the hotkey fired but no selection could be read.
struct EmptySelectionView: View {
    let clipboardFallbackEnabled: Bool
    var hotkey: String = Hotkey.default.displayString
    var onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text("Lanki")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(PopupTheme.secondaryText)
                Spacer(minLength: 0)
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(PopupTheme.secondaryText)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Close")
            }
            .padding(.leading, 18)
            .padding(.trailing, 9)
            .frame(height: 28)
            .padding(.top, 7.5)

            Text("No selection")
                .font(.system(size: 22, weight: .bold))
                .foregroundStyle(PopupTheme.primaryText)
                .padding(.leading, 18)
                .padding(.top, 6)

            HStack(spacing: 4) {
                Text("Highlight a word or sentence, then press")
                    .font(.system(size: 13))
                    .foregroundStyle(PopupTheme.hintText)
                Text(hotkey)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(PopupTheme.primaryText)
                    .padding(.horizontal, 7)
                    .frame(height: 17)
                    .background(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(PopupTheme.badgeFill)
                    )
            }
            .padding(.leading, 18)
            .padding(.top, 7.5)

            if !clipboardFallbackEnabled {
                Text("If this happens in VS Code / Telegram / other Electron apps, enable “Clipboard fallback” in Settings.")
                    .font(.system(size: 12))
                    .foregroundStyle(PopupTheme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 18)
                    .padding(.top, 8)
            }
        }
        .padding(.bottom, 18)
        // Unlike the card states, the "No selection" hint is a compact
        // exception: it sizes to its content instead of the fixed card height.
        .frame(width: PopupTheme.width, alignment: .topLeading)
        .fixedSize(horizontal: false, vertical: true)
        .popupGlassCard()
        .focusEffectDisabled()
    }
}
