// Diratna – F1 · Sign in with Apple button (Sprint 4)

import SwiftUI
import AuthenticationServices

/// Apple's own sign-in button, wired to `SessionViewModel.signInWithApple`.
/// `SocialSignInButtons` decides when to show it and adds the "or" line above it.
struct AppleSignInButton: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.colorScheme) private var scheme
    /// The account type for a brand-new profile (Explorer on the login screen).
    var type: UserType = .explorer
    var details: AccountDetails? = nil

    var body: some View {
        SignInWithAppleButton(.continue) { request in
            AppleSignInService.shared.configure(request)
        } onCompletion: { outcome in
            Task { await session.signInWithApple(outcome, as: type, details: details) }
        }
        .signInWithAppleButtonStyle(scheme == .dark ? .white : .black)
        .frame(height: 52)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .disabled(session.isBusy)
        .accessibilityLabel(L.t("المتابعة بحساب Apple", "Continue with Apple"))
    }
}

/// Whether this build is allowed to offer Sign in with Apple.
///
/// Simulator builds always carry the entitlement (see `CODE_SIGN_ENTITLEMENTS` in the project).
/// On a real iPhone the entitlement comes from the provisioning profile, and a free
/// Personal Team cannot have it, so the button hides itself instead of failing.
enum AppleSignInAvailability {
    static let isAvailable: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        guard let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
              let data = try? Data(contentsOf: url),
              let text = String(data: data, encoding: .isoLatin1) else { return false }
        return text.contains("com.apple.developer.applesignin")
        #endif
    }()
}
