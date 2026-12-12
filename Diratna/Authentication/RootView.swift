// Diratna – Chooses the first screen

import SwiftUI
import FirebaseCore

/// Decides which flow to show: splash, authentication, onboarding or the main app.
struct RootView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    /// The Profile screen (F6) sets this to false when the user logs out.
    @AppStorage("isLoggedIn") private var isLoggedIn = false

    var body: some View {
        if FirebaseApp.app() == nil {
            MissingFirebaseView()
        } else {
            flow
        }
    }

    /// The screens for each phase of the session.
    private var flow: some View {
        ZStack {
            switch session.phase {
            case .loading:
                SplashView()
            case .signedOut:
                AuthFlowView()
            case .verifyEmail:
                NavigationStack { VerifyEmailView() }
            case .onboarding:
                NavigationStack { InterestsView() }
            case .signedIn:
                MainTabView()
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.35), value: session.phase)
        .font(.app(16))
        .task { await session.bootstrap() }
        .task(id: session.phase) {
            if session.phase == .signedIn {
                shareUserWithProfile()
                await catalog.load()
            }
        }
        .onChange(of: isLoggedIn) { _, loggedIn in
            if !loggedIn, session.phase == .signedIn { session.logout() }
        }
    }

    /// The Profile screen (F6) reads the user from UserDefaults.
    private func shareUserWithProfile() {
        guard let user = session.user else { return }
        let defaults = UserDefaults.standard
        defaults.set(user.firstName, forKey: "firstName")
        defaults.set(user.lastName, forKey: "lastName")
        defaults.set(user.email, forKey: "email")
        defaults.set(user.phone, forKey: "phone")
        isLoggedIn = true
    }
}

/// Shown to developers who have not added their GoogleService-Info.plist yet.
struct MissingFirebaseView: View {
    var body: some View {
        ContentUnavailableView {
            Label(L.t("Firebase مو جاهز", "Firebase isn't set up"), systemImage: "flame")
        } description: {
            Text(L.t("ضيف ملف GoogleService-Info.plist داخل مجلد Diratna وشغّل التطبيق مرة ثانية. الخطوات في README.",
                     "Add GoogleService-Info.plist to the Diratna folder and run the app again. The steps are in the README."))
        }
    }
}
