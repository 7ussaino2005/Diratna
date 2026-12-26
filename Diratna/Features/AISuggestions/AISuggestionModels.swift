// Diratna – F4 · AI suggestion scoring, proximity routing & saved plans (Sprint 4)

import Foundation
import Observation

/// User preferences driving both ranked AI suggestions and the smart outing planner.
struct OutingPreferences: Equatable {
    var who: PlannerViewModel.Who = .family
    var when: PlannerViewModel.When = .evening
    var mood: PlannerViewModel.Mood = .heritage
    var budget: PlannerViewModel.Budget = .any
    var people: Int = 4
    /// Optional preferred starting area (`Area.id`, Arabic name).
    var preferredAreaID: String? = nil
    var womenOnly: Bool = false
    var seniorFriendly: Bool = false

    /// Effective number of people for cost and capacity calculations.
    var groupSize: Int { who == .alone ? 1 : people }

    /// Preferred area object if one is selected.
    var preferredArea: Area? {
        preferredAreaID.flatMap { Area.find($0) }
    }
}

/// One AI-ranked recommendation with its match percentage and bilingual explanation.
struct AISuggestion: Identifiable, Hashable {
    let item: Item
    let score: Double
    let matchPercent: Int
    var reason: String
    let distanceKm: Double?

    var id: String { item.id }
}

/// One stop inside a generated smart outing plan, including distance from the previous stop.
struct PlannedStop: Identifiable, Hashable {
    let hour: Int
    let item: Item
    let distanceFromPreviousKm: Double?

    var id: String { "\(hour)-\(item.id)" }
}

/// Lightweight persisted outing plan saved in `UserDefaults`.
struct SavedOutingPlan: Codable, Identifiable, Equatable {
    struct StopEntry: Codable, Equatable {
        let hour: Int
        let itemID: String
        let title: String
    }

    let id: String
    let createdAt: Date
    let moodTitle: String
    let groupSize: Int
    let estimatedTotal: Double
    let stops: [StopEntry]
}

/// Geographic helpers for keeping multi-stop outings close together in Bahrain.
enum OutingRouteHelper {
    private static let earthRadiusKm = 6371.0

    /// Straight-line Haversine distance in kilometres between two coordinates.
    static func distanceKm(lat1: Double, lon1: Double, lat2: Double, lon2: Double) -> Double {
        let dLat = (lat2 - lat1) * .pi / 180
        let dLon = (lon2 - lon1) * .pi / 180
        let a = sin(dLat / 2) * sin(dLat / 2)
            + cos(lat1 * .pi / 180) * cos(lat2 * .pi / 180)
            * sin(dLon / 2) * sin(dLon / 2)
        let c = 2 * atan2(sqrt(a), sqrt(1 - a))
        return earthRadiusKm * c
    }

    /// Distance in km between two items.
    static func distanceKm(from first: Item, to second: Item) -> Double {
        distanceKm(lat1: first.latitude, lon1: first.longitude, lat2: second.latitude, lon2: second.longitude)
    }

    /// Distance in km from an area centre to an item.
    static func distanceKm(from area: Area, to item: Item) -> Double {
        distanceKm(lat1: area.latitude, lon1: area.longitude, lat2: item.latitude, lon2: item.longitude)
    }

    /// Rough driving time estimate in minutes (minimum 5 minutes).
    static func estimatedMinutes(distanceKm: Double) -> Int {
        max(5, Int((distanceKm * 2.2).rounded()))
    }

    /// Short bilingual distance label, e.g. "3.2 km · ~7 min".
    static func label(distanceKm: Double) -> String {
        let kmText = String(format: "%.1f", distanceKm)
        let mins = estimatedMinutes(distanceKm: distanceKm)
        return L.t("\(kmText) كم · ~\(mins) د", "\(kmText) km · ~\(mins) min")
    }
}

/// Pure ranking, explanation, planning and stop-swapping logic for F4 (Sprint 4).
enum AISuggestionEngine {

    /// Ranks the top matching suggestions for the given preferences and day.
    static func topSuggestions(
        from items: [Item],
        preferences: OutingPreferences,
        on day: Date = Date(),
        limit: Int = 5
    ) -> [AISuggestion] {
        let pool = items.filter { eligible($0, preferences: preferences, on: day) }
        guard !pool.isEmpty else { return [] }

        let ranked = pool.map { item -> (item: Item, score: Double, dist: Double?) in
            let dist = preferences.preferredArea.map { OutingRouteHelper.distanceKm(from: $0, to: item) }
            let score = scoreItem(item, preferences: preferences, distanceKm: dist)
            return (item: item, score: score, dist: dist)
        }
        .sorted {
            if $0.score != $1.score { return $0.score > $1.score }
            return $0.item.rating > $1.item.rating
        }

        let bestScore = max(ranked.first?.score ?? 1, 1)

        return ranked.prefix(limit).map { entry in
            let ratio = max(0.55, min(0.99, entry.score / bestScore))
            let percent = Int((ratio * 100).rounded())
            let reason = buildReason(for: entry.item, preferences: preferences, distanceKm: entry.dist)
            return AISuggestion(
                item: entry.item,
                score: entry.score,
                matchPercent: percent,
                reason: reason,
                distanceKm: entry.dist
            )
        }
    }

