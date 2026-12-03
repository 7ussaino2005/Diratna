// Validates the sprint login credentials and tracks the inline error.
import SwiftUI

@Observable
class LoginViewModel {
    var email = ""
    var password = ""
    var showPassword = false
    var showError = false

    func login() -> Bool {
        // TODO Sprint 2: Firebase Auth
        let isValid = email.contains("@") && password.count >= 6
        showError = !isValid
        return isValid
    }
}
