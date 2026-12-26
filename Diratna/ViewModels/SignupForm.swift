// Diratna – F1 · Sign-up validation

import Foundation
import Observation

/// Sign-up form state with live validation.
@MainActor
@Observable
final class SignupForm {
    var type: UserType = .explorer
    var firstName = ""
    var lastName = ""
    var username = ""
    var email = ""
    var phone = ""
    var password = ""
    var confirmPassword = ""
    var acceptedTerms = false

    /// Fields the user already left; errors are only shown for these.
    var touched: Set<Field> = []

    /// The fields that are checked.
    enum Field: Hashable { case firstName, lastName, username, email, phone, password, confirm, terms }

    /// Password rules shown as a live checklist.
    struct Rule: Identifiable {
        let id: String
        let title: String
        let check: (String) -> Bool
    }

    let rules: [Rule] = [
        Rule(id: "len", title: L.t("8 أحرف أو أكثر", "8+ characters")) { $0.count >= 8 },
        Rule(id: "upper", title: L.t("حرف كبير (A-Z)", "Uppercase (A-Z)")) { $0.rangeOfCharacter(from: .uppercaseLetters) != nil },
        Rule(id: "lower", title: L.t("حرف صغير (a-z)", "Lowercase (a-z)")) { $0.rangeOfCharacter(from: .lowercaseLetters) != nil },
        Rule(id: "digit", title: L.t("رقم (0-9)", "Number (0-9)")) { $0.rangeOfCharacter(from: .decimalDigits) != nil },
        Rule(id: "symbol", title: L.t("رمز مثل @ # $ !", "Symbol like @ # $ !")) { $0.rangeOfCharacter(from: CharacterSet.alphanumerics.inverted) != nil }
    ]

    /// 0...5, the number of password rules met.
    var strength: Int { password.isEmpty ? 0 : rules.filter { $0.check(password) }.count }

    /// The strength as a word.
    var strengthLabel: String {
        switch strength {
        case 0: ""
        case 1: L.t("ضعيفة جداً", "Very weak")
        case 2: L.t("ضعيفة", "Weak")
        case 3: L.t("متوسطة", "Fair")
        case 4: L.t("جيدة", "Good")
        default: L.t("قوية", "Strong")
        }
    }

    /// A Bahraini mobile number has 8 digits and starts with 3 or 6.
    static func isBahrainiMobile(_ phone: String) -> Bool {
        let digits = phone.filter(\.isNumber)
        return digits.count == 8 && (digits.hasPrefix("3") || digits.hasPrefix("6"))
    }

    /// Returns the problem with a field, or nil when it is valid.
    func error(for field: Field) -> String? {
        switch field {
        case .firstName:
            return firstName.trimmingCharacters(in: .whitespaces).count < 2 ? L.t("اكتب اسمك الأول", "Enter your first name") : nil
        case .lastName:
            return lastName.trimmingCharacters(in: .whitespaces).isEmpty ? L.t("اكتب اسم العائلة", "Enter your last name") : nil
        case .username:
            let u = username.lowercased()
            if u.isEmpty { return L.t("اختار اسم مستخدم", "Choose a username") }
            let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789_.")
            if u.count < 3 || u.count > 20 || u.unicodeScalars.contains(where: { !allowed.contains($0) }) {
                return L.t("من 3 إلى 20 حرف إنجليزي أو رقم أو _ أو . بس", "3–20 English letters, numbers, _ or . only")
            }
            return nil
        case .email:
            let pattern = #"^[^\s@]+@[^\s@]+\.[A-Za-z]{2,}$"#
            if email.isEmpty { return L.t("اكتب بريدك الإلكتروني", "Enter your email") }
            return email.range(of: pattern, options: .regularExpression) == nil
                ? L.t("صيغة البريد غلط، مثال: name@mail.com", "Invalid email, e.g. name@mail.com") : nil
        case .phone:
            return Self.isBahrainiMobile(phone) ? nil : L.t("رقم بحريني من 8 أرقام يبدأ بـ 3 أو 6", "An 8-digit Bahraini number starting with 3 or 6")
        case .password:
            if password.isEmpty { return L.t("اكتب كلمة المرور", "Enter a password") }
            return strength < rules.count ? L.t("كلمة المرور ما تطابق الشروط", "Password doesn't meet the rules") : nil
        case .confirm:
            if confirmPassword.isEmpty { return L.t("أكّد كلمة المرور", "Confirm your password") }
            return confirmPassword != password ? L.t("كلمتين المرور مو متطابقة", "Passwords don't match") : nil
        case .terms:
            return acceptedTerms ? nil : L.t("لازم توافق على الشروط", "You must accept the terms")
        }
    }

    /// Error to display under a field (only after the user touched it).
    func visibleError(_ field: Field) -> String? { touched.contains(field) ? error(for: field) : nil }

    var isValid: Bool {
        [Field.firstName, .lastName, .username, .email, .phone, .password, .confirm, .terms].allSatisfy { error(for: $0) == nil }
    }

    /// Shows every error, used when the user taps "Create account".
    func touchAll() {
        touched = [.firstName, .lastName, .username, .email, .phone, .password, .confirm, .terms]
    }
}
