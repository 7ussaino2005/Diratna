// Diratna – F3 · Smart search criteria, scoring and recent history (Sprint 4)

import Foundation
import Observation

/// Minimum star rating filter.
enum RatingThreshold: Int, CaseIterable, Identifiable {
    case any = 0
    case threeHalf = 35
    case four = 40
    case fourHalf = 45

    var id: Int { rawValue }

    /// Numeric star value, or nil when all ratings are allowed.
    var minimum: Double? {
        switch self {
        case .any: nil
        case .threeHalf: 3.5
        case .four: 4.0
        case .fourHalf: 4.5
        }
    }

    var title: String {
        switch self {
        case .any: L.t("أي تقييم", "Any rating")
        case .threeHalf: L.t("3.5+", "3.5+")
        case .four: L.t("4.0+", "4.0+")
        case .fourHalf: L.t("4.5+", "4.5+")
        }
    }
}

/// Quick search keyword shown before the user starts typing.
struct SearchSuggestion: Identifiable, Hashable {
    let id: String
    let ar: String
    let en: String
    let icon: String

    var title: String { L.t(ar, en) }

    static let defaults: [SearchSuggestion] = [
        SearchSuggestion(id: "muharraq", ar: "المحرق", en: "Muharraq", icon: "mappin.and.ellipse"),
        SearchSuggestion(id: "horse", ar: "خيل", en: "Horse", icon: "figure.equestrian.sports"),
        SearchSuggestion(id: "football", ar: "كورة", en: "Football", icon: "soccerball"),
        SearchSuggestion(id: "cake", ar: "كيك", en: "Cake", icon: "birthday.cake"),
        SearchSuggestion(id: "heritage", ar: "تراث", en: "Heritage", icon: "building.columns"),
        SearchSuggestion(id: "cafe", ar: "كافيه", en: "Cafe", icon: "cup.and.saucer")
    ]
}

/// Extended search and filter state for Sprint 4 (F3).
/// Adds area, minimum rating, custom price cap, bookable, open-seats, women-only and senior-friendly filters.
struct SearchFilterCriteria: Equatable {
    var query: String = ""
    var category: ItemCategory? = nil
    /// Matches `Area.id` (the Arabic area name stored in Firestore).
    var areaID: String? = nil
    var audience: Audience = .all
    var when: ExploreFilter.When = .any
    var minRating: RatingThreshold = .any
    /// Maximum price in BD, or nil for no cap. `0` shows free items only.
    var maxPrice: Double? = nil
    var bookableOnly: Bool = false
    var openSeatsOnly: Bool = false
    var womenOnly: Bool = false
    var seniorFriendly: Bool = false
    var sort: ExploreFilter.Sort = .standard

    /// Number of active filter rules (excluding the search text and sort order).
    var activeCount: Int {
        [
            category != nil,
            areaID != nil,
            audience != .all,
            when != .any,
            minRating != .any,
            maxPrice != nil,
            bookableOnly,
            openSeatsOnly,
            womenOnly,
            seniorFriendly
        ].filter { $0 }.count
    }

    /// Resets every filter while optionally keeping the typed search text.
    mutating func clearFilters(keepQuery: Bool = true) {
        let currentQuery = query
        self = SearchFilterCriteria()
        if keepQuery { query = currentQuery }
    }
}

/// Pure filtering and relevance-scoring logic so it can be unit-tested without Firestore.
enum SearchScoring {

    /// Relevance score for a query against an item. Returns `0` when there is no match.
    /// Exact title matches rank above place/area matches, which rank above description matches.
    static func relevance(of item: Item, for rawQuery: String) -> Int {
        let q = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return 1 }

