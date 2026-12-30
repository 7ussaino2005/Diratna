// Diratna – App entry point

import SwiftUI
import FirebaseCore

/// Configures Firebase and registers the custom font when the app launches.
final class AppDelegate: NSObject, UIApplicationDelegate {
    /// Runs once at launch: sets up Firebase and the font.
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // configure() crashes when the file is missing, so check first. RootView then explains what to do.
        if Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil {
            FirebaseApp.configure()
        }
        FontLoader.registerFonts()
        // Photos from the internet (Cloudinary listings and profile photos) are kept on the phone,
        // so scrolling back through a list shows them at once instead of downloading them again.
        URLCache.shared = URLCache(memoryCapacity: 50 * 1024 * 1024, diskCapacity: 200 * 1024 * 1024)
        return true
    }
}

/// App entry point. Applies the language, direction and appearance to every screen.
@main
struct DiratnaApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    // View models shared with the whole app through the SwiftUI environment.
    @State private var session = SessionViewModel()
    @State private var catalog = CatalogViewModel()

    @AppStorage("lang") private var lang: String = "ar"
    @AppStorage("appearance") private var appearance: String = "system"
    @AppStorage("easyRead") private var easyRead = false // Sprint 4: bigger text for seniors

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .environment(catalog)
                .environment(\.layoutDirection, lang == "ar" ? .rightToLeft : .leftToRight)
                .environment(\.locale, Locale(identifier: lang))
                // Easy Read raises the text size to at least xxLarge, but never shrinks a
                // bigger size the person already chose in iOS Settings.
                .transformEnvironment(\.dynamicTypeSize) { size in
                    if easyRead { size = max(size, .xxLarge) }
                }
                .preferredColorScheme(appearance == "dark" ? .dark : (appearance == "light" ? .light : nil))
                .tint(Theme.tealText)
                .onOpenURL { url in GoogleSignInService.handle(url) } // Google sends the person back here after signing in
                .id(lang) // rebuilds the UI when the language changes
        }
    }
}
