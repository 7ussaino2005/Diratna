// Diratna – Sprint 4 · "Smart suggestions" on Pick for me: the visitor types what they feel like
// and the app shows the listings that fit. It runs on the phone; nothing is sent anywhere.

import SwiftUI

struct SmartSuggestionsCard: View {
    @Environment(CatalogViewModel.self) private var catalog
    @State private var text = ""
    /// Nil until the first search, so the empty message shows only after one.
    @State private var results: [Item]?
    /// Sprint 4: listings already suggested for these words, so asking again gives something else.
    @State private var shownIDs: Set<String> = []
    /// The words of the last search, written the way they are matched.
    @State private var lastQuery = ""
    /// Sprint 4: true when everything that fits these words was already suggested.
    @State private var noneLeft = false
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(L.t("اقتراحات ذكية", "Smart suggestions"), systemImage: "lightbulb.max.fill")
                .font(.app(16, .bold)).foregroundStyle(Theme.tealText)
            Text(L.t("اكتب ما ترغب فيه، وسنعرض لك ما يناسبك.", "Type what you feel like and we'll show what fits."))
                .font(.app(13)).foregroundStyle(Theme.muted)
            HStack(spacing: 8) {
                TextField(L.t("مثال: شيء بحري مع الأطفال", "e.g. something by the sea with the kids"), text: $text)
                    .font(.app(15))
                    .submitLabel(.search)
                    .focused($focused)
                    .onSubmit(search)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 44)
                    .background(Theme.bg, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.line))
                Button(action: search) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 16, weight: .semibold))
                        .frame(width: 44, height: 44)
                        .background(Theme.teal, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)
                }
                .buttonStyle(.plain)
                .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel(L.t("اقترح", "Suggest"))
            }
            if let results {
                if noneLeft {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(L.t("لا توجد اقتراحات أخرى لهذا الطلب حالياً. جرّب كلمات أخرى.",
                                  "No other suggestions are available for this right now. Try other words."),
                              systemImage: "tray")
                            .font(.app(13)).foregroundStyle(Theme.muted)
                        Button(L.t("اعرض الاقتراحات من البداية", "Show the first suggestions again"), action: startOver)
                            .font(.app(13, .semibold))
                            .foregroundStyle(Theme.tealText)
                    }
                } else if results.isEmpty {
                    Text(L.t("لم نجد شيئاً مناسباً. جرّب كلمات أخرى مثل: بحر، أطفال، تراث، رياضة، أكل.",
                             "Nothing fits yet. Try other words, such as: sea, kids, heritage, sport, food."))
                        .font(.app(13)).foregroundStyle(Theme.muted)
                } else {
                    VStack(spacing: 8) {
                        ForEach(results) { item in
                            NavigationLink(value: item) { row(item) }
                                .buttonStyle(.plain)
                        }
                    }
                    // Sprint 4: the next listings that fit, never one that was already suggested.
                    Button(action: search) {
                        Label(L.t("اقترح لي شيئاً آخر", "Suggest something else"), systemImage: "arrow.triangle.2.circlepath")
                            .font(.app(13, .semibold))
                            .frame(maxWidth: .infinity, minHeight: 40)
                    }
                    .buttonStyle(.bordered)
                    .tint(Theme.tealText)
                }
            }
            Label(L.t("تعمل الاقتراحات داخل هاتفك ولا تُرسل إلى أي جهة.", "Suggestions run on your phone and aren't sent anywhere."),
                  systemImage: "lock.shield")
                .font(.app(11)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func row(_ item: Item) -> some View {
        HStack(spacing: 12) {
            ItemThumb(item: item, corner: 10).frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title).font(.app(14, .semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                Text(L.line(item.category.title, item.priceText)).font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
            }
            Spacer(minLength: 6)
            Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted.opacity(0.6))
        }
        .padding(8)
        .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14))
        .contentShape(Rectangle())
    }

    /// New words start fresh. The same words again give the next five listings that fit, skipping
    /// the ones already suggested; when none are left, the card says so (Sprint 4).
    private func search() {
        focused = false
        let query = SmartSuggestions.normalize(text).split(separator: " ").joined(separator: " ")
        if query != lastQuery {
            lastQuery = query
            shownIDs = []
        }
        let next = SmartSuggestions.match(text, in: catalog.items, limit: .max)
            .filter { !shownIDs.contains($0.id) }
            .prefix(5)
        noneLeft = next.isEmpty && !shownIDs.isEmpty
        results = Array(next)
        shownIDs.formUnion(next.map(\.id))
    }

    /// Forgets what was suggested, so the best matches show again.
    private func startOver() {
        shownIDs = []
        search()
    }
}

