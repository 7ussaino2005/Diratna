// Presents the existing login form and its inline invalid-credentials state.
import SwiftUI

struct LoginView: View {
    @State private var vm = LoginViewModel()
    var onLogin: () -> Void = {}

    init(showsError: Bool = false, onLogin: @escaping () -> Void = {}) {
        let model = LoginViewModel()
        model.showError = showsError
        if showsError {
            model.email = "hussain.alaskari@Diratna.com"
            model.password = "12345"
        }
        _vm = State(initialValue: model)
        self.onLogin = onLogin
    }

    var body: some View {
        AuthPage {
            AuthHeading(title: "Welcome to\nDiratna",
                        subtitle: "Log in to explore activities, places and experiences in Bahrain.",
                        showsLogo: true, topPadding: 20)
            AuthField(title: "Email", icon: "envelope", hasError: vm.showError) {
                TextField("Email", text: $vm.email)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
            AuthPasswordField(title: "Password", password: $vm.password,
                              isVisible: $vm.showPassword, hasError: vm.showError)
            if vm.showError {
                Text("Incorrect email or password. Please try again.")
                    .font(.footnote).foregroundStyle(Color.dRed)
                    .accessibilityAddTraits(.updatesFrequently)
            }
            Button {
                // TODO Sprint 2: Firebase password reset
            } label: {
                Text("Forgot Password?")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.dTeal)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .trailing)
            Button("Log In") {
                if vm.login() { onLogin() }
            }
            .buttonStyle(DiratnaButtonStyle())
            NavigationLink(value: OnboardingRoute.signUp) {
                HStack(spacing: 4) {
                    Text("Don't have an account?").foregroundStyle(.secondary)
                    Text("Sign Up").bold().foregroundStyle(Color.dTeal)
                }
                .font(.footnote)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .toolbar(.hidden, for: .navigationBar)
        .tint(.dTeal)
    }
}

#Preview("Login") { OnboardingNavigationView() }
#Preview("Login Error") { OnboardingNavigationView(showsError: true) }
#Preview("Login · Dark") { OnboardingNavigationView().preferredColorScheme(.dark) }
