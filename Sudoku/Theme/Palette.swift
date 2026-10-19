import LagoonaKit
import SwiftUI

/// Design tokens for one theme in one appearance. Values come from the design canvas.
struct Palette: Equatable {
    var ground: Color
    var surface: Color
    var ink: Color
    var ink2: Color
    var user: Color
    var boxLine: Color
    var cellLine: Color
    var peer: Color
    var same: Color
    var selected: Color
    var ring: Color
    var error: Color
    var errorBackground: Color
    var accent: Color
    var onAccent: Color
    var noteHighlight: Color
    /// Accent used for text, darkened where needed for contrast.
    var accentText: Color
    var isDark: Bool

    static func of(_ theme: ThemeID, dark: Bool) -> Palette {
        switch (theme, dark) {
        case (.lagoon, false): Palette(hex: "DDEDED FFFFFF 0F3337 4A6669 0B6D78 61878A D8E9E9 D7E6E6 C9EBEC FFD6E5 E23D7B B0470D FCE5D6 FF5C93 0F3337 FFA8C8 C02A64", dark: false)
        case (.lagoon, true): Palette(hex: "071E21 0E2C30 E8F6F6 8FB3B6 5FD3DC 7B9496 163A3E 1D4044 164A50 4A1A33 FF6FA0 FFA25C 3A2412 FF6FA0 071E21 FF9EC1 FF8FB4", dark: true)
        case (.ink, false): Palette(hex: "EEF0F5 FFFFFF 151B33 5A6178 2346D9 787E93 E3E6EE DEE1EB D8E0FF FFDCC8 F2601F C8213A FDE4E8 FF6B2C 151B33 FFB48C C0410C", dark: false)
        case (.ink, true): Palette(hex: "0D1020 171B2E EEF0F7 9AA2BD 93A8FF 7C8299 262B45 282E4A 28336E 4A2614 FF7A3D FF7085 3C1822 FF7A3D 0D1020 FF9A66 FF9A66", dark: true)
        case (.paper, false): Palette(hex: "F2EFE7 FFFDF8 1F1D1A 605A51 1F4FBF 3A3631 DCD6CA D9D4CA DFE6F7 FADBD3 C7362A A3241C F7DCD7 C7362A FFFFFF F2A898 B02E23", dark: false)
        case (.paper, true): Palette(hex: "17150F 221F18 F1ECE1 A9A190 8FB0FF 807A70 2E2A21 353028 24304A 4A231D FF6A55 FFB15C 3A2A14 FF6A55 17150F FF9C8C FF8A78", dark: true)
        case (.grape, false): Palette(hex: "ECE8F7 FFFFFF 221640 5F5582 6236E8 8075A1 E6E1F3 E4E0EF E0D6FF E2F7A8 6E9A00 C4264F FCE2EA C6F24E 221640 C6F24E 4F6E00", dark: false)
        case (.grape, true): Palette(hex: "120C22 1D1533 F0EBFF ABA2CB B79CFF 80779A 281F42 2E2547 33266A 34401A C6F24E FF8FA8 3D1726 C6F24E 120C22 C6F24E C6F24E", dark: true)
        case (.night, _): Palette(hex: "09090F 14142A F2F2FF 9C9CC0 5CE1E6 7F7F9B 23233F 262642 183B4A 4A1638 FF4D9A FF9A5C 3A2112 FF4D9A 09090F FF8FC0 FF7AB5", dark: true)
        }
    }

    private init(hex list: String, dark: Bool) {
        let c = list.split(separator: " ").map { Color(hex: String($0)) }
        precondition(c.count == 17)
        ground = c[0]; surface = c[1]; ink = c[2]; ink2 = c[3]; user = c[4]
        boxLine = c[5]; cellLine = c[6]; peer = c[7]; same = c[8]; selected = c[9]
        ring = c[10]; error = c[11]; errorBackground = c[12]; accent = c[13]; onAccent = c[14]
        noteHighlight = c[15]; accentText = c[16]; isDark = dark
    }
}

extension Color {
    init(hex: String) {
        let value = UInt64(hex, radix: 16) ?? 0
        self.init(
            .sRGB,
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.of(.lagoon, dark: false)
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

extension Font {
    /// Board and keypad digits.
    static func digit(_ size: CGFloat, weight: Font.Weight = .medium) -> Font {
        .system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}

/// Fixed-design fonts that still grow with Dynamic Type.
struct ScaledFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    let weight: Font.Weight
    let design: Font.Design
    let width: Font.Width

    init(size: CGFloat, weight: Font.Weight, design: Font.Design = .default, width: Font.Width = .standard, relativeTo style: Font.TextStyle) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
        self.weight = weight
        self.design = design
        self.width = width
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size, weight: weight, design: design).width(width))
    }
}

extension View {
    /// Big rounded titles ("Lagoona.", "Solved.") and section headings.
    func displayFont(_ size: CGFloat, weight: Font.Weight = .bold) -> some View {
        modifier(ScaledFont(size: size, weight: weight, design: .rounded, relativeTo: size >= 28 ? .largeTitle : .title3))
    }

    /// Small expanded labels (MISTAKES, TIME).
    func labelFont() -> some View {
        modifier(ScaledFont(size: 11, weight: .heavy, width: .expanded, relativeTo: .caption2))
    }
}

