// Diratna – Wave artwork behind the login and sign-up screens

import SwiftUI

/// Page colour with the group's wave artwork at the bottom.
struct WavesBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Theme.bg
            .overlay(alignment: .bottom) {
                Image("Waves")
                    .resizable()
                    .scaledToFit()
                    .opacity(colorScheme == .dark ? 0.2 : 1) // faint in Dark mode, so text stays readable
            }
            .ignoresSafeArea()
            .ignoresSafeArea(.keyboard)
            .accessibilityHidden(true)
    }
}
