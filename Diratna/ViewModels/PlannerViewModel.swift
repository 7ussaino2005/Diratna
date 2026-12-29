// Diratna – F4 · Outing planner logic

import Foundation
import Observation

/// Builds a short outing plan that fits the group, its style, its budget and the opening hours (F4).
/// Sprint 4: six outing styles, a reason for every stop, and "Make it again" always gives a plan that was not shown before.
@MainActor
@Observable
final class PlannerViewModel {
    /// Who is going.
    enum Who: Int, CaseIterable, Identifiable {
        case alone, friends, family, kids
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .alone: L.t("بمفردي", "Just me")
            case .friends: L.t("الأصدقاء", "Friends")
            case .family: L.t("العائلة", "Family")
            case .kids: L.t("الأطفال", "Kids")
            }
        }
    }

    /// Part of the day.
    enum When: Int, CaseIterable, Identifiable {
        case morning, afternoon, evening
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .morning: L.t("الصباح", "Morning")
            case .afternoon: L.t("العصر", "Afternoon")
            case .evening: L.t("المساء", "Evening")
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
        /// "this evening" or "tomorrow evening", for the summary.
        func phrase(tomorrow: Bool) -> String {
            switch self {
            case .morning: tomorrow ? L.t("صباح الغد", "tomorrow morning") : L.t("هذا الصباح", "this morning")
            case .afternoon: tomorrow ? L.t("عصر الغد", "tomorrow afternoon") : L.t("هذا العصر", "this afternoon")
            case .evening: tomorrow ? L.t("مساء الغد", "tomorrow evening") : L.t("هذا المساء", "this evening")
            }
        }
    }

    /// The kind of outing. Sprint 4: six styles instead of four moods, each with a short hint.
    enum Mood: Int, CaseIterable, Identifiable {
        case fun, adventure, heritage, relax, learn, food
        var id: Int { rawValue }
        var title: String {
            switch self {
            case .fun: L.t("ترفيه", "Fun")
            case .adventure: L.t("مغامرة", "Adventure")
            case .heritage: L.t("تراث", "Heritage")
            case .relax: L.t("استرخاء", "Relaxed")
            case .learn: L.t("تعلّم", "Learn")
            case .food: L.t("طعام", "Food")
            }
        }
        /// A few words under the title, so each style is clear.
        var hint: String {
            switch self {
            case .fun: L.t("فعاليات وألعاب", "Events and games")
            case .adventure: L.t("حماس ورياضة", "Thrills and sport")
            case .heritage: L.t("قلاع ومتاحف وأسواق", "Forts, museums, souqs")
            case .relax: L.t("مشي وبحر وهدوء", "Walks, sea and calm")
            case .learn: L.t("دورات وورش عمل", "Courses and workshops")
            case .food: L.t("مقاهٍ وأسواق ومهرجانات", "Cafés, markets, festivals")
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
            case .free: L.t("مجاني فقط", "Free only")
            default: L.t("حتى \(rawValue) د.ب", "Up to BD \(rawValue)")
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
    /// Sprint 4: how many plans were made for these answers (1 for the first one).
    var planNumber = 0
    /// Sprint 4: true when every plan that fits these answers was already shown.
    var noneLeft = false
    /// Sprint 4: why this plan fits the answers, in a few short sentences.
    var summary = ""
    /// True when Apple Intelligence worded the summary.
    var summaryByAI = false

    /// Places shown in any plan for these answers, so "Make it again" tries other places first.
    @ObservationIgnored private var shownIDs: Set<String> = []
    /// The places of every plan shown for these answers, so a plan (or part of one) never comes back.
    @ObservationIgnored private var shownPlans: [Set<String>] = []
    /// Changes with every plan, so a late Apple Intelligence answer never replaces a newer summary.
    @ObservationIgnored private var summaryToken = UUID()
    /// True when a place of the chosen style is open, and within the budget, at the hours of the plan on screen.
    @ObservationIgnored private var styleOpen = false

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

    /// Makes the best plan for the answers that was not shown yet. Each press of "Make it again" calls this again,
    /// so the user always gets something else; when nothing new is left, the last plan stays with a note (Sprint 4).
    func makePlan(catalog: CatalogViewModel, now: Date = Date()) {
        let calendar = Calendar.current
        let hoursLeft = when.hours.filter { $0 > calendar.component(.hour, from: now) }
        let tomorrow = hoursLeft.isEmpty
        let day = tomorrow ? calendar.date(byAdding: .day, value: 1, to: now) ?? now : now
        let hours = tomorrow ? when.hours : hoursLeft
        let pool = catalog.available(on: day, category: nil)
            .filter { suits($0) && (!$0.hasSeatLimit || $0.seatsLeft >= groupSize) }
        hasSearched = true
        guard let stops = bestNewPlan(from: pool, hours: hours) else {
            noneLeft = !plan.isEmpty // the last plan stays on screen (with its day), with a note under it
            return
        }
        isTomorrow = tomorrow
        styleOpen = pool.contains { item in
            match(item) == 2 && allowed(item) && affordable(item) && hours.contains { item.isOpen(at: $0) }
        }
        plan = stops
        shownPlans.append(Set(stops.map(\.item.id)))
        shownIDs.formUnion(stops.map(\.item.id))
        planNumber += 1
        noneLeft = false
        writeSummary()
    }

    /// Sprint 4: forgets the plans already shown for these answers and makes a new first plan ("Start over").
    func startOver(catalog: CatalogViewModel) {
        plan = []
        forgetShownPlans()
        makePlan(catalog: catalog)
    }

    /// Clears the old plan when an answer changes, so the plan and its prices always match the answers.
    func reset() {
        plan = []
        hasSearched = false
        forgetShownPlans()
    }

    private func forgetShownPlans() {
        shownIDs = []
        shownPlans = []
        planNumber = 0
        noneLeft = false
        summary = ""
        summaryByAI = false
        summaryToken = UUID()
    }

    /// Sprint 4: how well an item fits the chosen style: 2 = it is that style, 1 = close to it, 0 = not really.
    /// It looks at the category, the sub-type and words in the title (Arabic and English), so new listings fit too.
    func match(_ item: Item) -> Int {
        let title = (item.titleEN + " " + item.titleAR).folded
        let titleWords = title.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        let sub = item.subType ?? ""
        // A keyword must start a word, also after an Arabic prefix such as «ال» or «و»: «قلعة» finds «القلعة» and
        // "climb" finds "climbing", but «خيل» does not find «النخيل» and "fort" does not find "comfort".
        // Keywords of two words or more are looked for as they are.
        func has(_ keywords: [String]) -> Bool {
            keywords.contains { key in
                if key.contains(" ") { return title.contains(key) }
                return titleWords.contains { word in
                    !Words.lookAlikes.contains(where: { word.hasPrefix($0) })
                        && Words.prefixes.contains { word.hasPrefix($0 + key) }
                }
            }
        }
        switch mood {
        case .fun:
            if item.category == .events || item.category == .gatherings || has(Words.fun) { return 2 }
            return item.category == .activities ? 1 : 0
        case .adventure:
            if ["adventure", "horse", "bike"].contains(sub) || has(Words.adventure) { return 2 }
            return ["tennis", "football"].contains(sub) || has(Words.sport) ? 1 : 0
        case .heritage:
            if sub == "heritage" || has(Words.heritage) { return 2 }
            return item.category == .events ? 1 : 0
        case .relax:
            if item.seniorFriendly || has(Words.relax) { return 2 }
            return sub == "heritage" || has(Words.cafe) ? 1 : 0
        case .learn:
            if item.category == .courses || has(Words.learn) { return 2 }
            return sub == "heritage" ? 1 : 0
        case .food:
            if sub == "cooking" || has(Words.food) { return 2 }
            return item.category == .events ? 1 : 0 // festivals usually have food; a new shop may not
        }
    }

    /// Sprint 4: facts shown under a stop besides its style: a high rating, or made for kids. (Free entry already
    /// shows as the stop's price.)
    func reasons(for item: Item) -> [String] {
        var list: [String] = []
        if item.rating >= 4.5 { list.append("★ \(String(format: "%.1f", item.rating))") }
        if who == .kids && item.audience == .kids { list.append(L.t("مخصّص للأطفال", "Made for kids")) }
        return list
    }

    /// The best plan not shown yet (Sprint 4). Only places that fit the chosen style or come close to it are used
    /// while a new plan of those is left; other ideas join only after that. Each stop that is not the chosen style is
    /// marked in the plan. Nil when no new plan is left.
    private func bestNewPlan(from pool: [Item], hours: [Int]) -> [Stop]? {
        search(pool.filter { match($0) > 0 }, hours: hours) ?? search(pool, hours: hours)
    }

    /// Every place gets points: the chosen style matters most, then places not shown yet, then the rating, plus a
    /// little chance so equal places take turns. The style levels are 100 points apart, more than the most a place
    /// loses for being shown already (60), so a place of the chosen style always comes before a close one, and a close
    /// one before the rest. Then every mix of places for the free hours is tried, and the best one that is not a plan
    /// already shown (or part of one) wins.
    private func search(_ pool: [Item], hours: [Int]) -> [Stop]? {
        let lastIDs = Set(plan.map(\.item.id))
        var points: [String: Double] = [:]
        for item in pool {
            let level = match(item)
            var value = Double(level * 100) + max(item.rating, 0) * 2 + Double.random(in: 0..<5)
            if lastIDs.contains(item.id) {
                value -= 60 // it is in the plan on screen: give other places a turn first
            } else if shownIDs.contains(item.id) {
                value -= 30 // it was in an older plan
            }
            points[item.id] = value
        }
        // Up to 40 places for each hour, so the search stays quick even with a big catalogue. Places not shown yet
        // come first, so none of them is cut and "no other plans" is only said when it is true.
        let options: [[Item]] = hours.map { hour in
            Array(pool.filter { $0.isOpen(at: hour) && allowed($0) }
                .sorted { first, second in
                    let firstIsNew = !shownIDs.contains(first.id), secondIsNew = !shownIDs.contains(second.id)
                    if firstIsNew != secondIsNew { return firstIsNew }
                    return points[first.id, default: 0] > points[second.id, default: 0]
                }
                .prefix(40))
        }
        var best: [Stop]?
        var bestScore = -Double.infinity
        var stops: [Stop] = []

        func walk(_ index: Int, spent: Double, score: Double) {
            guard index < hours.count else {
                guard !stops.isEmpty, score > bestScore else { return }
                let ids = Set(stops.map(\.item.id))
                guard !shownPlans.contains(where: { ids.isSubset(of: $0) }) else { return }
                best = stops
                bestScore = score
                return
            }
            walk(index + 1, spent: spent, score: score) // this hour stays free
            for item in options[index] where !stops.contains(where: { $0.item.id == item.id }) {
                let price = cost(of: item)
                if let limit = budget.limit, spent + price > limit { continue }
                stops.append(Stop(hour: hours[index], item: item))
                // Every stop adds at least 20, so a fuller plan always wins over a shorter one.
                walk(index + 1, spent: spent + price, score: score + 80 + points[item.id, default: 0])
                stops.removeLast()
            }
        }
        walk(0, spent: 0, score: 0)
        return best
    }

    /// Free-only plans skip places whose price is not known, such as "Ticketed": we can't promise they are free.
    private func allowed(_ item: Item) -> Bool {
        budget != .free || item.priceNote == nil
    }

    /// True when the place alone fits the group's budget.
    private func affordable(_ item: Item) -> Bool {
        budget.limit.map { cost(of: item) <= $0 } ?? true
    }

    /// Hides adult items for kids and families, and kids-only items for people going without children.
    private func suits(_ item: Item) -> Bool {
        switch who {
        case .kids, .family: item.audience != .adults
        case .alone, .friends: item.audience != .kids
        }
    }

    /// Writes "why this plan" from the plan itself, then lets Apple Intelligence reword it when it is on the device.
    private func writeSummary() {
        let text = factualSummary()
        summary = text
        summaryByAI = false
        let token = UUID()
        summaryToken = token
        guard AISummaryService.isModelAvailable else { return }
        let facts = text + "\n" + plan.map { "\(Fmt.hour($0.hour)): \($0.item.title)" }.joined(separator: "\n")
        Task { [weak self] in
            let reworded = await AISummaryService.explainPick(itemTitle: L.t("خطة نزهة", "An outing plan"), facts: facts)
            guard let self, self.summaryToken == token, reworded != facts, !reworded.isEmpty else { return }
            self.summary = reworded
            self.summaryByAI = true
        }
    }

    /// The summary built from the plan: how many stops and for whom, how many fit the style, and the total.
    private func factualSummary() -> String {
        let count = plan.count
        let fitting = plan.filter { match($0.item) == 2 }.count
        let time = when.phrase(tomorrow: isTomorrow)
        let style = mood.title

        let stopsAR = L.arabicCount(count, one: "محطة واحدة", two: "محطتين", few: "محطات", many: "محطة")
        let forAR = who == .alone ? "لك وحدك" : groupSize == 2 ? "لشخصين" : "لـ\(groupSize) أشخاص"
        let first = L.t("خطة من \(stopsAR) \(time)، \(forAR).",
                        "\(L.plural(count, "stop", "stops")) \(time), for \(who == .alone ? "you" : "\(groupSize) people").")

        let second: String
        let others = count - fitting
        let otherPlaces = count == 1 ? L.t("مكاناً من نوع آخر", "another kind of place") : L.t("أماكن من أنواع أخرى", "other kinds of places")
        if fitting == count {
            second = count == 1 ? L.t("المحطة تناسب نوع «\(style)» الذي اخترته.", "It fits the \(style) style you chose.")
                   : count == 2 ? L.t("المحطتان تناسبان نوع «\(style)» الذي اخترته.", "Both fit the \(style) style you chose.")
                                : L.t("كل المحطات تناسب نوع «\(style)» الذي اخترته.", "All of them fit the \(style) style you chose.")
        } else if fitting == 0 && styleOpen {
            second = L.t("عرضنا لك الأماكن المتاحة من نوع «\(style)» في هذا الوقت، لذلك اخترنا لك \(otherPlaces).",
                         "You've already seen the places of the \(style) style open at this time, so we picked \(otherPlaces).")
        } else if fitting == 0 {
            second = L.t("لا توجد أماكن من نوع «\(style)» تناسب اختياراتك في هذا الوقت، لذلك اخترنا لك \(otherPlaces).",
                         "No places of the \(style) style fit your choices at this time, so we picked \(otherPlaces).")
        } else {
            let rest = others == 1 ? L.t("والمحطة الباقية فكرة أخرى تناسبك.", "the other one is another idea for you.")
                     : others == 2 ? L.t("والمحطتان الباقيتان فكرتان أخريان تناسبانك.", "the other two are other ideas for you.")
                                   : L.t("والمحطات الباقية أفكار أخرى تناسبك.", "the others are other ideas for you.")
            second = L.t("المحطات من نوع «\(style)»: \(fitting) من \(count)، \(rest)",
                         "\(fitting) of \(count) stops \(fitting == 1 ? "fits" : "fit") the \(style) style; \(rest)")
        }
        return [first, second, priceSentence()].joined(separator: " ")
    }

    /// The last sentence: the total, or what is known of it when some prices are not fixed ("$$", "Ticketed").
    /// The budget is only promised when every price is known.
    private func priceSentence() -> String {
        let count = plan.count
        let known = plan.filter { $0.item.priceNote == nil }.count
        let unknown = count - known
        guard unknown > 0 else {
            if total == 0 {
                return count == 1 ? L.t("المحطة مجانية.", "It's free.") : L.t("كل المحطات مجانية.", "Every stop is free.")
            }
            if let limit = budget.limit {
                return L.t("المجموع \(Fmt.price(total))، ضمن ميزانيتك البالغة \(Fmt.price(limit)).",
                           "\(Fmt.price(total)) in total, within your \(Fmt.price(limit)) budget.")
            }
            return L.t("المجموع \(Fmt.price(total)).", "\(Fmt.price(total)) in total.")
        }
        if known == 0 {
            return count == 1 ? L.t("سعر المحطة غير محدد، فتأكّد منه قبل الذهاب.", "Its price varies, so check it before you go.")
                              : L.t("أسعار المحطات غير محددة، فتأكّد منها قبل الذهاب.", "These prices vary, so check them before you go.")
        }
        let varies = unknown == 1 ? L.t("سعر إحدى المحطات غير محدد", "one stop's price varies")
                                  : L.t("بعض الأسعار غير محددة", "some prices vary")
        if total == 0 {
            let free = known == 1 ? L.t("والمحطة الأخرى مجانية", "the other stop is free")
                     : known == 2 ? L.t("والمحطتان الأخريان مجانيتان", "the other two are free")
                                  : L.t("والمحطات الأخرى مجانية", "the other stops are free")
            return L.t("\(varies)، \(free).", "\(varies.prefix(1).uppercased() + varies.dropFirst()); \(free).")
        }
        return L.t("مجموع الأسعار المعروفة \(Fmt.price(total))، و\(varies).", "Known prices total \(Fmt.price(total)); \(varies).")
    }
}

/// Sprint 4: words in a title that show its outing style, folded (lowercase, no accents, no Arabic short vowels).
private enum Words {
    static let fun = folded(["festival", "bowling", "golf", "skating", "escape", "trampoline", "laser", "water park",
                             "waterpark", "wildlife", "cinema", "game", "night", "party",
                             "مهرجان", "بولينج", "بولنج", "غولف", "جولف", "تزلج", "الهروب", "ترامبولين", "ليزر", "ألعاب",
                             "سينما", "ليالي", "حفلة", "الحديقة المائية", "الحياة البرية"])
    static let adventure = folded(["adventure", "kayak", "diving", "dive", "snorkel", "jet ski", "quad", "desert", "climb",
                                   "paintball", "kart", "archery", "camp", "paddle", "surf", "skydiv", "zipline", "horse",
                                   "cycling",
                                   "مغامرة", "غوص", "تجديف", "كاياك", "دراجة", "صحراء", "صحراوي", "تسلق", "رماية", "تخييم",
                                   "خيل", "كارتينج", "سنوركل"])
    static let sport = folded(["sport", "court", "pitch", "football", "basketball", "padel", "tennis", "run", "swim", "gym",
                               "رياضة", "ملعب", "كرة", "سباحة", "بادل", "تنس", "جري"])
    static let heritage = folded(["heritage", "fort", "souq", "museum", "mosque", "quran", "dilmun", "pearl", "dhow",
                                  "traditional", "sadu", "calligraphy", "pottery", "tree of life", "muharraq",
                                  "تراث", "قلعة", "متحف", "مسجد", "قرآن", "دلمون", "اللؤلؤ", "محمل", "سدو", "الخط العربي",
                                  "فخار", "شجرة الحياة", "المحرق", "سوق المنامة"])
    static let relax = folded(["walk", "stroll", "garden", "cruise", "yoga", "sunset", "relax", "calm", "gentle", "picnic",
                               "مشي", "نزهة", "جولة", "رحلة بحرية", "يوغا", "غروب", "استرخاء", "هادئ"])
    static let cafe = folded(["cafe", "coffee", "مقهى", "قهوة"])
    static let learn = folded(["course", "workshop", "lesson", "class", "academy", "beginner", "tutorial", "learn", "training",
                               "دورة", "دورات", "ورش", "درس", "دروس", "أكاديمية", "للمبتدئين", "تعلم", "تدريب", "تعليم"])
    static let food = folded(["food", "cafe", "coffee", "restaurant", "market", "cake", "chef", "cupcake", "cook",
                              "breakfast", "dinner", "karak", "bakery", "sweets", "halwa",
                              "طعام", "مأكولات", "الأكل", "مقهى", "قهوة", "مطعم", "كيك", "طبخ", "حلويات", "حلوى", "كرك",
                              "مخبز", "عشاء", "فطور", "سوق المزارعين", "الطهي"])

    /// Arabic prefixes a keyword may follow inside a word: «القلعة»، «والمتحف»، «بالخيل»، «للسباحة».
    static let prefixes = ["", "ال", "و", "وال", "ب", "بال", "ل", "لل", "ف", "فال", "ك", "كال"]
    /// Words that start like a keyword but mean something else ("classic" is not a class).
    static let lookAlikes = folded(["classic"])

    private static func folded(_ words: [String]) -> [String] { words.map(\.folded) }
}

private extension String {
    /// Lowercase, without accents or Arabic short vowels, so "Café" matches "cafe" and «فخّار» matches «فخار».
    var folded: String { folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil) }
}
