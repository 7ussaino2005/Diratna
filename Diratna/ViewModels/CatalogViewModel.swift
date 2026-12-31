// Diratna – F2, F3, F4 · Items, filters and picking

import Foundation
import Observation

/// Explore filters chosen by the user.
struct ExploreFilter: Equatable {
    /// Time filter.
    enum When: String, CaseIterable, Identifiable {
        case any, today, tomorrow, weekend
        var id: String { rawValue }
        var title: String {
            switch self {
            case .any: L.t("أي وقت", "Any time")
            case .today: L.t("اليوم", "Today")
            case .tomorrow: L.t("غداً", "Tomorrow")
            case .weekend: L.t("نهاية الأسبوع", "Weekend")
            }
        }
    }
    /// Price filter.
    enum Price: String, CaseIterable, Identifiable {
        case any, free, under5, mid, over15
        var id: String { rawValue }
        var title: String {
            switch self {
            case .any: L.t("أي سعر", "Any price")
            case .free: L.t("مجاني", "Free")
            case .under5: L.t("أقل من 5 د.ب", "Under BD 5")
            case .mid: L.t("من 5 إلى 15 د.ب", "BD 5 – 15")
            case .over15: L.t("أكثر من 15 د.ب", "Over BD 15")
            }
        }
    }
    /// Sort order.
    enum Sort: String, CaseIterable, Identifiable {
        case standard, rating, priceLow, priceHigh, newest
        var id: String { rawValue }
        var title: String {
            switch self {
            case .standard: L.t("الترتيب الافتراضي", "Default")
            case .rating: L.t("الأعلى تقييماً", "Highest rated")
            case .priceLow: L.t("السعر: من الأقل", "Price: low to high")
            case .priceHigh: L.t("السعر: من الأعلى", "Price: high to low")
            case .newest: L.t("الأحدث", "Newest")
            }
        }
    }

    var query = ""
    var audience: Audience = .all
    var subType: String? = nil
    var group: String? = nil
    var when: When = .any
    var price: Price = .any
    var sort: Sort = .standard

    /// Number of active filters (shown as a badge on the filter button).
    var activeCount: Int {
        [audience != .all, subType != nil, group != nil, when != .any, price != .any].filter { $0 }.count
    }
}

/// Loads all items from Firestore and provides filtering, sorting and the "Pick for me" logic.
@MainActor
@Observable
final class CatalogViewModel {
    var items: [Item] = [] {
        didSet { searchTexts.removeAll() } // new or edited listings: their search text is made again
    }
    /// Each item's text in the form search compares, made once per item and kept, so typing stays
    /// smooth: a screen reads its results several times per redraw.
    @ObservationIgnored private var searchTexts: [String: String] = [:]
    var isLoading = false
    var errorMessage: String?
    /// Sprint 4: when the items were last loaded. Listings are renewed as they load, so a new day needs a new load.
    private(set) var loadedAt: Date?
    var loadedBeforeToday: Bool { loadedAt.map { !Calendar.current.isDateInToday($0) } ?? false }

    private let store = FirestoreService.shared

