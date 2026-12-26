// Diratna – F3 · Smart search view model (Sprint 4)

import Foundation
import Observation

/// Manages the Sprint 4 smart search screen: extended filters, live counts and recent searches.
@MainActor
@Observable
final class SmartSearchViewModel {
    var criteria = SearchFilterCriteria()
    let recentStore = RecentSearchStore()

    /// Common budget caps in Bahraini Dinars.
    let pricePresets: [Double] = [0, 5, 10, 15, 25, 50]

    var trimmedQuery: String {
        criteria.query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var activeFilterCount: Int {
        criteria.activeCount
    }

    var recentQueries: [String] {
        recentStore.queries
    }

    /// Returns items matching the current query, filters and sort order.
    func results(in items: [Item]) -> [Item] {
        SearchScoring.apply(items: items, criteria: criteria)
    }

    /// Preview count for a chip before applying its change.
    func count(in items: [Item], changing update: (inout SearchFilterCriteria) -> Void) -> Int {
        var copy = criteria
        update(&copy)
        return SearchScoring.apply(items: items, criteria: copy).count
    }

    /// Records the current query in recent searches (called when the user submits search or opens a result).
    func commitQuery() {
        recentStore.save(trimmedQuery)
    }

    /// Applies a suggestion or recent query.
    func applyQuery(_ text: String) {
        criteria.query = text
        recentStore.save(text)
    }

    /// Clears all active filters while keeping the typed search text.
    func resetFilters() {
        criteria.clearFilters(keepQuery: true)
    }

    /// Label for a price cap preset.
    func priceLabel(_ value: Double) -> String {
        if value == 0 { return L.t("مجاني", "Free") }
        let whole = value.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", value) : String(format: "%.2f", value)
        return L.t("حتى \(whole) د.ب", "Up to BD \(whole)")
    }
}
