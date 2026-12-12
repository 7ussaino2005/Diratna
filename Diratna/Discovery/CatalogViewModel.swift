// Diratna – F2 · Loads the items shown on Home and Categories

import Foundation
import Observation

/// Loads all items from Firestore and chooses the featured ones.
@MainActor
@Observable
final class CatalogViewModel {
    var items: [Item] = []
    var isLoading = false
    var errorMessage: String?

    private let store = FirestoreService.shared

    /// Loads every item from Firestore.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            // Paid ads disappear after their last day.
            items = try await store.fetchItems().filter { $0.adPlacement == nil || !$0.hasEnded }
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Items of one category.
    func items(in category: ItemCategory) -> [Item] {
        items.filter { $0.category == category }
    }

    /// Home carousel (F2): paid banners first, then events that are on now, then the best rated.
    var featured: [Item] {
        let today = Date()
        let ads = items.filter { $0.adPlacement == "home" && ($0.start ?? today) <= today }
        let live = items(in: .events).filter { $0.status?.live == true }
        let topRated = items.filter { !$0.hasEnded && $0.rating > 0 }.sorted { $0.rating > $1.rating }
        let picks = ads + live
        return Array((picks.isEmpty ? topRated : picks).prefix(5))
    }

    /// Items the user can go to on a given day. Used by the outing planner (F4).
    func available(on date: Date, category: ItemCategory?) -> [Item] {
        items.filter { ($0.category == category || category == nil) && $0.isAvailable(on: date) && !$0.hasEnded }
    }

    /// Finds one item by its id.
    func item(id: String) -> Item? { items.first { $0.id == id } }

    /// Uploads the demo data (admins only), then reloads.
    func seedDemoData() async {
        isLoading = true
        do {
            try await store.seedDemoData()
            await load()
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
