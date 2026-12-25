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
                ? L.t("قاعدة البيانات رفضت الطلب. يمكن قواعدها مو محدّثة للحين.",
                      "The database refused this request. Its rules may not be updated yet.")
                : error.localizedDescription
        }
    }

    /// How many accounts have this status right now.
    func count(_ status: AccountStatus) -> Int { accounts.filter { $0.status == status }.count }

    /// The accounts that match the filter and the search text (name, username or email).
    var shown: [AppUser] {
        var text = search.trimmingCharacters(in: .whitespaces).lowercased()
        if text.hasPrefix("@") { text.removeFirst() } // the rows show "@username", so people type it that way
        return accounts.filter { account in
            if let filter, account.status != filter { return false }
            if text.isEmpty { return true }
            return account.fullName.lowercased().contains(text)
                || account.username.contains(text)
                || account.email.lowercased().contains(text)
        }
    }

    func account(id: String) -> AppUser? { accounts.first { $0.id == id } }

    /// The username of the admin who set a status, for "Set by".
    func username(ofAdmin uid: String?) -> String? { accounts.first { $0.id == uid }?.username }

    /// Admin accounts cannot be restricted, and nobody changes their own access.
    /// Keep equal to `setsAccess()` in firestore.rules.
    func canManage(_ account: AppUser, by admin: AppUser?) -> Bool {
        guard let admin, admin.isAdmin else { return false }
        return account.id != admin.id && !account.isAdmin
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
