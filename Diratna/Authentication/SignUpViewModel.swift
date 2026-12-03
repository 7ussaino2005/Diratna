// Validates the sign-up form and formats the Bahrain phone number for verification.
import SwiftUI

@Observable
final class SignUpViewModel {
    var firstName = ""
    var lastName = ""
    var phone = ""
    var password = ""
    var confirmation = ""
    var showsPassword = false
    var showsConfirmation = false

    var phoneDigits: String { String(phone.filter { "0123456789".contains($0) }.prefix(8)) }
    var fullPhone: String { "+973 \(phoneDigits)" }
    var canContinue: Bool {
        !firstName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !lastName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        phoneDigits.count == 8 && password.count >= 6 && password == confirmation
    }
}
