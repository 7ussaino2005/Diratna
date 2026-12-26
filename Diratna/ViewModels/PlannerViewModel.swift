// Diratna – F4 · Outing planner logic

import Foundation
import Observation

/// Builds a short outing plan that fits the group, its budget and the opening hours (F4).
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

    /// The most the whole group wants to spend, in BD.
    enum Budget: Int, CaseIterable, Identifiable {
        case free = 0, ten = 10, twentyFive = 25, fifty = 50, hundred = 100
        case any = -1
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .any: L.t("أي ميزانية", "Any budget")
            case .free: L.t("مجاني بس", "Free only")
            default: L.t("لين \(rawValue) د.ب", "Up to BD \(rawValue)")
            }
        }
        /// The limit in BD, or nil when there is none.
        var limit: Double? { self == .any ? nil : Double(rawValue) }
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
    var people = 4
    var budget: Budget = .any
    var plan: [Stop] = []
    /// True when the chosen part of today is over, so the plan is for tomorrow.
    var isTomorrow = false
    var hasSearched = false

    /// One person when going alone, otherwise the chosen number.
    var groupSize: Int { who == .alone ? 1 : people }
    /// Price of the whole plan for the group.
    var total: Double { plan.reduce(0) { $0 + cost(of: $1.item) } }
    /// Money left from the budget, or nil when there is no limit.
    var left: Double? { budget.limit.map { $0 - total } }
    /// True when a stop has no exact price, such as "Ticketed" or "$$".
    var hasUnknownPrices: Bool { plan.contains { $0.item.priceNote != nil } }

    /// Price of one item for the whole group.
    func cost(of item: Item) -> Double { item.price * Double(groupSize) }

    /// Fills each free hour with the best match that is open and that the budget can pay for.
    func makePlan(catalog: CatalogViewModel, now: Date = Date()) {
        let calendar = Calendar.current
        let hoursLeft = when.hours.filter { $0 > calendar.component(.hour, from: now) }
        isTomorrow = hoursLeft.isEmpty
        let day = isTomorrow ? calendar.date(byAdding: .day, value: 1, to: now) ?? now : now
        let pool = catalog.available(on: day, category: nil)
            .filter { suits($0) && (!$0.hasSeatLimit || $0.seatsLeft >= groupSize) }
            .sorted { score($0) > score($1) }
        var stops: [Stop] = []
        var spent = 0.0
        for hour in isTomorrow ? when.hours : hoursLeft {
            let next = pool.first { item in
                !stops.contains { $0.item.id == item.id } && item.isOpen(at: hour) && canPay(for: item, spent: spent)
            }
            if let next {
                stops.append(Stop(hour: hour, item: next))
                spent += cost(of: next)
            }
        }
        plan = stops
        hasSearched = true
    }

    /// Does the item fit in what is left of the budget?
    private func canPay(for item: Item, spent: Double) -> Bool {
        if budget == .free && item.priceNote != nil { return false } // we can't promise it is free
        return budget.limit.map { spent + cost(of: item) <= $0 } ?? true
    }

    /// Clears the old plan when an answer changes, so the prices always match the answers.
    func reset() {
        plan = []
        hasSearched = false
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
