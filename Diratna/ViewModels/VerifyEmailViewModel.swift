// Diratna – F1 · Email verification screen logic

import Foundation
import Observation

/// The "Check your email" step after sign-up: checking the link, resending it (once a minute)
/// and starting again with another email.
@MainActor
@Observable
final class VerifyEmailViewModel {
    /// A line shown above the buttons: good news, a gentle warning, or a problem.
    enum Notice: Equatable {
        case info(String), warning(String), problem(String)

        /// The words of the message, also read aloud by VoiceOver when it appears.
        var text: String {
            switch self {
            case .info(let text), .warning(let text), .problem(let text): text
            }
        }
    }

    /// Seconds to wait before the link can be sent again (Firebase also limits how often).
    static let resendSeconds = 60

    var isChecking = false
    var isResending = false
    var isChangingEmail = false
    var notice: Notice?
    /// Why removing the account failed, shown in the "Change email" sheet only. It is kept here and
    /// not in the session, so it can't show up on the next screen.
    var changeEmailProblem: String?
    /// When the last link was sent; the resend button waits a minute after it.
    private(set) var sentAt: Date?

    /// Picks up when the last link was sent, so the wait continues if the app was closed.
    func start(uid: String?) {
        sentAt = uid.flatMap { Self.lastSent(uid: $0) }
    }

    func secondsLeft(at now: Date) -> Int {
        guard let sentAt else { return 0 }
        // Never more than a minute, even if the phone's clock was moved back after the link was sent.
        return min(Self.resendSeconds, max(0, Self.resendSeconds - Int(now.timeIntervalSince(sentAt))))
    }

    /// Asks Firebase whether the link was opened. When it was, the session moves on to the next step.
    func checkVerified(_ session: SessionViewModel) async {
        guard !isChecking else { return }
        isChecking = true
        notice = nil
        defer { isChecking = false }
        do {
            let verified = try await session.checkEmailVerified()
            if !verified {
                notice = .warning(L.t("لم يُؤكَّد بريدك بعد. افتح الرابط في الرسالة، ثم حاول مرة أخرى.",
                                      "Your email isn't verified yet. Open the link in the email, then try again."))
            }
        } catch {
            notice = .problem(AuthService.message(for: error))
        }
    }

    /// Sends the link again, at most once a minute.
    func resend(_ session: SessionViewModel) async {
        guard secondsLeft(at: Date()) == 0, !isResending else { return }
        isResending = true
        notice = nil
        defer { isResending = false }
        do {
            try await session.resendVerification()
            let now = Date()
            sentAt = now
            if let uid = session.user?.id { Self.rememberSent(uid: uid, at: now) }
            notice = .info(L.t("أرسلنا رابطاً جديداً إلى بريدك.", "We sent a new link to your email."))
        } catch {
            notice = .problem(AuthService.message(for: error))
        }
    }

    /// Removes this unverified account (after checking the password), so the person can sign up again
    /// with the right email. Returns false and leaves the reason in `changeEmailProblem` when it fails.
    func changeEmail(_ session: SessionViewModel, password: String) async -> Bool {
        guard !isChangingEmail else { return false }
        isChangingEmail = true
        changeEmailProblem = nil
        defer { isChangingEmail = false }
        // The session's own message (such as a sign-up warning for the next screen) is put back afterwards.
        let earlier = session.errorMessage
        session.errorMessage = nil
        if await session.deleteAccount(password: password) { return true }
        changeEmailProblem = session.errorMessage
            ?? L.t("تعذّر حذف الحساب. حاول مرة أخرى.", "Couldn't remove the account. Please try again.")
        session.errorMessage = earlier
        return false
    }

    // MARK: When the last link was sent (kept on this phone)

    private static func key(_ uid: String) -> String { "verificationSentAt." + uid }

    static func rememberSent(uid: String, at date: Date = Date()) {
        UserDefaults.standard.set(date, forKey: key(uid))
    }

    static func lastSent(uid: String) -> Date? {
        UserDefaults.standard.object(forKey: key(uid)) as? Date
    }
}
