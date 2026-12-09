import SwiftUI
import UIKit

/// Спокойная «бумажная» палитра: тёплая бумага, чернила, один терракотовый акцент.
enum Theme {
    static let paper = adaptive(light: 0xF3EEE3, dark: 0x15130F)
    static let card = adaptive(light: 0xFBF8F1, dark: 0x1F1C17)
    static let ink = adaptive(light: 0x1E1A15, dark: 0xEEE7DA)
    static let muted = adaptive(light: 0x7A7064, dark: 0x9C9284)
    static let hairline = adaptive(light: 0xE0D8C8, dark: 0x302B24)
    static let accent = adaptive(light: 0xB4472A, dark: 0xE07B57)
    static let highlight = adaptive(light: 0xF1E2C6, dark: 0x3A2F1F)

    static func levelColor(_ level: Level) -> Color {
        switch level {
        case .a2: return adaptive(light: 0x55744C, dark: 0x8DB283)
        case .b1: return adaptive(light: 0xA97A1F, dark: 0xD9AE5A)
        case .b2: return adaptive(light: 0x2F5876, dark: 0x7FA8C9)
        }
    }

    static func kindColor(_ kind: CardKind) -> Color {
        switch kind {
        case .vocabulary: return accent
        case .grammar: return adaptive(light: 0x2F5876, dark: 0x7FA8C9)
        case .verb: return adaptive(light: 0x55744C, dark: 0x8DB283)
        }
    }

    // MARK: Type

    static func display(_ size: CGFloat) -> Font { .system(size: size, weight: .semibold, design: .serif) }
    static func serif(_ size: CGFloat) -> Font { .system(size: size, weight: .regular, design: .serif) }
    static func label(_ size: CGFloat = 11) -> Font { .system(size: size, weight: .semibold, design: .monospaced) }

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// Маленькая моноширинная метка капителью: «B1 · NOUN».
struct SmallCaps: View {
    let text: String
    var color: Color = Theme.muted
    var size: CGFloat = 11

    var body: some View {
        Text(text.uppercased())
            .font(Theme.label(size))
            .tracking(1.2)
            .foregroundStyle(color)
    }
}
