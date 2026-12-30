// Diratna – F1 · Stops login with one email after too many wrong passwords

import Foundation

/// After 5 wrong passwords, login with that email stops for 15 minutes.
/// The count is kept on this phone (UserDefaults). Firebase also limits wrong tries on its server.
enum LoginLimiter {
    static let maxTries = 5
    static let lockMinutes = 15

    private static var defaults: UserDefaults { .standard }
    private static func countKey(_ email: String) -> String { "login.tries." + email }
    private static func lockKey(_ email: String) -> String { "login.lockedUntil." + email }

    /// The time the email opens again, or nil when it is not locked.
    static func lockedUntil(_ email: String) -> Date? {
        let seconds = defaults.double(forKey: lockKey(email))
        guard seconds > 0 else { return nil }
        let until = Date(timeIntervalSince1970: seconds)
        if until > Date() { return until }
        clear(email) // the 15 minutes are over
        return nil
    }

    /// Counts one wrong password and returns the tries left. 0 means the email is now locked.
    static func recordFailure(_ email: String) -> Int {
        let count = defaults.integer(forKey: countKey(email)) + 1
        guard count < maxTries else {
            defaults.set(Date().addingTimeInterval(TimeInterval(lockMinutes * 60)).timeIntervalSince1970, forKey: lockKey(email))
            defaults.removeObject(forKey: countKey(email))
            return 0
        }
        defaults.set(count, forKey: countKey(email))
        return maxTries - count
    }

    /// A correct login starts the count again.
    static func clear(_ email: String) {
        defaults.removeObject(forKey: countKey(email))
        defaults.removeObject(forKey: lockKey(email))
    }

    /// "Login with this email is stopped… try again in 12 minutes."
    static func lockedMessage(until: Date) -> String {
        let minutes = max(1, Int((until.timeIntervalSinceNow / 60).rounded(.up)))
        let lockText = L.arabicCount(lockMinutes, one: "دقيقة واحدة", two: "دقيقتين", few: "دقائق", many: "دقيقة")
        let waitText = L.arabicCount(minutes, one: "دقيقة واحدة", two: "دقيقتين", few: "دقائق", many: "دقيقة")
        return L.t("تم إيقاف تسجيل الدخول بهذا البريد الإلكتروني لمدة \(lockText) بعد \(maxTries) محاولات خاطئة. حاول مرة أخرى بعد \(waitText).",
                   "Login with this email is stopped for \(lockMinutes) minutes after \(maxTries) wrong tries. Try again in \(L.plural(minutes, "minute", "minutes")).")
    }

    /// "2 tries left" after a wrong password.
    static func triesLeftMessage(_ left: Int) -> String {
        let arabic = left == 1 ? "تبقّت لك محاولة واحدة" : left == 2 ? "تبقّت لك محاولتان" : "تبقّت لك \(left) محاولات"
        return L.t(arabic, "\(L.plural(left, "try", "tries")) left")
    }
}
