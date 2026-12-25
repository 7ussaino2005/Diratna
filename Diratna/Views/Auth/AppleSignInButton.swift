// Diratna – F1 · Sign in with Apple button (Sprint 4)

import SwiftUI
import AuthenticationServices

/// An "or" line followed by Apple's own sign-in button.
///
/// On the login screen a new person becomes an Explorer. On the sign-up screen
/// the button receives the account type the person picked at the top.
struct AppleSignInButton: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.colorScheme) private var scheme
    var type: UserType = .explorer

    var body: some View {
        if AppleSignInAvailability.isAvailable { content }
    }

    private var content: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Rectangle().fill(Theme.line).frame(height: 1)
                Text(L.t("أو", "or")).font(.app(13)).foregroundStyle(Theme.muted)
                Rectangle().fill(Theme.line).frame(height: 1)
            }
            SignInWithAppleButton(.continue) { request in
                AppleSignInService.shared.configure(request)
            } onCompletion: { outcome in
                Task { await session.signInWithApple(outcome, as: type) }
            }
            .signInWithAppleButtonStyle(scheme == .dark ? .white : .black)
            .frame(height: 52)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .disabled(session.isBusy)
            .accessibilityLabel(L.t("المتابعة بحساب Apple", "Continue with Apple"))
        }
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
