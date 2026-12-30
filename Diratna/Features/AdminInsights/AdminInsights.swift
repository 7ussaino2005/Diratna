// Diratna – F11 · Admin insights: numbers worked out from the listing requests (Sprint 4)

import Foundation

/// A summary of all listing requests. It is calculated in the app from requests the admin
/// panel already loads, so it needs no new Firestore fields or rules.
struct AdminInsights {
    /// A request that waits this many days is late.
    static let lateAfterDays = 3

    /// The requests of one kind (shop, event, course, meetup or ad).
    struct KindRow: Identifiable {
        let kind: ListingRequest.Kind
        let approved: Int
        let rejected: Int
        let pending: Int
        var id: String { kind.rawValue }
        var total: Int { approved + rejected + pending }
    }

    /// One rejection reason and how many times it was used.
    struct ReasonRow: Identifiable {
        let title: String
        let count: Int
        var id: String { title }
    }

    let total: Int
    let approved: Int
    let rejected: Int
    /// Requests still waiting, the oldest first.
    let waiting: [ListingRequest]
    let late: [ListingRequest]
    let kinds: [KindRow]
    let reasons: [ReasonRow]
    /// The price of all approved ads. Payments in the app are a demo, so this is not real income.
    let adValue: Double

    init(requests: [ListingRequest], now: Date = Date()) {
        total = requests.count
        approved = requests.filter { $0.status == .approved }.count
        rejected = requests.filter { $0.status == .rejected }.count
        // Waiting = pending review or accepted and awaiting the organizer's payment, so
        // Approved + Rejected + Waiting always adds up to Total.
        waiting = requests.filter { $0.status == .pending || $0.status == .priced }.sorted { $0.createdAt < $1.createdAt }
        late = waiting.filter { Self.daysWaiting($0, now: now) >= Self.lateAfterDays }
        kinds = ListingRequest.Kind.allCases.map { kind in
            let mine = requests.filter { $0.kind == kind }
            return KindRow(kind: kind,
                           approved: mine.filter { $0.status == .approved }.count,
                           rejected: mine.filter { $0.status == .rejected }.count,
                           pending: mine.filter { $0.status == .pending || $0.status == .priced }.count)
        }
        .filter { $0.total > 0 }
        .sorted { $0.total > $1.total }
        reasons = Self.countReasons(requests)
        adValue = requests.filter { $0.kind == .ad && $0.status == .approved }.reduce(0) { $0 + $1.adCost }
    }

    /// Approved out of all decided requests, 0 to 100. Nil when nothing is decided yet.
    var approvalRate: Int? {
        let decided = approved + rejected
        return decided == 0 ? nil : Int((Double(approved) / Double(decided) * 100).rounded())
    }

    /// Whole days since the request was sent.
    static func daysWaiting(_ request: ListingRequest, now: Date = Date()) -> Int {
        max(0, Calendar.current.dateComponents([.day], from: request.createdAt, to: now).day ?? 0)
    }

    /// The ready-made reasons in both languages. A reason is saved as text in the language of the admin
    /// who wrote it, so both are needed to count it. Keep equal to `RequestsViewModel.rejectReasons`.
    /// `oldAR` is the wording before the formal Arabic update, so reasons saved before it still count.
    private static let knownReasons: [(ar: String, en: String, oldAR: String?)] = [
        ("المعلومات ناقصة", "Missing information", nil),
        ("الصور غير واضحة", "Photos are unclear", "الصور مو واضحة"),
        ("مكرّر لإعلان موجود", "Duplicates an existing listing", "مكرر مع شي موجود"),
        ("مخالف لشروط التطبيق", "Violates app terms", nil),
        ("التواريخ أو الأسعار غير صحيحة", "Wrong dates or prices", "التواريخ أو الأسعار غلط")
    ]

    /// Does a saved reason contain this ready-made reason, in either language or in the old wording?
    private static func matches(_ text: String, _ known: (ar: String, en: String, oldAR: String?)) -> Bool {
        text.contains(known.ar) || text.contains(known.en) || (known.oldAR.map { text.contains($0) } ?? false)
    }

    /// Counts each reason. One request can have several, and a free note counts as "Other".
    private static func countReasons(_ requests: [ListingRequest]) -> [ReasonRow] {
        let texts = requests.filter { $0.status == .rejected }.compactMap(\.reason)
        var rows = knownReasons.map { known in
            ReasonRow(title: L.t(known.ar, known.en),
                      count: texts.filter { matches($0, known) }.count)
        }
        let other = texts.filter { text in
            !knownReasons.contains { matches(text, $0) }
        }.count
        rows.append(ReasonRow(title: L.t("سبب آخر", "Other"), count: other))
        return rows.filter { $0.count > 0 }.sorted { $0.count > $1.count }
    }

    /// A short text the admin can share with the team. It has no names or contact details.
    var shareText: String {
        var lines = [L.t("ملخص طلبات ديرتنا", "Diratna requests summary"),
                     L.t("الكل: \(total)", "Total: \(total)"),
                     L.t("مقبولة: \(approved)", "Approved: \(approved)"),
                     L.t("مرفوضة: \(rejected)", "Rejected: \(rejected)"),
                     L.t("تنتظر: \(waiting.count) (متأخرة: \(late.count))", "Waiting: \(waiting.count) (late: \(late.count))")]
        if let approvalRate { lines.append(L.t("نسبة القبول: \(approvalRate)%", "Approval rate: \(approvalRate)%")) }
        if let top = reasons.first { lines.append(L.t("أكثر سبب رفض: \(top.title)", "Top rejection reason: \(top.title)")) }
        return lines.joined(separator: "\n")
    }
}