    /// Generates an area-aware multi-stop outing plan respecting group size, opening hours and budget.
    static func buildPlan(
        from items: [Item],
        preferences: OutingPreferences,
        now: Date = Date()
    ) -> (stops: [PlannedStop], isTomorrow: Bool) {
        let calendar = Calendar.current
        let currentHour = calendar.component(.hour, from: now)
        let hoursLeft = preferences.when.hours.filter { $0 > currentHour }
        let isTomorrow = hoursLeft.isEmpty
        let day = isTomorrow ? (calendar.date(byAdding: .day, value: 1, to: now) ?? now) : now
        let targetHours = isTomorrow ? preferences.when.hours : hoursLeft

        let pool = items.filter { eligible($0, preferences: preferences, on: day) }
        guard !pool.isEmpty else { return ([], isTomorrow) }

        var stops: [PlannedStop] = []
        var spent = 0.0

        for hour in targetHours {
            let previous = stops.last?.item
            let candidates = pool.filter { item in
                !stops.contains { $0.item.id == item.id } &&
                item.isOpen(at: hour) &&
                fitsBudget(item, spent: spent, preferences: preferences)
            }

            let chosen = candidates.max { lhs, rhs in
                let leftScore = stopScore(lhs, preferences: preferences, previous: previous)
                let rightScore = stopScore(rhs, preferences: preferences, previous: previous)
                return leftScore < rightScore
            }

            if let chosen {
                let dist = previous.map { OutingRouteHelper.distanceKm(from: $0, to: chosen) }
                stops.append(PlannedStop(hour: hour, item: chosen, distanceFromPreviousKm: dist))
                spent += chosen.price * Double(preferences.groupSize)
            }
        }

        return (stops, isTomorrow)
    }

    /// Replaces one stop in an existing plan with the best unused alternative that still fits time and budget.
    static func swapStop(
        at index: Int,
        in currentStops: [PlannedStop],
        items: [Item],
        preferences: OutingPreferences,
        isTomorrow: Bool,
        now: Date = Date()
    ) -> [PlannedStop]? {
        guard currentStops.indices.contains(index) else { return nil }
        let target = currentStops[index]
        let day = isTomorrow ? (Calendar.current.date(byAdding: .day, value: 1, to: now) ?? now) : now
        let usedIDs = Set(currentStops.map { $0.item.id })
        let spentWithoutTarget = currentStops.enumerated()
            .filter { $0.offset != index }
            .reduce(0.0) { $0 + $1.element.item.price * Double(preferences.groupSize) }

        let previousItem = index > 0 ? currentStops[index - 1].item : nil

        let replacement = items
            .filter { item in
                !usedIDs.contains(item.id) &&
                eligible(item, preferences: preferences, on: day) &&
                item.isOpen(at: target.hour) &&
                fitsBudget(item, spent: spentWithoutTarget, preferences: preferences)
            }
            .max {
                stopScore($0, preferences: preferences, previous: previousItem) <
                stopScore($1, preferences: preferences, previous: previousItem)
            }

        guard let replacement else { return nil }

        var updated = currentStops
        updated[index] = PlannedStop(
            hour: target.hour,
            item: replacement,
            distanceFromPreviousKm: previousItem.map { OutingRouteHelper.distanceKm(from: $0, to: replacement) }
        )

        // Recalculate distance for the stop after the swapped one.
        if index + 1 < updated.count {
            let next = updated[index + 1]
            updated[index + 1] = PlannedStop(
                hour: next.hour,
                item: next.item,
                distanceFromPreviousKm: OutingRouteHelper.distanceKm(from: replacement, to: next.item)
            )
        }

        return updated
    }

    /// Concise bilingual facts string suitable for `AISummaryService.explainPick(itemTitle:facts:)`.
    static func buildReason(for item: Item, preferences: OutingPreferences, distanceKm: Double?) -> String {
        var parts: [String] = []
        if matchesMood(item, mood: preferences.mood) {
            parts.append(L.t("يناسب مود \(preferences.mood.title)", "Matches your \(preferences.mood.title.lowercased()) mood"))
        }
        if item.rating > 0 {
            parts.append(L.t("تقييمه \(String(format: "%.1f", item.rating))", "Rated \(String(format: "%.1f", item.rating))"))
        }
        if item.price == 0 && item.priceNoteAR == nil {
            parts.append(L.t("مجاني", "Free entry"))
        } else if item.price > 0 && item.price <= 5 {
            parts.append(L.t("سعره مناسب", "Budget friendly"))
        }
        if let distanceKm {
            parts.append(OutingRouteHelper.label(distanceKm: distanceKm))
        }
        if item.hasSeatLimit && item.seatsLeft <= 5 {
            parts.append(L.t("باقي \(item.seatsLeft) مقاعد فقط", "Only \(item.seatsLeft) seats left"))
        }
        if parts.isEmpty {
            parts.append(L.t("خيار مميز في \(item.area)", "Great option in \(item.area)"))
        }
        return parts.joined(separator: " · ")
    }

