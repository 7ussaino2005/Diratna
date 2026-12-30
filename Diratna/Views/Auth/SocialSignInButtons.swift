// Diratna – F1 · Apple and Google buttons under the login and sign-up forms (Sprint 4)

import SwiftUI
import GoogleSignInSwift

/// An "or" line followed by the sign-in buttons this build can offer: Apple, then Google.
/// Shows nothing at all when neither is available, so the forms look exactly as before.
///
/// On the login screen a new person becomes an Explorer. On the sign-up screen
/// the buttons receive the account type the person picked at the top.
struct SocialSignInButtons: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.colorScheme) private var scheme
    var type: UserType = .explorer
    /// The sign-up answers for a new profile. Nil on the login screen.
    var details: AccountDetails? = nil

    private var showApple: Bool { AppleSignInAvailability.isAvailable }
    private var showGoogle: Bool { GoogleSignInService.isAvailable }

    var body: some View {
        if showApple || showGoogle {
            VStack(spacing: 14) {
                divider
                if showApple { AppleSignInButton(type: type, details: details) }
                if showGoogle { googleButton }
            }
        }
    }

    private var divider: some View {
        HStack(spacing: 10) {
            Rectangle().fill(Theme.line).frame(height: 1)
            Text(L.t("أو", "or")).font(.app(13)).foregroundStyle(Theme.muted)
            Rectangle().fill(Theme.line).frame(height: 1)
        }
    }

    /// Google's own button (logo and wording follow Google's branding rules), sized like the Apple one.
    private var googleButton: some View {
        GoogleSignInButton(scheme: scheme == .dark ? .dark : .light,
                           style: .wide,
                           state: session.isBusy ? .disabled : .normal) {
            Task { await session.signInWithGoogle(as: type, details: details) }
        }
        .frame(height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .accessibilityLabel(L.t("المتابعة بحساب Google", "Continue with Google"))
    }
}

/// How the Google button looks once Google sign-in is enabled in Firebase (it stays hidden until then).
#Preview("Google button") {
    GoogleSignInButton(scheme: .light, style: .wide, state: .normal) {}
        .frame(height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .padding()
}
