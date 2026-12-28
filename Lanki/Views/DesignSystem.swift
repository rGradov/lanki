import SwiftUI

/// Shared visual language for Lanki – clean cards + glass settings.
enum Theme {
    static let cornerRadius: CGFloat = 20
    static let fieldRadius: CGFloat = 12
    static let buttonRadius: CGFloat = 14
    static let glassRadius: CGFloat = 16

    static let accent = Color(red: 0.22, green: 0.45, blue: 0.96)

    static let ink = Color(light: Color(red: 0.11, green: 0.12, blue: 0.16),
                           dark: Color(red: 0.95, green: 0.96, blue: 0.98))
    static let inkText = Color(light: .white, dark: Color(red: 0.08, green: 0.09, blue: 0.12))

    static let card = Color(light: Color(red: 0.99, green: 0.99, blue: 1.0),
                            dark: Color(red: 0.13, green: 0.13, blue: 0.15))
    static let field = Color(light: Color(red: 0.945, green: 0.948, blue: 0.96),
                             dark: Color(red: 0.19, green: 0.19, blue: 0.22))
    static let fieldBorder = Color(light: Color(red: 0.86, green: 0.87, blue: 0.90),
                                   dark: Color(red: 0.30, green: 0.30, blue: 0.34))

    static let primaryText = Color(light: Color(red: 0.08, green: 0.09, blue: 0.12),
                                   dark: Color(red: 0.96, green: 0.97, blue: 0.99))
    static let secondaryText = Color(light: Color(red: 0.42, green: 0.44, blue: 0.49),
                                     dark: Color(red: 0.62, green: 0.64, blue: 0.70))

    /// Soft wash behind settings / glass panels.
    static let settingsCanvas = Color(light: Color(red: 0.945, green: 0.950, blue: 0.965),
                                      dark: Color(red: 0.09, green: 0.09, blue: 0.11))
    static let sidebarFill = Color(light: Color.white.opacity(0.55),
                                   dark: Color.white.opacity(0.06))
    static let glassStroke = Color(light: Color.white.opacity(0.7),
                                   dark: Color.white.opacity(0.10))
    static let rowHover = Color(light: Color.black.opacity(0.04),
                                dark: Color.white.opacity(0.06))
}

extension Color {
    init(light: Color, dark: Color) {
        self.init(nsColor: NSColor(name: nil, dynamicProvider: { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(isDark ? dark : light)
        }))
    }

    /// sRGB colour from a 0xRRGGBB literal.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

/// Visual language for the floating lookup card (Lanki / dictionary popup).
/// Dark values follow the reference design; light values are an adaptation.
enum PopupTheme {
    static let width: CGFloat = 380
    /// Fixed card height: the window keeps this size across states and never
    /// scrolls. Only the compact "No selection" hint is smaller.
    static let height: CGFloat = 626
    static let cornerRadius: CGFloat = 14
    static let contentInset: CGFloat = 18
    static let dividerHeight: CGFloat = 0.5

    static let surface = Color(light: Color(hex: 0xF5F5F7), dark: Color(hex: 0x2B2B30))
    static let footer = Color(light: Color(hex: 0xECECEF), dark: Color(hex: 0x232327))
    static let footerDivider = Color(light: Color(hex: 0xD2D2D8), dark: Color(hex: 0x4A4A50))
    static let divider = Color(light: Color(hex: 0xDDDDE3), dark: Color(hex: 0x45454A))
    static let border = Color(light: Color(hex: 0xC8C8CE), dark: Color(hex: 0x000000))
    static let topHighlight = Color(light: Color.white.opacity(0.85), dark: Color(hex: 0x77777D))

    static let primaryText = Color(light: Color(hex: 0x1D1D1F), dark: Color(hex: 0xF4F4F6))
    static let secondaryText = Color(light: Color(hex: 0x6E6E76), dark: Color(hex: 0xA9A9B0))
    static let exampleText = Color(light: Color(hex: 0x3C3C43), dark: Color(hex: 0xD6D6DC))
    static let accent = Color(light: Color(hex: 0x0A66E8), dark: Color(hex: 0x8CC2FF))

    static let imageCloseBackground = Color(light: Color(hex: 0x1C1C1E), dark: Color(hex: 0x1C1C1E))

    static let cta = Color(light: Color(hex: 0x0A66E8), dark: Color(hex: 0x0A66E8))
    static let ctaText = Color.white


