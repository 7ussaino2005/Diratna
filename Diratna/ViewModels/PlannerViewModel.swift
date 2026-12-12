// Diratna – F4 · Outing planner logic

import Foundation
import Observation

/// Builds a short outing plan for today from three answers (F4).
@MainActor
@Observable
final class PlannerViewModel {
    /// Who is going.
    enum Who: Int, CaseIterable, Identifiable {
        case alone, friends, family, kids
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .alone: L.t("بروحي", "Just me")
            case .friends: L.t("الربع", "Friends")
            case .family: L.t("العائلة", "Family")
            case .kids: L.t("العيال", "Kids")
            }
        }
    }

    /// Part of the day.
    enum When: Int, CaseIterable, Identifiable {
        case morning, afternoon, evening
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .morning: L.t("الصبح", "Morning")
            case .afternoon: L.t("العصر", "Afternoon")
            case .evening: L.t("الليل", "Evening")
            }
        }
        /// Suggested start hours for the three stops.
        var hours: [Int] {
            switch self {
            case .morning: [9, 10, 12]
            case .afternoon: [15, 16, 18]
            case .evening: [18, 20, 22]
            }
        }
    }

    /// What they feel like doing.
    enum Mood: Int, CaseIterable, Identifiable {
        case fun, heritage, learn, food
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .fun: L.t("ترفيه", "Fun")
            case .heritage: L.t("تراث", "Heritage")
            case .learn: L.t("أتعلم شي", "Learn")
            case .food: L.t("أكل", "Food")
            }
        }
    }

    /// One stop in the plan.
    struct Stop: Identifiable {
        let hour: Int
        let item: Item
        var id: String { item.id }
    }

    var who: Who = .family
    var when: When = .evening
    var mood: Mood = .heritage
    var plan: [Stop] = []
    var hasSearched = false

    /// Picks the three best matches that are available today.
    func makePlan(catalog: CatalogViewModel) {
        let pool = catalog.available(on: Date(), category: nil).filter { suits($0) }
        let best = pool.sorted { score($0) > score($1) }.prefix(when.hours.count)
        plan = zip(when.hours, best).map { Stop(hour: $0, item: $1) }
        hasSearched = true
    }

    /// Hides adult items for kids, and kids-only items for people going without children.
    private func suits(_ item: Item) -> Bool {
        switch who {
        case .kids: item.audience != .adults
        case .family: true
        case .alone, .friends: item.audience != .kids
        }
    }

    /// Higher is better: matching the mood matters most, then the rating.
    private func score(_ item: Item) -> Double {
        let matches: Bool = switch mood {
        case .fun: item.category == .events || (item.category == .activities && item.subType != "heritage")
        case .heritage: item.subType == "heritage" || item.category == .events
        case .learn: item.category == .courses
        case .food: item.category == .openings || item.subType == "cooking"
        }
        let exact = mood == .heritage && item.subType == "heritage"
        return (exact ? 20 : matches ? 10 : 0) + item.rating
    }
}
