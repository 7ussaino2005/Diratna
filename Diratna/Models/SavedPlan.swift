// Diratna – Final polish · An outing plan the person saved from "Plan your outing"

import Foundation

/// A plan as it was shown when it was saved: the day, the stops with their times, and the total.
/// Each stop keeps its own names and price, so the plan still reads well if a place later leaves the app.
nonisolated struct SavedPlan: Codable, Identifiable, Hashable, Sendable {
    nonisolated struct Stop: Codable, Hashable, Sendable, Identifiable {
        var id: Int { hour }   // one stop per hour, so the hour names it
        let hour: Int
        let itemId: String
        let titleAR: String
        let titleEN: String
        let areaAR: String
        let areaEN: String
        /// The price for the whole group, or nil when it is not fixed ("Ticketed", "$$").
        let cost: Double?
        let priceNoteAR: String?
        let priceNoteEN: String?
    }

    let id: String
    let savedAt: Date
    /// The day of the outing.
    let day: Date
    /// `PlannerViewModel.When`: morning, afternoon or evening.
    let partOfDay: Int
    /// `PlannerViewModel.Mood` values: one style, or two or three for a mix.
    let styles: [Int]
    let groupSize: Int
    let stops: [Stop]
    let total: Double
    let hasUnknownPrices: Bool
}

// MARK: - Shown on Profile

@MainActor
extension SavedPlan {
    private var styleNames: String {
        styles.compactMap(PlannerViewModel.Mood.init(rawValue:)).map(\.title).joined(separator: " + ")
    }

    /// "Heritage outing" or "Heritage + Fun outing".
    var title: String { L.t("نزهة \(styleNames)", "\(styleNames) outing") }

    /// "Evening"
    var partTitle: String { PlannerViewModel.When(rawValue: partOfDay)?.title ?? "" }

    /// "Thursday 31 December · Evening"
    var whenText: String { L.line(Fmt.fullDay(day), partTitle) }

    /// "3 stops · 4 people"
    var groupText: String {
        L.t("المحطات: \(stops.count) · الأشخاص: \(groupSize)",
            "\(L.plural(stops.count, "stop", "stops")) · \(L.plural(groupSize, "person", "people"))")
    }

    /// The total, with "+ tickets" when some prices are not fixed.
    var totalText: String {
        hasUnknownPrices ? L.t("\(Fmt.price(total)) + تذاكر", "\(Fmt.price(total)) + tickets") : Fmt.price(total)
    }

    /// The plan as a short message: the day, one line per stop, then the total.
    var shareText: String {
        let heading = L.t("خطتنا يوم \(Fmt.fullDay(day)) من ديرتنا:", "Our plan for \(Fmt.fullDay(day)), from Diratna:")
        let lines = stops.map { "• \(Fmt.hour($0.hour)): \($0.title) (\($0.area))" }
        let total = L.t("المجموع لـ \(groupSize): \(totalText)", "Total for \(groupSize): \(totalText)")
        return ([heading] + lines + [total]).joined(separator: "\n")
    }
}

@MainActor
extension SavedPlan.Stop {
    var title: String { L.t(titleAR, titleEN) }
    var area: String { L.t(areaAR, areaEN) }

    /// The group's price as it was saved, or the place's own note when the price is not fixed.
    var priceText: String {
        if let cost { return Fmt.price(cost) }
        return priceNoteAR.map { L.t($0, priceNoteEN ?? $0) } ?? L.t("السعر متغير", "Price varies")
    }
}

@MainActor
extension SavedPlan {
    /// Final polish: the same plan with the stop at `hour` swapped for `item`, priced for this
    /// group, and the total worked out again.
    func swapping(stopAt hour: Int, with item: Item) -> SavedPlan {
        let newStops = stops.map { stop -> Stop in
            guard stop.hour == hour else { return stop }
            return Stop(hour: stop.hour, itemId: item.id,
                        titleAR: item.titleAR, titleEN: item.titleEN,
                        areaAR: item.areaAR, areaEN: item.areaEN,
                        cost: item.priceNote == nil ? item.price * Double(groupSize) : nil,
                        priceNoteAR: item.priceNoteAR, priceNoteEN: item.priceNoteEN)
        }
        return SavedPlan(id: id, savedAt: savedAt, day: day, partOfDay: partOfDay, styles: styles,
                         groupSize: groupSize, stops: newStops,
                         total: newStops.compactMap(\.cost).reduce(0, +),
                         hasUnknownPrices: newStops.contains { $0.cost == nil })
    }
}
