// Controls startup and presents the same onboarding flow in the app and previews.
import SwiftUI

enum OnboardingRoute: Hashable {
    case signUp, verification(String), interests
}

struct RootView: View {
    @State private var isLaunching = true

    var body: some View {
        if isLaunching {
            SplashView().task {
                do {
                    try await Task.sleep(for: .milliseconds(1500))
                    isLaunching = false
                } catch is CancellationError {
                    return
                } catch {
                    isLaunching = false
                }
            }
        } else {
            OnboardingNavigationView()
        }
    }
}

struct OnboardingNavigationView: View {
    var showsError = false
    @State private var isSignedIn = false
    @State private var path: [OnboardingRoute] = []

    var body: some View {
        if isSignedIn {
            MainTabView()
        } else {
            NavigationStack(path: $path) {
                LoginView(showsError: showsError, onLogin: enterApp)
                    .navigationDestination(for: OnboardingRoute.self) { route in
                        switch route {
                        case .signUp:
                            SignUpView { path.append(.verification($0)) }
                        case .verification(let phone):
                            VerificationView(phone: phone) { path.append(.interests) }
                        case .interests:
                            InterestsView(onContinue: enterApp)
                        }
                    }
            }
            .tint(.dTeal)
        }
    }

    private func enterApp() {
        isSignedIn = true
        path.removeAll()
    }
}

#Preview("Startup") { RootView() }
