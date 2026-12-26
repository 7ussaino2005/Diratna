// Diratna – F4 · AI suggestions & smart planner view model (Sprint 4)

import Foundation
import Observation

/// Coordinates ranked AI suggestions, area-aware outing plans, single-stop swapping and saved plans.
@MainActor
@Observable
final class AISuggestionsViewModel {
    var preferences = OutingPreferences()
    private(set) var suggestions: [AISuggestion] = []
    private(set) var plan: [PlannedStop] = []
    private(set) var isTomorrow = false
    private(set) var hasPlanned = false
    private(set) var notice: String?

    let savedStore = SavedOutingPlanStore()

    var totalCost: Double {
        plan.reduce(0) { $0 + $1.item.price * Double(preferences.groupSize) }
    }

    var totalDistanceKm: Double {
        plan.compactMap(\.distanceFromPreviousKm).reduce(0, +)
    }

    var hasUnknownPrices: Bool {
        plan.contains { $0.item.priceNote != nil }
    }

    var shareText: String {
        AISuggestionEngine.shareText(
            stops: plan,
            groupSize: preferences.groupSize,
            total: totalCost,
            isTomorrow: isTomorrow
        )
    }

    /// Recomputes ranked AI suggestions for the current preferences.
    func refreshSuggestions(in items: [Item]) {
        suggestions = AISuggestionEngine.topSuggestions(from: items, preferences: preferences, limit: 5)
    }

    /// Generates an area-aware outing plan matching preferences, hours and budget.
    func generatePlan(in items: [Item], now: Date = Date()) {
        let built = AISuggestionEngine.buildPlan(from: items, preferences: preferences, now: now)
        plan = built.stops
        isTomorrow = built.isTomorrow
        hasPlanned = true
        notice = nil
    }

    /// Replaces one stop in the current plan with the next best nearby alternative.
    func swapStop(at index: Int, in items: [Item]) {
        guard let updated = AISuggestionEngine.swapStop(
            at: index,
            in: plan,
            items: items,
            preferences: preferences,
            isTomorrow: isTomorrow
        ) else {
            notice = L.t("ما لقينا بديل ثاني يناسب الميزانية والوقت", "No other stop fits this time and budget")
            return
        }
        plan = updated
        notice = L.t("تم تبديل المحطة ببديل قريب مناسب", "Swapped for another nearby match")
    }

    /// Uses Apple Foundation Models when available to polish the top suggestion explanation.
    func polishTopSuggestion() async {
        guard let top = suggestions.first else { return }
        let polished = await AISummaryService.explainPick(itemTitle: top.item.title, facts: top.reason)
        if let index = suggestions.firstIndex(where: { $0.id == top.id }) {
            suggestions[index].reason = polished
        }
    }

    /// Saves the current generated plan locally in `UserDefaults`.
    func saveCurrentPlan() {
        guard !plan.isEmpty else { return }
        let entry = SavedOutingPlan(
            id: UUID().uuidString,
            createdAt: Date(),
            moodTitle: preferences.mood.title,
            groupSize: preferences.groupSize,
            estimatedTotal: totalCost,
            stops: plan.map {
                SavedOutingPlan.StopEntry(hour: $0.hour, itemID: $0.item.id, title: $0.item.title)
            }
        )
        savedStore.save(entry)
        notice = L.t("تم حفظ الخطة في جهازك", "Plan saved on this device")
    }

    func resetPlan() {
        plan = []
        hasPlanned = false
        notice = nil
    }
}
