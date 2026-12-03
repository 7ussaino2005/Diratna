// Pins the Figma artwork to the screen bottom behind all interactive content.
import SwiftUI

struct WavesBackground: ViewModifier {
    var pageColor = Color(.systemBackground)
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                GeometryReader { screen in
                    ZStack(alignment: .bottom) {
                        pageColor
                        Image("Waves")
                            .resizable()
                            .scaledToFit()
                            .frame(width: screen.size.width)
                            .opacity(colorScheme == .dark ? 0.6 : 1)
                    }
                    .frame(width: screen.size.width, height: screen.size.height)
                }
                .ignoresSafeArea(.container, edges: [.horizontal, .bottom])
                .ignoresSafeArea(.keyboard, edges: .bottom)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
    }
}

extension View {
    func wavesBackground(pageColor: Color = Color(.systemBackground)) -> some View {
        modifier(WavesBackground(pageColor: pageColor))
    }
}

#Preview("Waves") {
    Text("Diratna").wavesBackground()
}
