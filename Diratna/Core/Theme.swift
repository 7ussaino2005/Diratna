// Diratna – Colours, font, language helper and shared styles

import SwiftUI
import UIKit
import CoreText

/// App colours. Card, background and line colours adapt automatically to dark mode.
enum Theme {
    // Fill colours: always used behind white text or icons.
    static let teal = Color(hex: 0x0E7C86)
    static let tealDark = Color(hex: 0x0A5E66)
    static let tealLight = Color(uiColor: .dynamic(light: 0xE3F2F2, dark: 0x123A3D))
    static let gold = Color(hex: 0xE2B24A)

    // Text colours: darker in Light mode and lighter in Dark mode, so they stay readable.
    static let tealText = Color(uiColor: .dynamic(light: 0x0E7C86, dark: 0x5CC4CC))
    static let goldText = Color(uiColor: .dynamic(light: 0x7A5A12, dark: 0xE2B24A))
    static let successText = Color(uiColor: .dynamic(light: 0x17703A, dark: 0x5BD184))
    static let dangerText = Color(uiColor: .dynamic(light: 0xC02B25, dark: 0xFF8A84))
    static let ink = Color(uiColor: .dynamic(light: 0x15282B, dark: 0xE7EFEF))
    static let muted = Color(uiColor: .dynamic(light: 0x58686B, dark: 0x8DA0A3))
    static let bg = Color(uiColor: .dynamic(light: 0xF5F7F7, dark: 0x0D1719))
    static let card = Color(uiColor: .dynamic(light: 0xFFFFFF, dark: 0x162427))
    static let line = Color(uiColor: .dynamic(light: 0xE6ECEC, dark: 0x22353A))
    static let danger = Color(hex: 0xC93029)
    static let success = Color(hex: 0x17803B)

    static let headerGradient = LinearGradient(colors: [tealDark, teal, Color(hex: 0x14958F)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing)
    static let goldGradient = LinearGradient(colors: [Color(hex: 0xF0C761), Color(hex: 0xD9A23A)],
                                             startPoint: .topLeading, endPoint: .bottomTrailing)
}

extension Color {
    /// Makes a colour from a hex number such as 0x0E7C86.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

extension UIColor {
    /// Makes a UIKit colour from a hex number.
    convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }

    /// A colour that changes between Light and Dark mode.
    static func dynamic(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light)
        }
    }
}

extension Font {
    /// The app font (Alexandria). Scales with Dynamic Type for accessibility.
    static func app(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .custom("Alexandria", size: size, relativeTo: .body).weight(weight)
    }
}

/// Registers Alexandria.ttf from the app bundle, so no Info.plist entry is needed.
enum FontLoader {
    /// Loads the font file once, at launch.
    static func registerFonts() {
        guard let url = Bundle.main.url(forResource: "Alexandria", withExtension: "ttf") else { return }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

/// Tiny localisation helper: every visible string is written in Arabic and English.
nonisolated enum L {
    /// Is the app in Arabic? Arabic is the default.
    static var isArabic: Bool { (UserDefaults.standard.string(forKey: "lang") ?? "ar") == "ar" }
    /// Returns the Arabic or the English text.
    static func t(_ ar: String, _ en: String) -> String { isArabic ? ar : en }
    /// Joins short texts into one line. The hidden direction marks keep the order
    /// correct when Arabic and English words are mixed.
    static func line(_ parts: String..., separator: String = " · ") -> String {
        let start = isArabic ? "\u{200F}" : "\u{200E}"
        return start + parts.map { "\u{2068}\($0)\u{2069}" }.joined(separator: separator)
    }
    /// Keeps codes such as "#DR-12345" and "+50" readable inside Arabic text.
    static func code(_ text: String) -> String { "\u{2066}\(text)\u{2069}" }
    /// "1 review" or "2 reviews".
    static func plural(_ count: Int, _ one: String, _ many: String) -> String { "\(count) \(count == 1 ? one : many)" }
    /// Sprint 4: a number with the Arabic word in the form that number needs, for example
    /// "دقيقة واحدة", "دقيقتين", "5 دقائق", "15 دقيقة". `hundreds` is the word after 100, 200…
    /// (for example "يوم", where 11 to 99 take "يوماً"); it is the same as `many` when left out.
    static func arabicCount(_ count: Int, one: String, two: String, few: String, many: String, hundreds: String? = nil) -> String {
        let lastTwo = count % 100
        if count == 1 { return one }
        if count == 2 { return two }
        if (3...10).contains(lastTwo) { return "\(count) \(few)" }
        if (11...99).contains(lastTwo) { return "\(count) \(many)" }
        return "\(count) \(hundreds ?? many)"
    }
    /// The Arabic word alone, for a number shown on its own just before it: the plural for 3 to 10
    /// (5 «نقاط»), the singular otherwise (1, 20 or 250 «نقطة»).
    static func arabicNoun(_ count: Int, singular: String, plural: String) -> String {
        (3...10).contains(count % 100) ? plural : singular
    }
}

// MARK: - Reusable modifiers

/// Card look used across the app.
struct CardStyle: ViewModifier {
    var padding: CGFloat = 14
    /// Adds the padding, background and border.
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }
}

extension View {
    /// Rounded card background with a thin border.
    func card(padding: CGFloat = 14) -> some View { modifier(CardStyle(padding: padding)) }
}

/// Main call-to-action button style.
struct PrimaryButtonStyle: ButtonStyle {
    var color: Color = Theme.teal
    var enabled: Bool = true
    /// Draws the button and its pressed state.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(16, .semibold))
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 10)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(color.opacity(enabled ? 1 : 0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// Gold button used on the "Pick for me" screen.
struct GoldButtonStyle: ButtonStyle {
    /// Draws the button and its pressed state.
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.app(16, .semibold))
            .foregroundStyle(Color(hex: 0x0A3E43))
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Theme.goldGradient, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}