    /// Builds a clean bilingual itinerary text for sharing via `ShareLink`.
    static func shareText(stops: [PlannedStop], groupSize: Int, total: Double, isTomorrow: Bool) -> String {
        let dayText = isTomorrow ? L.t("باجر", "Tomorrow") : L.t("اليوم", "Today")
        var lines = [L.t("خطتي من ديرتنا (\(dayText) · \(groupSize) أشخاص):", "My Diratna outing plan (\(dayText) · \(groupSize) people):")]
        for stop in stops {
            let price = stop.item.priceNote ?? Fmt.price(stop.item.price * Double(groupSize))
            lines.append("• \(Fmt.hour(stop.hour)) – \(stop.item.title) (\(stop.item.area)) [\(price)]")
        }
        lines.append(L.t("المجموع التقديري: \(Fmt.price(total))", "Estimated total: \(Fmt.price(total))"))
        return lines.joined(separator: "\n")
    }

    // MARK: Private helpers

    private static func eligible(_ item: Item, preferences: OutingPreferences, on day: Date) -> Bool {
        if item.hasEnded || !item.isAvailable(on: day) { return false }
        if item.hasSeatLimit && item.seatsLeft < preferences.groupSize { return false }
        if preferences.womenOnly && !item.isForWomen { return false }
        if preferences.seniorFriendly && !item.isForSeniors { return false }
        switch preferences.who {
        case .kids: if item.audience == .adults { return false }
        case .alone, .friends: if item.audience == .kids { return false }
        case .family: break
        }
        return true
    }

    private static func fitsBudget(_ item: Item, spent: Double, preferences: OutingPreferences) -> Bool {
        if preferences.budget == .free && item.priceNote != nil { return false }
        let itemTotal = item.price * Double(preferences.groupSize)
        return preferences.budget.limit.map { spent + itemTotal <= $0 } ?? true
    }

    private static func matchesMood(_ item: Item, mood: PlannerViewModel.Mood) -> Bool {
        switch mood {
        case .fun: item.category == .events || (item.category == .activities && item.subType != "heritage")
        case .heritage: item.subType == "heritage" || item.category == .events
        case .learn: item.category == .courses
        case .food: item.category == .openings || item.subType == "cooking"
        }
    }

    private static func scoreItem(_ item: Item, preferences: OutingPreferences, distanceKm: Double?) -> Double {
        var score = 0.0
        if matchesMood(item, mood: preferences.mood) { score += 18 }
        if preferences.mood == .heritage && item.subType == "heritage" { score += 8 }
        score += item.rating * 3.0
        score += min(Double(item.reviewCount) * 0.4, 5.0)
        if item.price == 0 && item.priceNoteAR == nil { score += 4.0 }
        if let limit = preferences.budget.limit {
            let groupCost = item.price * Double(preferences.groupSize)
            if groupCost <= limit { score += 4.0 }
        }
        if let distanceKm {
            score += max(0, 10.0 - distanceKm * 0.8)
        }
        return score
    }

    private static func stopScore(_ item: Item, preferences: OutingPreferences, previous: Item?) -> Double {
        let referenceDistance: Double? = {
            if let previous { return OutingRouteHelper.distanceKm(from: previous, to: item) }
            return preferences.preferredArea.map { OutingRouteHelper.distanceKm(from: $0, to: item) }
        }()
        return scoreItem(item, preferences: preferences, distanceKm: referenceDistance)
    }
}

/// Persists favorite generated outing plans locally in `UserDefaults`.
@MainActor
@Observable
final class SavedOutingPlanStore {
    private let key = "diratna.f4.savedPlans"
    private let limit = 10
    private(set) var plans: [SavedOutingPlan] = []

    init() {
        load()
    }

    func save(_ plan: SavedOutingPlan) {
        plans.insert(plan, at: 0)
        if plans.count > limit {
            plans = Array(plans.prefix(limit))
        }
        persist()
    }

    func delete(id: String) {
        plans.removeAll { $0.id == id }
        persist()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let decoded = try? JSONDecoder().decode([SavedOutingPlan].self, from: data) else {
            plans = []
            return
        }
        plans = decoded
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(plans) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}