    /// Loads every item from Firestore.
    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            // Paid ads disappear after their last day.
            items = try await store.fetchItems().filter { $0.adPlacement == nil || !$0.hasEnded }
            errorMessage = nil
            loadedAt = Date()
        } catch {
            errorMessage = Self.loadProblem(error)
        }
    }

    /// F2: what went wrong while loading, in the app's language (never a raw system error).
    private static func loadProblem(_ error: Error) -> String {
        if FirestoreService.isUnavailable(error) {
            return L.t("لا يوجد اتصال بالإنترنت. تحقّق من الاتصال ثم حاول مرة أخرى.",
                       "No internet connection. Check your connection and try again.")
        }
        if FirestoreService.isPermissionDenied(error) {
            return L.t("لا يمكن لحسابك فتح الأنشطة الآن. تواصل مع دعم ديرتنا.",
                       "Your account can't open the activities right now. Contact Diratna support.")
        }
        return L.t("حدث خطأ أثناء تحميل الأنشطة. حاول مرة أخرى.", "Something went wrong while loading the activities. Please try again.")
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

    /// Finds one item by its id.
    func item(id: String) -> Item? { items.first { $0.id == id } }

    /// F9: one listing as it is saved, hidden ones included (those are left out of `items`).
    /// Nil when it is gone or can't be read.
    func savedItem(id: String) async -> Item? {
        try? await store.fetchItem(id: id)
    }

    /// Sprint 4: how many seats the admin's button adds to each full meetup.
    /// The Arabic texts use «مقاعد», the word for 3 to 10 seats.
    static let extraSeats = 10

    /// Sprint 4: meetups with no seats left.
    var fullMeetupsCount: Int { items.filter { $0.category == .gatherings && $0.isFull }.count }

    /// Sprint 4 (demo, admins): gives every full meetup `extraSeats` free seats, then reloads.
    /// Returns how many meetups got seats, or nil when it failed (the reason is in `errorMessage`).
    func addSeatsToFullMeetups() async -> Int? {
        isLoading = true
        defer { isLoading = false }
        do {
            let count = try await store.addSeatsToFullMeetups(extra: Self.extraSeats)
            await load()
            return count
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
    }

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

    // MARK: Filtering

    /// The item's titles, area and place in the form search compares (see `SmartSuggestions.normalize`).
    private func searchText(for item: Item) -> String {
        if let made = searchTexts[item.id] { return made }
        let made = SmartSuggestions.normalize([item.titleAR, item.titleEN, item.areaAR, item.areaEN,
                                               item.placeAR, item.placeEN].joined(separator: " "))
        searchTexts[item.id] = made
        return made
    }

    /// Applies the search text, the filters and the sort order.
    func filtered(category: ItemCategory?, filter: ExploreFilter) -> [Item] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let days: [Date] = {
            switch filter.when {
            case .any: return []
            case .today: return [today]
            case .tomorrow: return [cal.date(byAdding: .day, value: 1, to: today) ?? today]
            case .weekend:
                // Bahrain weekend: Friday (6) and Saturday (7). Resolved as one pair, so a
                // Saturday never mixes today with the Friday of NEXT weekend.
                if cal.component(.weekday, from: today) == 7 { return [today] }
                let friday = cal.nextDate(after: today.addingTimeInterval(-1),
                                          matching: DateComponents(weekday: 6),
                                          matchingPolicy: .nextTime) ?? today
                return [friday, cal.date(byAdding: .day, value: 1, to: friday) ?? friday]
            }
        }()

        // F3: each word typed must appear somewhere, in any order («كاياك المحرق»), and Arabic spelling
        // forms match each other (ة/ه، ى/ي، أ/إ/آ/ا), with or without «ال».
        let words = SmartSuggestions.normalize(filter.query)
            .split(separator: " ")
            .map { SmartSuggestions.stripArticle(String($0)) }

        var result = items.filter { item in
            if let category, item.category != category { return false }
            if filter.audience != .all, item.audience != filter.audience, item.audience != .all { return false }
            if let sub = filter.subType, item.subType != sub { return false }
            if let group = filter.group, item.groupAR != group { return false }
            if !days.isEmpty, !days.contains(where: { item.isAvailable(on: $0) }) { return false }
            switch filter.price {
            case .any: break
            case .free: if item.price != 0 || item.priceNoteAR != nil { return false }
            case .under5: if !(item.price > 0 && item.price < 5) { return false }
            case .mid: if !(item.price >= 5 && item.price <= 15) { return false }
            case .over15: if item.price <= 15 { return false }
            }
            if !words.isEmpty {
                let haystack = searchText(for: item)
                if !words.allSatisfy({ haystack.contains($0) }) { return false }
            }
            return true
        }

        switch filter.sort {
        case .standard:
            // Paid ads placed in the category come first.
            result = result.filter { $0.adPlacement == "category" } + result.filter { $0.adPlacement != "category" }
        case .rating: result.sort { $0.rating > $1.rating }
        case .priceLow: result.sort { $0.price < $1.price }
        case .priceHigh: result.sort { $0.price > $1.price }
        case .newest: result.sort { $0.createdAt > $1.createdAt }
        }
        return result
    }

    // MARK: Pick for me (smart pick / luck)

    /// Items the user can go to on a given day.
    func available(on date: Date, category: ItemCategory?) -> [Item] {
        items.filter { ($0.category == category || category == nil) && $0.isAvailable(on: date) && !$0.hasEnded }
    }

    /// Random pick weighted by rating, so better places come up more often.
    func pick(on date: Date, category: ItemCategory?, excluding: Set<String>) -> Item? {
        var pool = available(on: date, category: category)
        pool.removeAll { excluding.contains($0.id) } // Sprint 4: never a place that was already picked
        guard !pool.isEmpty else { return nil }
        let weights = pool.map { 1 + ($0.rating > 0 ? $0.rating : 3) }
        var roll = Double.random(in: 0..<weights.reduce(0, +))
        for (index, weight) in weights.enumerated() {
            roll -= weight
            if roll <= 0 { return pool[index] }
        }
        return pool.last
    }

    /// Short explanation shown under the picked item.
    func reason(for item: Item, on date: Date) -> String {
        var parts = [L.t("اخترت لك \(item.title) ليوم \(Fmt.weekdayShort(date))!", "I picked \(item.title) for \(Fmt.weekdayShort(date))!")]
        if item.rating > 0 {
            parts.append(L.t("تقييمه \(String(format: "%.1f", item.rating)) من 5.", "It's rated \(String(format: "%.1f", item.rating)) out of 5."))
        } else {
            parts.append(L.t("إنه جديد، كن أول من يجرّبه.", "It's new, be the first to try it."))
        }
        if item.price == 0 && item.priceNoteAR == nil { parts.append(L.t("كما أنه مجاني.", "And it's free.")) }
        else if item.price > 0 && item.price <= 3 { parts.append(L.t("وسعره رمزي.", "And it's cheap.")) }
        parts.append(L.t("الوقت: \(item.time)", "Time: \(item.time)"))
        return parts.joined(separator: " ")
    }
}
