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
    var email = ""
    /// The answers that depend on the account type.
    var details = AccountDetails()
    var password = ""
    var confirmPassword = ""
    var acceptedTerms = false

    /// Fields the user already left; errors are only shown for these.
    var touched: Set<Field> = []

    /// The fields that are checked.
    enum Field: CaseIterable, Hashable { case firstName, lastName, orgName, focus, area, email, password, confirm, terms }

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

    /// Returns the problem with a field, or nil when it is valid.
    func error(for field: Field) -> String? {
        switch field {
        case .firstName:
            return firstName.trimmingCharacters(in: .whitespaces).count < 2 ? L.t("اكتب اسمك الأول", "Enter your first name") : nil
        case .lastName:
            return lastName.trimmingCharacters(in: .whitespaces).isEmpty ? L.t("اكتب اسم العائلة", "Enter your last name") : nil
        case .orgName:
            guard AccountDetails.nameTitle(for: type) != nil else { return nil } // Explorers have no such field
            if details.name.trimmingCharacters(in: .whitespaces).count >= 2 { return nil }
            return type == .host ? L.t("اكتب اسم المجموعة", "Enter your community name") : L.t("اكتب اسم المحل أو الجهة", "Enter your business name")
        case .focus:
            return AccountDetails.choices(for: type).contains { $0.id == details.focus } ? nil : L.t("اختار واحد", "Choose one")
        case .area:
            return Area.find(details.area) == nil ? L.t("اختار المنطقة", "Choose an area") : nil
        case .email:
            let pattern = #"^[^\s@]+@[^\s@]+\.[A-Za-z]{2,}$"#
            if email.isEmpty { return L.t("اكتب بريدك الإلكتروني", "Enter your email") }
            return email.range(of: pattern, options: .regularExpression) == nil
                ? L.t("صيغة البريد غلط، مثال: name@mail.com", "Invalid email, e.g. name@mail.com") : nil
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

    /// Providers and Hosts answer their questions before continuing with Apple or Google,
    /// because those buttons create the account right away. Explorers can add theirs later.
    var canUseSocial: Bool {
        type == .explorer || [Field.orgName, .focus, .area].allSatisfy { error(for: $0) == nil }
    }

    var isValid: Bool {
        Field.allCases.allSatisfy { error(for: $0) == nil }
    }

    /// Shows every error, used when the user taps "Create account".
    func touchAll() {
        touched = Set(Field.allCases)
    }
}
