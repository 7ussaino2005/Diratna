// Diratna – F1, F5, F6, F7 · Signed-in user

import Foundation
import Observation
import AuthenticationServices

/// Holds the signed-in user and everything tied to their account
/// (login, sign-up, points, saved items, bookings).
@MainActor
@Observable
final class SessionViewModel {
    /// Which part of the app to show.
    /// `blocked` is a banned account: it only sees the ban notice (F10).
    enum Phase: Equatable { case loading, signedOut, verifyEmail, onboarding, signedIn, blocked }

    var phase: Phase = .loading
    /// Sprint 4: true once the splash has been on screen for 3.5 seconds, so it is never cut short.
    var splashFinished = false
    var user: AppUser?

    var bookings: [Booking] = []
    var errorMessage: String?
    var isBusy = false

    private let auth = AuthService.shared
    private let store = FirestoreService.shared
    /// Follows the signed-in profile live (F10). Cancelled on log out.
    @ObservationIgnored private var watcher: Task<Void, Never>?

    // MARK: Start-up

    /// Restores the saved session when the app opens, so the user stays logged in.
    func bootstrap() async {
        guard phase == .loading else { return } // the view is rebuilt when the language changes
        // Sprint 4: the splash stays on screen for 3.5 seconds while the saved session loads behind it.
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(3.5))
            self?.splashFinished = true
        }
        guard let uid = auth.currentUID else {
            phase = .signedOut
            return
        }
        let loaded: AppUser?
        do {
            loaded = try await store.fetchUser(uid: uid)
        } catch {
            phase = .signedOut
            return
        }
        guard let loaded else {
            // The profile is gone. If this phone was deleting this account, the login is deleted too.
            await finishDeletedLogin(uid: uid)
            phase = .signedOut
            return
        }
        user = loaded
        phase = nextPhase(for: loaded)
        watchAccount()
        await loadBookings()
    }

    /// A banned account only sees the ban notice. New users verify their email and
    /// choose interests before they reach Home.
    private func nextPhase(for user: AppUser) -> Phase {
        if user.status == .banned { return .blocked }
        guard user.interests.isEmpty else { return .signedIn }
        return auth.isEmailVerified ? .onboarding : .verifyEmail
    }

    // MARK: Login / sign-up

    /// Logs in with an email or a username, and a password. A username is looked up to find its email.
    /// After 5 wrong passwords, login to that account stops for 15 minutes (LoginLimiter).
    func login(identifier: String, password: String) async {
        errorMessage = nil
        let id = identifier.trimmingCharacters(in: .whitespaces).lowercased()
        guard !id.isEmpty, !password.isEmpty else {
            errorMessage = L.t("اكتب البريد أو اسم المستخدم، وكلمة المرور", "Enter your email or username, and your password")
            return
        }
        isBusy = true
        defer { isBusy = false }
        var email = id
        if !id.contains("@") {
            let notFound = L.t("لم نجد اسم المستخدم هذا. تأكد منه، أو سجّل الدخول ببريدك الإلكتروني.",
                               "We couldn't find this username. Check it, or log in with your email.")
            // A username is 3-20 of a-z, 0-9, _ and . so anything else is not looked up.
            guard id.range(of: "^[a-z0-9_.]{3,20}$", options: .regularExpression) != nil else {
                errorMessage = notFound
                return
            }
            do {
                guard let found = try await store.email(forUsername: id) else {
                    errorMessage = notFound
                    return
                }
                email = found.lowercased()
            } catch {
                errorMessage = AuthService.message(for: error)
                return
            }
        }
        // The lock follows the account's email, whether the username or the email was typed.
        if let until = LoginLimiter.lockedUntil(email) {
            errorMessage = LoginLimiter.lockedMessage(until: until)
            return
        }
        do {
            let uid: String
            do {
                uid = try await auth.signIn(email: email, password: password)
            } catch where AuthService.isWrongLogin(error) {
                let left = LoginLimiter.recordFailure(email)
                if left == 0, let until = LoginLimiter.lockedUntil(email) {
                    errorMessage = LoginLimiter.lockedMessage(until: until)
                } else {
                    errorMessage = AuthService.message(for: error) + "\n" + LoginLimiter.triesLeftMessage(left)
                }
                return
            }
            LoginLimiter.clear(email)
            guard let loaded = try await store.fetchUser(uid: uid) else {
                // Sprint 4: an account deleted part way on this phone is finished now; otherwise ask for help.
                if await finishDeletedLogin(uid: uid) {
                    errorMessage = L.t("تم حذف هذا الحساب. يمكنك إنشاء حساب من جديد بالبريد الإلكتروني نفسه.",
                                       "This account was deleted. You can sign up again with the same email.")
                } else {
                    try? auth.signOut()
                    errorMessage = L.t("لم نجد بيانات الحساب. تواصل معنا عبر \(SupportContact.email)",
                                       "Account data not found. Contact us at \(SupportContact.email)")
                }
                return
            }
            user = loaded
            phase = nextPhase(for: loaded)
            watchAccount()
            await loadBookings()
        } catch {
            errorMessage = AuthService.message(for: error)
        }
    }

    /// Creates the Firebase account, saves the profile and sends a verification email.
    func signUp(_ form: SignupForm) async -> Bool {
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        let email = form.email.trimmingCharacters(in: .whitespaces).lowercased()
        do {
            let uid = try await auth.signUp(email: email, password: form.password)
            var newUser = AppUser(id: uid,
                                  firstName: form.firstName.trimmingCharacters(in: .whitespaces),
                                  lastName: form.lastName.trimmingCharacters(in: .whitespaces),
                                  username: "",
                                  email: email)
            newUser.type = form.type
            do {
                newUser.username = try await freeUsername(prefix: "member", from: uid)
                try await store.createUser(newUser)
            } catch {
                await auth.deleteCurrentUser() // don't leave an account without a profile
                throw error
            }
            // F1: the verification screen waits a minute after this email before offering to resend it.
            if (try? await auth.sendEmailVerification()) != nil { VerifyEmailViewModel.rememberSent(uid: uid) }
            user = newUser
            await saveFirstDetails(form.details)
            phase = .verifyEmail
            watchAccount()
            return true
        } catch {
            errorMessage = AuthService.message(for: error)
            return false
        }
    }

    // MARK: Sign in with Apple / Google (Sprint 4)

    /// Signs in with an Apple ID. The first time, it also creates the Diratna profile.
    /// - Parameter type: the account type to use when the profile is new
    ///   (chosen on the sign-up screen; Explorer when the button is on the login screen).
    func signInWithApple(_ outcome: Swift.Result<ASAuthorization, Error>, as type: UserType = .explorer,
                         details: AccountDetails? = nil) async {
        errorMessage = nil
        let authorization: ASAuthorization
        switch outcome {
        case .success(let value):
            authorization = value
        case .failure(let error):
            switch (error as? ASAuthorizationError)?.code {
            case .canceled:
                return // closing Apple's sheet is not a mistake, so show nothing
            case .unknown:
                // iOS reports "unknown" (code 1000) when no Apple ID is signed in on the device.
                errorMessage = L.t("تأكد من تسجيل الدخول بحساب Apple في إعدادات الجهاز، ثم حاول مرة أخرى",
                                   "Make sure an Apple ID is signed in on this device, then try again")
            default:
                errorMessage = error.localizedDescription
            }
            return
        }

        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await AppleSignInService.shared.signIn(with: authorization)
            try await finishSocialSignIn(provider: "Apple", usernamePrefix: "apple",
                                         uid: result.uid, email: result.email,
                                         firstName: result.firstName, lastName: result.lastName, as: type, details: details)
        } catch {
            errorMessage = AuthService.message(for: error)
        }
    }

    /// Signs in with a Google account. The first time, it also creates the Diratna profile.
    /// - Parameter type: the account type to use when the profile is new (see `signInWithApple`).
    func signInWithGoogle(as type: UserType = .explorer, details: AccountDetails? = nil) async {
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        do {
            let result = try await GoogleSignInService.shared.signIn()
            try await finishSocialSignIn(provider: "Google", usernamePrefix: "google",
                                         uid: result.uid, email: result.email,
                                         firstName: result.firstName, lastName: result.lastName, as: type, details: details)
        } catch let error where GoogleSignInService.isCancellation(error) {
            return // closing Google's sheet is not a mistake, so show nothing
        } catch {
            errorMessage = AuthService.message(for: error)
        }
    }

    /// The part Apple and Google share once Firebase knows who the person is:
    /// a returning user continues as usual, a new user gets a Diratna profile.
    private func finishSocialSignIn(provider: String, usernamePrefix: String,
                                    uid: String, email: String,
                                    firstName: String, lastName: String, as type: UserType,
                                    details: AccountDetails?) async throws {
        // Returning user: load the profile and continue as usual.
        if let existing = try await store.fetchUser(uid: uid) {
            user = existing
            phase = nextPhase(for: existing)
            watchAccount()
            await loadBookings()
            return
        }

        // New user: Apple and Google give the name and email only once, so save them now.
        // The Firestore rules need the email to match the signed-in account.
        guard !email.isEmpty else { throw SocialSignInError.noEmail(provider) }
        let username = try await freeUsername(prefix: usernamePrefix, from: uid)
        var newUser = AppUser(id: uid,
                              firstName: firstName.isEmpty ? L.t("مستكشف", "Explorer") : firstName,
                              lastName: lastName,
                              username: username,
                              email: email)
        newUser.type = type == .admin ? .explorer : type // nobody becomes admin from sign-up
        do {
            try await store.createUser(newUser)
        } catch {
            await auth.deleteCurrentUser() // don't leave an account without a profile
            throw error
        }
        user = newUser
        if let details { await saveFirstDetails(details) }
        phase = .onboarding // Apple and Google already verified the email, so go straight to interests
        watchAccount()
    }

    /// Saves the sign-up answers of a new account. The account already exists, so a failure
    /// does not undo it: the next screens say it, and "Edit profile" can save them again.
    private func saveFirstDetails(_ details: AccountDetails) async {
        guard let current = user else { return }
        let clean = details.cleaned(for: current.type)
        guard clean != AccountDetails() else { return }
        do {
            try await store.updateUser(uid: current.id, fields: ["details": clean.data])
            user?.details = clean
        } catch {
            errorMessage = L.t("حسابك جاهز، لكن لم تُحفظ بعض بياناتك. يمكنك إضافتها من تعديل الملف الشخصي.",
                               "Your account is ready, but some details were not saved. You can add them in Edit profile.")
        }
    }

    /// Makes the hidden, unique id each account needs in the database, like `member_3f9k2x1a`. It follows the username rules
    /// (lowercase letters, digits, `_` and `.`, 3–20 characters) and is not taken yet.
    private func freeUsername(prefix: String, from uid: String) async throws -> String {
        let base = prefix + "_" + uid.lowercased().filter { $0.isLetter || $0.isNumber }.prefix(8)
        var candidate = String(base)
        var attempt = 1
        while try await store.isUsernameTaken(candidate), attempt < 10 {
            candidate = String(base.prefix(14)) + "\(attempt)"
            attempt += 1
        }
        return candidate
    }

    /// Checks with Firebase whether the user opened the link in the email.
    func checkEmailVerified() async throws -> Bool {
        let verified = try await auth.reloadVerified()
        if verified, phase != .blocked { phase = .onboarding } // F10: a ban that arrived meanwhile stays
        return verified
    }

    /// Sends the verification email again. The screen shows the message (VerifyEmailViewModel).
    func resendVerification() async throws {
        try await auth.sendEmailVerification()
    }

    /// Lets the demo continue without opening the email.
    func skipVerification() { phase = .onboarding }

    /// Saves the chosen interests and opens the app.
    func saveInterests(_ ids: [String]) async {
        guard let uid = user?.id else { return }
        errorMessage = nil
        do {
            try await store.updateUser(uid: uid, fields: ["interests": ids])
            user?.interests = ids
            if phase != .blocked { phase = .signedIn } // F10: a ban that arrived meanwhile stays
            await loadBookings()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Sends a password reset link. Returns whether it was sent and a message for the user.
    func resetPassword(email: String) async -> (sent: Bool, message: String) {
        do {
            try await auth.sendPasswordReset(to: email.trimmingCharacters(in: .whitespaces).lowercased())
            return (true, L.t("أرسلنا رابط تغيير كلمة المرور إلى بريدك الإلكتروني", "We sent a password reset link to your email"))
        } catch {
            return (false, AuthService.message(for: error))
        }
    }

    /// Ends the session and returns to the login screen.
    func logout() {
        do {
            try auth.signOut()
            clearSession()
        } catch {
            errorMessage = AuthService.message(for: error)
        }
    }

    /// Forgets everything about the signed-in account on this phone.
    private func clearSession() {
        watcher?.cancel()
        watcher = nil
        user = nil
        bookings = []
        phase = .signedOut
    }

    // MARK: Delete account (Sprint 4)

    /// Deletes this account: the hobby log, the username and the profile in Firestore, then the Firebase login.
    /// Bookings and reviews stay, so seat counts and ratings don't change. An admin account can't be deleted here.
    /// Returns false and sets `errorMessage` when something stops it.
    func deleteAccount(password: String) async -> Bool {
        guard let current = user, !current.isAdmin else { return false }
        errorMessage = nil
        isBusy = true
        defer { isBusy = false }
        do {
            // Check the password first, so a wrong one deletes nothing.
            if auth.usesPassword {
                try await auth.reauthenticate(password: password)
            } else if !auth.signedInRecently {
                errorMessage = L.t("لأمان حسابك، سجّل الخروج والدخول مرة أخرى، ثم احذف الحساب.",
                                   "For your safety, log out and in again, then delete the account.")
                return false
            }
            watcher?.cancel()
            watcher = nil
            // Remembered until the Firebase login is deleted too, so a delete that is cut short
            // (the app closes, or Firebase refuses) is finished at the next start or login on this phone.
            UserDefaults.standard.set(current.id, forKey: Self.pendingDeleteKey)
            try await store.deleteProfile(uid: current.id, username: current.username)
        } catch {
            UserDefaults.standard.removeObject(forKey: Self.pendingDeleteKey) // nothing was deleted
            errorMessage = FirestoreService.isPermissionDenied(error)
                ? L.t("رفضت قاعدة البيانات الحذف. يجب نشر قواعد firestore.rules الجديدة أولاً.",
                      "The database refused to delete it. The new firestore.rules must be published first.")
                : AuthService.message(for: error)
            if watcher == nil { watchAccount() }
            return false
        }
        // The profile is gone. Now the login; if Firebase refuses, the next start or login on this phone finishes it.
        if (try? await auth.deleteAccount()) != nil {
            UserDefaults.standard.removeObject(forKey: Self.pendingDeleteKey)
        }
        try? auth.signOut()
        clearSession()
        return true
    }

    /// Remembers the account this phone is deleting, until its Firebase login is deleted too.
    private static let pendingDeleteKey = "pendingLoginDelete"

    /// A login whose profile this phone deleted, but whose own delete was cut short. Deletes the login
    /// and signs out. Returns true when the login was deleted; false when this phone wasn't deleting
    /// this account, or Firebase refused again.
    @discardableResult
    private func finishDeletedLogin(uid: String) async -> Bool {
        guard UserDefaults.standard.string(forKey: Self.pendingDeleteKey) == uid else { return false }
        let deleted = (try? await auth.deleteAccount()) != nil
        if deleted { UserDefaults.standard.removeObject(forKey: Self.pendingDeleteKey) }
        try? auth.signOut()
        return deleted
    }

    // MARK: Profile

    /// Reloads points, rewards and saved items from Firestore.
    func refreshUser() async {
        guard let uid = user?.id, let fresh = try? await store.fetchUser(uid: uid) else { return }
        apply(fresh)
    }

    // MARK: Account access (F10)

    /// Shown when a restricted account reaches a step that is switched off for it.
    static var restrictedMessage: String {
        L.t("حسابك مقيّد، لذا هذه الخطوة معطّلة", "Your account is restricted, so this step is switched off")
    }

    /// Follows the signed-in profile live, so a restriction or a ban by an admin
    /// takes effect at once, without restarting the app.
    private func watchAccount() {
        watcher?.cancel()
        guard let uid = user?.id else { return }
        watcher = store.watchUser(uid: uid) { [weak self] fresh in self?.apply(fresh) }
    }

    /// Takes a fresh copy of the profile. A ban closes the app, and lifting it opens the app again.
    private func apply(_ fresh: AppUser) {
        guard fresh.id == user?.id else { return }
        user = fresh
        if fresh.status == .banned {
            phase = .blocked
        } else if phase == .blocked {
            phase = nextPhase(for: fresh)
        }
    }

    /// Saves the edited name and account details. Returns false if something was not saved.
    func updateProfile(firstName: String, lastName: String, details: AccountDetails) async -> Bool {
        guard let uid = user?.id else { return false }
        errorMessage = nil
        do {
            try await store.updateUser(uid: uid, fields: ["firstName": firstName, "lastName": lastName])
            user?.firstName = firstName
            user?.lastName = lastName
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
        // Saved on its own, so the name is kept even if the database refuses the details.
        guard let current = user else { return false }
        let clean = details.cleaned(for: current.type)
        // A rejected organizer can send their details for review again, even without changing them.
        let resend = current.type.isOrganizer && current.organizerReview.status == .rejected
        guard clean != current.details || resend else { return true }
        do {
            if current.type.isOrganizer, needsNewReview(old: current.details, new: clean, review: current.organizerReview) {
                // Changed activity details (or a rejected organizer fixing them) go back to the admin.
                try await store.resubmitOrganizer(uid: uid, details: clean.data)
                user?.organizerReview = OrganizerReview()
            } else {
                try await store.updateUser(uid: uid, fields: ["details": clean.data])
            }
            user?.details = clean
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// A rejected organizer always sends their fixed details again. An approved one goes back to review
    /// when the activity type, the name, the CR or the note changes (not the mobile, area or Instagram).
    private func needsNewReview(old: AccountDetails, new: AccountDetails, review: OrganizerReview) -> Bool {
        switch review.status {
        case .rejected: return true
        case .pending: return false
        case .approved:
            return old.focus != new.focus || old.name != new.name || old.registration != new.registration || old.bio != new.bio
        }
    }

    // MARK: Profile photo (F7, Sprint 4)

    /// Uploads the photo to Cloudinary and saves its address on the profile. Returns false if it failed.
    func updatePhoto(_ jpeg: Data) async -> Bool {
        guard let uid = user?.id else { return false }
        errorMessage = nil
        do {
            let url = try await CloudinaryService.upload(imageData: jpeg, folder: "diratna/profiles")
            try await store.updateUser(uid: uid, fields: ["photoURL": url])
            user?.photoURL = url
            return true
        } catch {
            errorMessage = Self.photoProblem(error)
            return false
        }
    }

    /// Removes the profile photo, so the initials show again.
    func removePhoto() async -> Bool {
        guard let uid = user?.id else { return false }
        errorMessage = nil
        do {
            try await store.clearUserFields(uid: uid, ["photoURL"])
            user?.photoURL = nil
            return true
        } catch {
            errorMessage = Self.photoProblem(error)
            return false
        }
    }

    /// F6: a clear message for a photo that couldn't be uploaded, saved or removed (never a raw system error).
    private static func photoProblem(_ error: Error) -> String {
        if (error as NSError).domain == NSURLErrorDomain {
            return L.t("تعذّر الاتصال. تحقّق من الإنترنت ثم حاول مرة أخرى.",
                       "Couldn't connect. Check your internet and try again.")
        }
        if FirestoreService.isPermissionDenied(error) {
            return L.t("رفضت قاعدة البيانات حفظ الصورة. حاول مرة أخرى لاحقاً.",
                       "The database refused to save the photo. Please try again later.")
        }
        if let upload = error as? CloudinaryService.UploadError { return upload.errorDescription ?? "" }
        return L.t("تعذّر حفظ الصورة. حاول مرة أخرى.", "The photo couldn't be saved. Please try again.")
    }

    // MARK: Rewards

    /// How many of this reward are ready to use.
    func owned(_ reward: Reward) -> Int { user?.rewards[reward.id] ?? 0 }

    /// Rewards the user owns that work on this item.
    func usableRewards(for item: Item) -> [Reward] {
        Reward.all.filter { owned($0) > 0 && $0.applies(to: item) }
    }

    /// Swaps points for a reward. Returns false if it failed.
    func redeem(_ reward: Reward) async -> Bool {
        guard let uid = user?.id else { return false }
        guard user?.canAct == true else { errorMessage = Self.restrictedMessage; return false }
        errorMessage = nil
        do {
            try await store.redeem(reward, uid: uid)
            await refreshUser()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: Saved items

    /// Is this item in the user's saved list?
    func isSaved(_ item: Item) -> Bool { user?.saved.contains(item.id) ?? false }

    /// Saves or removes an item. The change is undone if Firestore fails.
    func toggleSaved(_ item: Item) async {
        guard let current = user else { return }
        let nowSaved = !isSaved(item)
        if nowSaved { user?.saved.append(item.id) } else { user?.saved.removeAll { $0 == item.id } }
        do {
            try await store.setSaved(uid: current.id, itemId: item.id, saved: nowSaved)
        } catch {
            user?.saved = current.saved
        }
    }

    // MARK: Bookings

    /// Loads the user's bookings.
    func loadBookings() async {
        guard let uid = user?.id else { return }
        if let loaded = try? await store.fetchBookings(uid: uid) { bookings = loaded }
    }

    /// Bookings whose day has passed. They appear in the hobby log.
    var completedBookings: [Booking] {
        let today = Calendar.current.startOfDay(for: Date())
        return bookings.filter { $0.date < today }
    }

    /// Creates a booking, uses the chosen reward as a discount and earns 50 points.
    func book(_ item: Item, date: Date, time: String, people: Int, payment: String, reward: Reward?,
              spendPoints: Bool = false, parking: Double = 0) async -> Booking? {
        guard let uid = user?.id else { return nil }
        guard user?.canAct == true else { errorMessage = Self.restrictedMessage; return nil }
        errorMessage = nil
        // A reward is either one the user owns, or paid for with points right here.
        // An owned unit is always preferred, so nobody pays points for what they already have.
        let spendPoints = spendPoints && (reward.map { owned($0) == 0 } ?? false)
        if let reward, spendPoints, (user?.points ?? 0) < reward.cost {
            errorMessage = FirestoreService.StoreError.notEnoughPoints.errorDescription
            return nil
        }
        let subtotal = item.price * Double(people)
        let discount = reward?.discount(on: subtotal) ?? 0
        var booking = Booking(id: UUID().uuidString, userId: uid, itemId: item.id, itemTitle: item.title,
                              date: date, time: time, people: people, total: subtotal - discount + parking)
        booking.discount = discount
        booking.parking = parking
        booking.payment = payment
        booking.rewardId = reward?.id
        booking.pointsSpent = spendPoints ? (reward?.cost ?? 0) : 0
        booking.referenceCode = Booking.makeReference(id: booking.id)
        booking.userName = "\(user?.firstName ?? "") \(user?.lastName ?? "")".trimmingCharacters(in: .whitespaces)
        do {
            try await store.book(booking)
            bookings.insert(booking, at: 0)
            await refreshUser()
            return booking
        } catch {
            errorMessage = FirestoreService.isUnavailable(error)
                ? L.t("لا يوجد اتصال بالإنترنت. تحقّق من الاتصال ثم حاول مرة أخرى.",
                      "No internet connection. Check it and try again.")
                : error.localizedDescription
            return nil
        }
    }
}

/// Problems that can only happen when a profile is created from Apple or Google.
enum SocialSignInError: LocalizedError {
    /// The provider did not share an email, which the Firestore rules require.
    case noEmail(String)

    var errorDescription: String? {
        switch self {
        case .noEmail(let provider):
            L.t("لم يشارك \(provider) بريدك الإلكتروني، يُرجى إنشاء حساب بالبريد الإلكتروني بدلاً من ذلك",
                "\(provider) did not share an email, please sign up with email instead")
        }
    }
}
