// Reads the registered user's details and handles logging out.
import SwiftUI

@Observable
class ProfileViewModel {
    var firstName = ""
    var lastName = ""
    var email = ""
    var phone = ""
    var xp = 350              // XP is Ali's feature (F7)
    var activitiesDone = 12
    var savedCount = 2
    var showLogoutAlert = false

    var fullName: String {
        let name = "\(firstName) \(lastName)".trimmingCharacters(in: .whitespaces)
        return name.isEmpty ? "Guest" : name
    }

    // Load the user saved during Sign Up / Login
    func load() {
        let defaults = UserDefaults.standard
        firstName = defaults.string(forKey: "firstName") ?? ""
        lastName  = defaults.string(forKey: "lastName") ?? ""
        email     = defaults.string(forKey: "email") ?? ""
        phone     = defaults.string(forKey: "phone") ?? ""
    }

    // Ends the session; RootView returns to Login automatically
    // TODO Sprint 2: Firebase sign out
    func logOut() {
        UserDefaults.standard.set(false, forKey: "isLoggedIn")
    }
}