    // States: skeleton loading, dropzone, error, Anki status, editors.
    static let skeleton = Color(light: Color(hex: 0xE4E4EA), dark: Color(hex: 0x404046))
    static let skeletonPhoto = Color(light: Color(hex: 0xEFEFF3), dark: Color(hex: 0x35353A))
    static let mutedButton = Color(light: Color(hex: 0xE3E3E8), dark: Color(hex: 0x4A4A52))
    static let spinnerTrack = Color(light: Color(hex: 0xC8C8D0), dark: Color(hex: 0x77777F))
    static let dropzoneFill = Color(light: Color(hex: 0xECECEF), dark: Color(hex: 0x38383D))
    static let hintText = Color(light: Color(hex: 0x5E5E66), dark: Color(hex: 0xB4B4BC))
    static let badgeFill = Color(light: Color(hex: 0xE3E3E8), dark: Color(hex: 0x45454C))
    static let errorTitle = Color(light: Color(hex: 0xC8001A), dark: Color(hex: 0xFF9D96))
    static let ankiClosedDot = Color(light: Color(hex: 0xE08600), dark: Color(hex: 0xFF9F0A))
    static let ankiClosedText = Color(light: Color(hex: 0xA86300), dark: Color(hex: 0xFFB75E))

    static let editBackground = Color(light: Color(hex: 0xFFFFFF), dark: Color(hex: 0x1C1C20))
    static let editBorder = Color(light: Color(hex: 0x0A66E8), dark: Color(hex: 0x3D8BFF))
    static let editSecondaryButton = Color(light: Color(hex: 0xE3E3E8), dark: Color(hex: 0x45454C))
    static let editChip = Color(light: Color(hex: 0xE6E6EC), dark: Color(hex: 0x3A3A42))
    static let editChipX = Color(light: Color(hex: 0x8E8E96), dark: Color(hex: 0xB4B4BC))
    static let editPlaceholder = Color(light: Color(hex: 0xA0A0A8), dark: Color(hex: 0x757575))
}

struct FieldBackground: ViewModifier {
    var radius: CGFloat = Theme.fieldRadius
    func body(content: Content) -> some View {
        content
            .background(Theme.field, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Theme.fieldBorder, lineWidth: 1)
            )
    }
}

extension View {
    func fieldStyle(radius: CGFloat = Theme.fieldRadius) -> some View {
        modifier(FieldBackground(radius: radius))
    }

    /// Liquid-glass style panel used in Settings.
    func glassPanel(radius: CGFloat = Theme.glassRadius) -> some View {
        self
            .background {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .fill(Theme.sidebarFill)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .strokeBorder(Theme.glassStroke, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.06), radius: 18, y: 6)
            }
    }

    /// Floating popup chrome — a solid graphite card with a hairline black
    /// edge and a single thin specular highlight along the top rim.
    func popupGlassCard(radius: CGFloat = PopupTheme.cornerRadius) -> some View {
        self
            .background(PopupTheme.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(PopupTheme.border, lineWidth: PopupTheme.dividerHeight)
            }
            .overlay {
                // Hairline highlight just inside the top rim: full strength
                // along the top edge, fading as it runs into the top corners.
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(PopupTheme.topHighlight, lineWidth: PopupTheme.dividerHeight)
                    .padding(PopupTheme.dividerHeight)
                    .mask(alignment: .top) {
                        LinearGradient(
                            stops: [
                                .init(color: .white, location: 0),
                                .init(color: .white, location: 0.4),
                                .init(color: .clear, location: 1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 10)
                    }
            }
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            // NB: no SwiftUI drop shadow here — the borderless panel casts a
            // native window shadow that follows the rounded alpha mask. A
            // SwiftUI shadow would be clipped to the square window bounds.
    }

    /// Inset control surface (dropdowns, chips) on a glass card.
    func glassChip(radius: CGFloat = 10) -> some View {
        self
            .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(Theme.glassStroke.opacity(0.6), lineWidth: 0.8)
            )
    }
}

/// Primary action on glass cards — solid ink pill with a soft outer glow.
struct PrimaryButtonStyle: ButtonStyle {
    var disabled: Bool = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background {
                RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous)
                    .fill(Theme.ink.opacity(disabled ? 0.4 : 1))
                    .shadow(color: Theme.ink.opacity(disabled ? 0 : 0.22), radius: 10, y: 4)
            }
            .foregroundStyle(Theme.inkText)
            .opacity(configuration.isPressed ? 0.88 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
