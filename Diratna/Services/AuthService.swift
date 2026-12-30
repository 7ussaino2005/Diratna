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

    /// True when the account logs in with an email and password (not only Apple or Google),
    /// so the password can be changed in the app.
    var usesPassword: Bool {
        auth.currentUser?.providerData.contains { $0.providerID == "password" } ?? false
    }

    /// Sprint 4: changes the password in the app. Firebase asks for the current password first
    /// (re-authentication), so someone holding an unlocked phone cannot change it.
    func changePassword(current: String, new: String) async throws {
        guard let user = auth.currentUser, let email = user.email else {
            throw NSError(domain: "Diratna", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: L.t("يُرجى تسجيل الدخول مرة أخرى", "Please log in again")])
        }
        let credential = EmailAuthProvider.credential(withEmail: email, password: current)
        _ = try await user.reauthenticate(with: credential)
        try await user.updatePassword(to: new)
    }

    /// Sprint 4: asks for the password again before deleting the account, so someone holding an
    /// unlocked phone cannot delete it.
    func reauthenticate(password: String) async throws {
        guard let user = auth.currentUser, let email = user.email else {
            throw NSError(domain: "Diratna", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: L.t("يُرجى تسجيل الدخول مرة أخرى", "Please log in again")])
        }
        let credential = EmailAuthProvider.credential(withEmail: email, password: password)
        _ = try await user.reauthenticate(with: credential)
    }

    /// True when the last sign-in was in the past 5 minutes. Firebase deletes an account only after a recent sign-in.
    var signedInRecently: Bool {
        guard let last = auth.currentUser?.metadata.lastSignInDate else { return false }
        return Date().timeIntervalSince(last) < 5 * 60
    }

    /// Deletes the signed-in Firebase login.
    func deleteAccount() async throws {
        try await auth.currentUser?.delete()
    }

    /// Emails a verification link to the current user.
    func sendEmailVerification() async throws {
        try await auth.currentUser?.sendEmailVerification()
    }

    /// Reloads the user from the server and returns whether the email is now verified.
    /// Throws when the server can't be reached, so the screen can say so instead of "not verified yet".
    func reloadVerified() async throws -> Bool {
        try await auth.currentUser?.reload()
        return auth.currentUser?.isEmailVerified ?? false
    }

    /// A wrong email or password (these count towards the login limit).
    static func isWrongLogin(_ error: Error) -> Bool {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain, let code = AuthErrorCode(rawValue: nsError.code) else { return false }
        return [.wrongPassword, .invalidCredential, .userNotFound].contains(code)
    }

    /// Turns Firebase error codes into friendly Arabic / English messages.
    static func message(for error: Error) -> String {
        let nsError = error as NSError
        guard nsError.domain == AuthErrorDomain, let code = AuthErrorCode(rawValue: nsError.code) else { return error.localizedDescription }
        switch code {
        case .wrongPassword, .invalidCredential:
            return L.t("كلمة المرور غير صحيحة، حاول مرة أخرى", "Wrong password, please try again")
        case .userNotFound:
            return L.t("لا يوجد حساب بهذه البيانات", "No account found")
        case .emailAlreadyInUse:
            return L.t("هذا البريد الإلكتروني مسجّل مسبقاً", "This email is already registered")
        case .invalidEmail:
            return L.t("صيغة البريد الإلكتروني غير صحيحة", "Invalid email address")
        case .weakPassword:
            return L.t("كلمة المرور ضعيفة", "Password is too weak")
        case .networkError:
            return L.t("تأكد من اتصالك بالإنترنت", "Check your internet connection")
        case .tooManyRequests:
            return L.t("محاولات كثيرة، حاول مرة أخرى لاحقاً", "Too many attempts, try again later")
        case .requiresRecentLogin:
            return L.t("لأمان حسابك، سجّل الخروج ثم سجّل الدخول مرة أخرى وحاول مجدداً", "For your safety, log out and in again, then try")
        case .operationNotAllowed:
            return L.t("طريقة الدخول هذه غير مفعّلة بعد في Firebase", "This sign-in method isn't enabled in Firebase yet")
        default:
            return error.localizedDescription
        }
    }
}
