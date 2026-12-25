// Diratna – F1 · Sign in with Google (Sprint 4)

import Foundation
import UIKit
import FirebaseCore
import FirebaseAuth
import GoogleSignIn

/// Turns a Google account sign-in into a Firebase sign-in.
///
/// How it works, step by step:
/// 1. Google's SDK opens Google's own sign-in page in a secure sheet, so the app never sees the password.
/// 2. Google returns an **ID token** (who the person is) and an **access token**.
/// 3. Firebase checks the ID token with Google and signs the person in to Diratna.
///
/// One-time set-up by the project owner: enable **Google** under Authentication → Sign-in method in the
/// Firebase console, download the new `GoogleService-Info.plist` (it then contains `CLIENT_ID` and
/// `REVERSED_CLIENT_ID`) and copy the reversed id into the `GOOGLE_REVERSED_CLIENT_ID` build setting.
/// Until that is done the Google button hides itself (see `isAvailable`), so nothing breaks.
@MainActor
final class GoogleSignInService {
    static let shared = GoogleSignInService()
    private init() {}

    /// What we learned about the person after a successful sign-in.
    struct Result {
        let uid: String
        let email: String
        let firstName: String
        let lastName: String
        /// True when Firebase has never seen this Google account before.
        let isNewUser: Bool
    }

    /// The iOS OAuth client id that Firebase wrote into GoogleService-Info.plist.
    /// Nil until Google sign-in is enabled in the Firebase console.
    static var clientID: String? { FirebaseApp.app()?.options.clientID }

    /// Google sends the person back to the app through a URL scheme that is the client id reversed,
    /// for example `com.googleusercontent.apps.1234-abcd`.
    static var callbackScheme: String? {
        clientID.map { $0.split(separator: ".").reversed().joined(separator: ".") }
    }

    /// True when the app can offer Google: a client id exists **and** its callback scheme is registered
    /// in Info.plist, so Google's page can return to the app.
    static let isAvailable: Bool = {
        guard let scheme = callbackScheme else { return false }
        let types = Bundle.main.object(forInfoDictionaryKey: "CFBundleURLTypes") as? [[String: Any]] ?? []
        let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        return schemes.contains(scheme)
    }()

    /// Opens Google's sign-in sheet and signs the person in to Firebase.
    func signIn() async throws -> Result {
        guard let clientID = Self.clientID, Self.isAvailable else { throw GoogleSignInError.notConfigured }
        guard let presenter = Self.topViewController() else { throw GoogleSignInError.noScreen }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)

        let signIn = try await GIDSignIn.sharedInstance.signIn(withPresenting: presenter)
        let googleUser = signIn.user
        guard let idToken = googleUser.idToken?.tokenString else { throw GoogleSignInError.badResponse }

        let credential = GoogleAuthProvider.credential(withIDToken: idToken,
                                                       accessToken: googleUser.accessToken.tokenString)
        let auth = try await Auth.auth().signIn(with: credential)
        return Result(uid: auth.user.uid,
                      email: googleUser.profile?.email ?? auth.user.email ?? "",
                      firstName: googleUser.profile?.givenName ?? "",
                      lastName: googleUser.profile?.familyName ?? "",
                      isNewUser: auth.additionalUserInfo?.isNewUser ?? false)
    }

    /// Give Google the URL it opens when it sends the person back to the app.
    @discardableResult
    static func handle(_ url: URL) -> Bool { GIDSignIn.sharedInstance.handle(url) }

    /// True when the person closed Google's sheet without finishing. That is not a mistake, so no message.
    static func isCancellation(_ error: Error) -> Bool {
        (error as? GIDSignInError)?.code == .canceled
    }

    /// The view controller on top of the key window; Google's sheet needs one to present itself.
    private static func topViewController() -> UIViewController? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes.flatMap(\.windows).first { $0.isKeyWindow } ?? scenes.first?.windows.first
        var top = window?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}

enum GoogleSignInError: LocalizedError {
    case notConfigured, noScreen, badResponse

    var errorDescription: String? {
        switch self {
        case .notConfigured: L.t("الدخول بحساب Google مو مفعّل بعد في Firebase", "Google sign-in isn't set up in Firebase yet")
        case .noScreen: L.t("ما قدرنا نفتح صفحة Google، حاول مرة ثانية", "Could not open Google's page, please try again")
        case .badResponse: L.t("ما قدرنا نقرأ رد Google، حاول مرة ثانية", "Could not read Google's response, please try again")
        }
    }
}