/// The matching itself: words (Arabic or English) and their close meanings, scored on each listing's text.
enum SmartSuggestions {
    /// Words that mean nearly the same thing. If the visitor types one, all of them are looked for.
    static let groups: [[String]] = [
        ["بحر", "بحري", "شاطئ", "ساحل", "سباحه", "غوص", "كاياك", "قارب", "يخت", "جزيره", "sea", "beach", "swim", "diving", "kayak", "boat", "island"],
        ["اطفال", "طفل", "ياهل", "يهال", "عيال", "عائله", "عائلي", "kids", "kid", "children", "child", "family"],
        ["اكل", "مطعم", "مطاعم", "قهوه", "كوفي", "كافيه", "حلويات", "food", "eat", "restaurant", "coffee", "cafe", "dessert"],
        ["رياضه", "كوره", "تنس", "جري", "مشي", "دراجه", "sport", "football", "tennis", "run", "walk", "bike", "padel"],
        ["تراث", "تاريخ", "قلعه", "متحف", "اثار", "قديم", "heritage", "history", "fort", "museum", "old"],
        ["حفله", "حفل", "موسيقى", "غناء", "مسرح", "concert", "music", "show", "theatre", "theater"],
        ["تسوق", "محل", "مول", "مجمع", "سوق", "shopping", "shop", "mall", "market", "store"],
        ["فن", "رسم", "فخار", "ورشه", "حرف", "art", "painting", "pottery", "workshop", "craft"],
        ["دوره", "تعلم", "كلاس", "درس", "course", "learn", "class", "lesson"],
        ["صحراء", "بر", "تخييم", "كشته", "خيمه", "desert", "camping", "camp"],
        ["خيل", "فروسيه", "خيول", "horse", "riding"],
        ["ليل", "ليالي", "سهره", "night", "evening"],
        ["الغاز", "هروب", "لغز", "escape", "puzzle"],
        ["طبيعه", "حديقه", "مزرعه", "مزارعين", "nature", "park", "garden", "farm", "farmers"],
        ["كبار السن", "متقاعد", "seniors", "elderly"],
    ]

    /// Words that ask for something free or cheap.
    static let cheapWords = ["مجاني", "ببلاش", "رخيص", "free", "cheap"]
    /// Words that ask for women and girls.
    static let womenWords = ["بنات", "نساء", "حريم", "women", "girls", "ladies"]

    /// Common words that say nothing about the place ("I want something with ...").
    static let stopWords: Set<String> = ["ابي", "ابغي", "اريد", "ودي", "حاب", "شيء", "على", "الى", "عشان", "وايد",
                                         "want", "something", "some", "with", "the", "and", "for", "like", "feel", "place"]

    /// The best five listings that have not ended, or none when nothing matches.
    static func match(_ query: String, in items: [Item], limit: Int = 5) -> [Item] {
        let q = normalize(query)
        let tokens = q.split(separator: " ").map(String.init)
        guard !tokens.isEmpty else { return [] }

        /// "بحريه" or "البحر" counts as "بحر"; very short words must match exactly.
        func hits(_ token: String, _ word: String) -> Bool {
            let bare = stripArticle(token)
            return token == word || bare == word || (word.count >= 3 && bare.hasPrefix(word))
        }

        // The typed words, plus every word of a group the visitor touched.
        var needles = Set(tokens.map(stripArticle).filter { $0.count >= 3 && !stopWords.contains($0) })
        for group in groups where group.contains(where: { word in
            word.contains(" ") ? q.contains(word) : tokens.contains { hits($0, word) }
        }) {
            needles.formUnion(group)
        }
        needles = needles.filter { $0.count >= 3 } // two letters would match inside too many words
        let wantsCheap = cheapWords.contains { q.contains($0) }
        let wantsWomen = womenWords.contains { q.contains($0) }
        guard !needles.isEmpty || wantsCheap || wantsWomen else { return [] }

        let scored: [(item: Item, score: Int)] = items.filter { !$0.hasEnded }.map { item in
            let title = normalize(item.titleAR + " " + item.titleEN)
            let rest = normalize([item.aboutAR, item.aboutEN, item.placeAR, item.placeEN, item.areaAR, item.areaEN,
                                  item.category.title, item.group ?? "", item.subType ?? "", item.ages].joined(separator: " "))
            var score = 0
            for needle in needles {
                if title.contains(needle) { score += 3 } else if rest.contains(needle) { score += 1 }
            }
            if wantsCheap { score += item.price == 0 ? 3 : (item.price <= 3 ? 1 : 0) }
            if wantsWomen, item.isForWomen { score += 3 }
            return (item, score)
        }
        return scored.filter { $0.score > 0 }
            .sorted { $0.score != $1.score ? $0.score > $1.score : $0.item.rating > $1.item.rating }
            .prefix(limit)
            .map(\.item)
    }

    /// Lower case, one form of alef, ta marbuta as ha, alef maqsura as ya, no diacritics or punctuation.
    nonisolated static func normalize(_ text: String) -> String {
        var s = text.lowercased()
        for (from, to) in [("أ", "ا"), ("إ", "ا"), ("آ", "ا"), ("ة", "ه"), ("ى", "ي"), ("ؤ", "و"), ("ئ", "ي")] {
            s = s.replacingOccurrences(of: from, with: to)
        }
        s = s.folding(options: [.diacriticInsensitive], locale: nil)
        let kept = s.unicodeScalars.map { CharacterSet.letters.contains($0) || CharacterSet.decimalDigits.contains($0) ? Character($0) : " " }
        return String(kept)
    }

    /// "البحر" → "بحر", so a word with "the" still matches.
    nonisolated static func stripArticle(_ word: String) -> String {
        word.hasPrefix("ال") && word.count > 3 ? String(word.dropFirst(2)) : word
    }
}
