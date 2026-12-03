// Defines Diratna’s brand colors, including adaptive surfaces and text colors.
import SwiftUI

extension Color {
    static let dTeal = Color(red: 8/255, green: 126/255, blue: 134/255)
    static let dCream = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? .systemBackground
        : UIColor(red: 247/255, green: 239/255, blue: 231/255, alpha: 1)
    })

    static let dRed = Color(red: 232/255, green: 60/255, blue: 79/255)

    // Navy in Light mode, white in Dark mode
    static let dNavy = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? .white
        : UIColor(red: 23/255, green: 47/255, blue: 56/255, alpha: 1)
    })

    // Light teal in Light mode, dark teal in Dark mode
    static let dLightTeal = Color(UIColor { trait in
        trait.userInterfaceStyle == .dark
        ? UIColor(red: 8/255, green: 60/255, blue: 64/255, alpha: 1)
        : UIColor(red: 234/255, green: 245/255, blue: 244/255, alpha: 1)
    })
}
