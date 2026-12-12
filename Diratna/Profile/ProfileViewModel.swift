// Handles logging out. The user's details come from SessionViewModel.
import SwiftUI

@Observable
class ProfileViewModel {
    var showLogoutAlert = false

    // RootView watches this value, logs out of Firebase and returns to Login
    func logOut() {
        UserDefaults.standard.set(false, forKey: "isLoggedIn")
    }
}
