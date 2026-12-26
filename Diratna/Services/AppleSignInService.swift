// Diratna – F1 · Sign in with Apple (Sprint 4)

import Foundation
import AuthenticationServices
import CryptoKit
import FirebaseAuth

/// Turns an Apple ID sign-in into a Firebase sign-in.
///
/// How it works, step by step:
/// 1. The app makes a random text called a **nonce** and keeps it.
/// 2. Apple gets the SHA-256 hash of that nonce inside the request.
/// 3. Apple sends back an identity token that contains the same hash.
/// 4. Firebase checks the token and the original nonce together, so a
///    token stolen from somewhere else cannot be reused here.
@MainActor
final class AppleSignInService {
    static let shared = AppleSignInService()
    private init() {}

    /// The nonce for the request that is in progress.
    private var currentNonce: String?

    /// What we learned about the person after a successful sign-in.
    struct Result {
        let uid: String
        let email: String
        let firstName: String
        let lastName: String
        /// True when Firebase has never seen this Apple ID before.
        let isNewUser: Bool
    }

    /// Call this when building the `SignInWithAppleButton` request.
    func configure(_ request: ASAuthorizationAppleIDRequest) {
        let nonce = Self.randomNonce()
        currentNonce = nonce
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(nonce)
    }

    /// Call this with what the button returns. Signs the person in to Firebase.
    func signIn(with authorization: ASAuthorization) async throws -> Result {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential,
              let nonce = currentNonce,
              let tokenData = credential.identityToken,
              let token = String(data: tokenData, encoding: .utf8) else {
            throw AppleSignInError.badResponse
        }
        currentNonce = nil

        let firebaseCredential = OAuthProvider.appleCredential(withIDToken: token,
                                                               rawNonce: nonce,
                                                               fullName: credential.fullName)
        let auth = try await Auth.auth().signIn(with: firebaseCredential)
        let user = auth.user

        // Apple only sends the name and email the FIRST time. After that we
        // fall back to what Firebase stored for the account.
        let email = credential.email ?? user.email ?? ""
        let first = credential.fullName?.givenName ?? ""
        let last = credential.fullName?.familyName ?? ""
        return Result(uid: user.uid,
                      email: email,
                      firstName: first,
                      lastName: last,
                      isNewUser: auth.additionalUserInfo?.isNewUser ?? false)
    }

    // MARK: Helpers

    /// A random string of letters and numbers, 32 characters long.
    private static func randomNonce(length: Int = 32) -> String {
        let chars = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._")
        var bytes = [UInt8](repeating: 0, count: length)
        _ = SecRandomCopyBytes(kSecRandomDefault, length, &bytes)
        return String(bytes.map { chars[Int($0) % chars.count] })
    }

    /// The SHA-256 hash of a string, as lowercase hex.
    private static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

enum AppleSignInError: LocalizedError {
    case badResponse
    case cancelled

    var errorDescription: String? {
        switch self {
        case .badResponse: L.t("ما قدرنا نقرأ رد Apple، حاول مرة ثانية", "Could not read Apple's response, please try again")
        case .cancelled: nil
        }
    }
}
