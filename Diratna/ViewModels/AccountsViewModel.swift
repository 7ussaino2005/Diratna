// Diratna – F10 · Admin: accounts and access logic

import Foundation
import Observation

/// The admin's list of accounts: search, filter, and restrict / ban / restore (F10).
@MainActor
@Observable
final class AccountsViewModel {
    var accounts: [AppUser] = []
    var isLoading = false
    var errorMessage: String?
    /// Text typed in the search field.
    var search = ""
    /// Show only this status. Nil shows every account.
    var filter: AccountStatus?

    private let store = FirestoreService.shared

    /// Loads every account.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            accounts = try await store.fetchUsers()
            errorMessage = nil
        } catch {
            // The usual reason for a refusal here: the database still has the rules from before F10.
            errorMessage = FirestoreService.isPermissionDenied(error)
                ? L.t("رفضت قاعدة البيانات الطلب. ربما لم تُحدَّث قواعدها بعد.",
                      "The database refused this request. Its rules may not be updated yet.")
                : error.localizedDescription
        }
    }

    /// How many accounts have this status right now.
    func count(_ status: AccountStatus) -> Int { accounts.filter { $0.status == status }.count }

    /// The accounts that match the filter and the search text (name, business or community name, or email).
    var shown: [AppUser] {
        let text = search.trimmingCharacters(in: .whitespaces).lowercased()
        return accounts.filter { account in
            if let filter, account.status != filter { return false }
            if text.isEmpty { return true }
            return account.fullName.lowercased().contains(text)
                || account.details.name.lowercased().contains(text)
                || account.email.lowercased().contains(text)
        }
    }

    func account(id: String) -> AppUser? { accounts.first { $0.id == id } }

    /// The name of the admin who set a status, for "Set by".
    func name(ofAdmin uid: String?) -> String? { accounts.first { $0.id == uid }?.fullName }

    /// Admin accounts cannot be restricted, and nobody changes their own access.
    /// Keep equal to `setsAccess()` in firestore.rules.
    func canManage(_ account: AppUser, by admin: AppUser?) -> Bool {
        guard let admin, admin.isAdmin else { return false }
        return account.id != admin.id && !account.isAdmin
    }

    /// Final polish: gives an account another type, then updates the list. The same people rule
    /// as access changes: only an admin, never themselves, never another admin — and never to admin.
    /// Keep equal to `setsRole()` in firestore.rules. Returns false if it failed.
    func setRole(_ account: AppUser, to role: UserType, by admin: AppUser?) async -> Bool {
        guard let admin, canManage(account, by: admin), role != .admin, role != account.type else { return false }
        errorMessage = nil
        do {
            try await store.setRole(uid: account.id, to: role, adminId: admin.id)
            if let index = accounts.firstIndex(where: { $0.id == account.id }) {
                accounts[index].type = role
                // The same state FirestoreService.setRole wrote: organizers wait for verification.
                accounts[index].organizerReview = OrganizerReview()
            }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Restricts, bans or restores an account, then updates the list. Returns false if it failed.
    func setAccess(_ account: AppUser, to status: AccountStatus, reasons: [AccessReason] = [], note: String = "",
                   until: Date? = nil, by admin: AppUser?) async -> Bool {
        guard let admin, canManage(account, by: admin) else { return false }
        let cleanNote = AccountAccess.clip(note.trimmingCharacters(in: .whitespacesAndNewlines))
        var access = AccountAccess(status: status)
        if status != .active {
            access.reasons = AccessReason.allCases.filter { reasons.contains($0) } // always in the same order
            access.note = cleanNote
        }
        if status == .restricted { access.until = until }
        errorMessage = nil
        do {
            try await store.setAccess(uid: account.id, access, adminId: admin.id)
            access.changedAt = Date()
            access.changedBy = admin.id
            if let index = accounts.firstIndex(where: { $0.id == account.id }) { accounts[index].access = access }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
