// Diratna – Chooses the first screen

import SwiftUI
import FirebaseCore

/// Decides which flow to show: splash, authentication, onboarding or the main app.
struct RootView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog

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
            case .blocked:
                NavigationStack { BannedView() } // F10: a banned account sees only this
            }
        }
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.35), value: session.phase)
        .font(.app(16))
        .task { await session.bootstrap() }
        .task(id: session.phase) {
            if session.phase == .signedIn { await catalog.load() }
        }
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
