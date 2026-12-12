// Diratna – F6 · Hobby log logic

import Foundation
import Observation

/// The user's hobby log (F6): entries they add, next to their completed bookings.
@MainActor
@Observable
final class HobbyLogViewModel {
    var entries: [HobbyEntry] = []
    var isLoading = false
    var errorMessage: String?

    private let store = FirestoreService.shared

    /// Loads the saved entries.
    func load(uid: String?) async {
        guard let uid else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            entries = try await store.fetchHobbies(uid: uid)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Saves a new entry. Returns false if it failed.
    func add(title: String, category: ItemCategory, date: Date, note: String, uid: String?) async -> Bool {
        guard let uid else { return false }
        let entry = HobbyEntry(id: UUID().uuidString, title: title.trimmingCharacters(in: .whitespaces),
                               category: category, date: date, note: note.trimmingCharacters(in: .whitespacesAndNewlines))
        do {
            try await store.addHobby(entry, uid: uid)
            entries = (entries + [entry]).sorted { $0.date > $1.date }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Deletes an entry from Firestore, then from the list.
    func delete(_ entry: HobbyEntry, uid: String?) async {
        guard let uid else { return }
        do {
            try await store.deleteHobby(id: entry.id, uid: uid)
            entries.removeAll { $0.id == entry.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