        let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]
        var score = 0

        if item.titleAR.compare(q, options: options) == .orderedSame ||
            item.titleEN.compare(q, options: options) == .orderedSame {
            score += 120
        } else if item.titleAR.range(of: q, options: options) != nil ||
                    item.titleEN.range(of: q, options: options) != nil {
            score += 70
        }

        if item.areaAR.range(of: q, options: options) != nil ||
            item.areaEN.range(of: q, options: options) != nil {
            score += 45
        }

        if item.placeAR.range(of: q, options: options) != nil ||
            item.placeEN.range(of: q, options: options) != nil {
            score += 35
        }

        if item.aboutAR.range(of: q, options: options) != nil ||
            item.aboutEN.range(of: q, options: options) != nil {
            score += 20
        }

        if let groupAR = item.groupAR, groupAR.range(of: q, options: options) != nil {
            score += 25
        } else if let groupEN = item.groupEN, groupEN.range(of: q, options: options) != nil {
            score += 25
        }

        if let subType = item.subType, subType.range(of: q, options: options) != nil {
            score += 20
        }

        return score
    }

    /// Filters and sorts `items` using `criteria`.
    static func apply(items: [Item], criteria: SearchFilterCriteria, now: Date = Date()) -> [Item] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        let days: [Date] = {
            switch criteria.when {
            case .any: return []
            case .today: return [today]
            case .tomorrow: return [cal.date(byAdding: .day, value: 1, to: today) ?? today]
            case .weekend:
                // Bahrain weekend: Friday (6) and Saturday (7)
                return [6, 7].compactMap {
                    cal.nextDate(after: today.addingTimeInterval(-1), matching: DateComponents(weekday: $0), matchingPolicy: .nextTime)
                }
            }
        }()

        let hasQuery = !criteria.query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        var scored: [(item: Item, score: Int)] = []
        scored.reserveCapacity(items.count)

        for item in items {
            if let category = criteria.category, item.category != category { continue }
            if let areaID = criteria.areaID, item.areaAR != areaID { continue }
            if criteria.audience != .all, item.audience != criteria.audience, item.audience != .all { continue }
            if !days.isEmpty, !days.contains(where: { item.isAvailable(on: $0) }) { continue }

            if let minRating = criteria.minRating.minimum, item.rating < minRating { continue }

            if let maxPrice = criteria.maxPrice {
                if maxPrice == 0 {
                    if item.price != 0 || item.priceNoteAR != nil { continue }
                } else {
                    if item.price > maxPrice { continue }
                }
            }

            if criteria.bookableOnly && !item.bookable { continue }
            if criteria.openSeatsOnly && item.isFull { continue }
            if criteria.womenOnly && !item.isForWomen { continue }
            if criteria.seniorFriendly && !item.isForSeniors { continue }

            let matchScore = relevance(of: item, for: criteria.query)
            if hasQuery && matchScore == 0 { continue }

            scored.append((item: item, score: matchScore))
        }

        switch criteria.sort {
        case .standard:
            if hasQuery {
                scored.sort {
                    if $0.score != $1.score { return $0.score > $1.score }
                    return $0.item.rating > $1.item.rating
                }
            } else {
                let ads = scored.filter { $0.item.adPlacement == "category" }
                let regular = scored.filter { $0.item.adPlacement != "category" }
                scored = ads + regular
            }
        case .rating:
            scored.sort { $0.item.rating > $1.item.rating }
        case .priceLow:
            scored.sort { $0.item.price < $1.item.price }
        case .priceHigh:
            scored.sort { $0.item.price > $1.item.price }
        case .newest:
            scored.sort { $0.item.createdAt > $1.item.createdAt }
        }

        return scored.map(\.item)
    }
}

/// Persists the user's most recent search queries locally in `UserDefaults`.
@MainActor
@Observable
final class RecentSearchStore {
    private let key = "diratna.f3.recentSearches"
    private let limit = 8
    private(set) var queries: [String] = []

    init() {
        queries = UserDefaults.standard.stringArray(forKey: key) ?? []
    }

    /// Saves a search term at the top of the list, deduplicating case/diacritic matches.
    func save(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 2 else { return }
        queries.removeAll { $0.compare(trimmed, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame }
        queries.insert(trimmed, at: 0)
        if queries.count > limit {
            queries = Array(queries.prefix(limit))
        }
        persist()
    }

    /// Removes one saved search term.
    func remove(_ term: String) {
        queries.removeAll { $0 == term }
        persist()
    }

    /// Clears all saved search terms.
    func clearAll() {
        queries = []
        persist()
    }

    private func persist() {
        UserDefaults.standard.set(queries, forKey: key)
    }
}
