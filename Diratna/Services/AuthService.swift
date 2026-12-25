// Diratna – F1 · Firebase Authentication

import Foundation
import FirebaseAuth

/// Thin wrapper around Firebase Authentication.
@MainActor
final class AuthService {
    static let shared = AuthService()
    private init() {}

    private var auth: Auth { Auth.auth() }

    var currentUID: String? { auth.currentUser?.uid }
    var isEmailVerified: Bool { auth.currentUser?.isEmailVerified ?? false }

    /// Creates an account and returns its user id.
    func signUp(email: String, password: String) async throws -> String {
        let result = try await auth.createUser(withEmail: email, password: password)
        return result.user.uid
    }

    /// Logs in and returns the user id.
    func signIn(email: String, password: String) async throws -> String {
        let result = try await auth.signIn(withEmail: email, password: password)
        return result.user.uid
    }

    /// Deletes the account that was just created (used when saving the profile fails).
    func deleteCurrentUser() async {
        try? await auth.currentUser?.delete()
    }

    /// Logs the user out on this device.
    func signOut() throws {
        try auth.signOut()
    }

    /// Emails a password reset link.
    func sendPasswordReset(to email: String) async throws {
        try await auth.sendPasswordReset(withEmail: email)
    }

    /// Emails a verification link to the current user.
    func sendEmailVerification() async throws {
        try await auth.currentUser?.sendEmailVerification()
    }

    /// Reloads the user from the server and returns whether the email is now verified.
    func reloadVerified() async -> Bool {
        try? await auth.currentUser?.reload()
        return auth.currentUser?.isEmailVerified ?? false
    }

    /// Turns Firebase error codes into friendly Arabic / English messages.
    static func message(for error: Error) -> String {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain, let code = AuthErrorCode(rawValue: nsError.code) else { return error.localizedDescription }
        switch code {
        case .wrongPassword, .invalidCredential:
            return L.t("كلمة المرور غلط، حاول مرة ثانية", "Wrong password, please try again")
        case .userNotFound:
            return L.t("ما في حساب بهالبيانات", "No account found")
        case .emailAlreadyInUse:
            return L.t("هذا البريد مسجّل من قبل", "This email is already registered")
        case .invalidEmail:
            return L.t("صيغة البريد غلط", "Invalid email address")
        case .weakPassword:
            return L.t("كلمة المرور ضعيفة", "Password is too weak")
        case .networkError:
            return L.t("تأكد من اتصالك بالإنترنت", "Check your internet connection")
        case .tooManyRequests:
            return L.t("محاولات كثيرة، جرّب بعد شوي", "Too many attempts, try again later")
        case .operationNotAllowed:
            return L.t("طريقة الدخول هذي مو مفعّلة بعد في Firebase", "This sign-in method isn't enabled in Firebase yet")
        default:
            return error.localizedDescription
        }
    }
}
