// Diratna – Sprint 4 · Points history (opened from Points & rewards)

import SwiftUI

/// One line of the points history: what happened, when, and the points it gave or took.
struct PointsEntry: Identifiable, Hashable {
    enum Kind: Hashable { case booking, review, hobby, earlier }

    let id: String
    let kind: Kind
    let title: String
    let date: Date?
    /// Points added (above 0) or taken away (below 0).
    let points: Int

    var icon: String {
        switch kind {
        case .booking: "ticket.fill"
        case .review: "star.fill"
        case .hobby: "book.closed.fill"
        case .earlier: "clock.arrow.circlepath"
        }
    }

    var color: Color {
        switch kind {
        case .booking: Theme.teal
        case .review: Theme.gold
        case .hobby: Color(hex: 0x8E5BD0) // the hobby log's colour on the profile
        case .earlier: Theme.muted
        }
    }

    var kindTitle: String {
        switch kind {
        case .booking: L.t("حجز", "Booking")
        case .review: L.t("تقييم", "Review")
        case .hobby: L.t("سجل الهوايات", "Hobby log")
        case .earlier: points >= 0 ? L.t("نقاط سابقة", "Earlier points") : L.t("تعديل النقاط", "Points adjusted")
        }
    }
}

/// A reward bought with points, and how many times.
struct PointsSpending: Identifiable, Hashable {
    let reward: Reward
    let count: Int
    var id: String { reward.id }
    var points: Int { reward.cost * count }
}

/// Where the user's points came from and where they went.
///
/// The app keeps no separate log of points, so the history is built from what is saved:
/// bookings (+50 each), reviews of places the user booked, logged or saved (+20 each),
/// hobby entries that earned points (+5 each), and rewards bought with points.
/// Points none of these explain (demo data, deleted hobby entries, older activity) are one
/// "Earlier points" line, so the history always adds up to the balance.
struct PointsHistoryView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog

    @State private var entries: [PointsEntry] = []
    @State private var spending: [PointsSpending] = []
    @State private var isLoading = true
    @State private var loaded = false
    @State private var errorMessage: String?

    var body: some View {
        PointsHistoryList(balance: session.user?.points ?? 0, entries: entries, spending: spending,
                          loaded: loaded, errorMessage: errorMessage)
            .overlay { if isLoading && !loaded { ProgressView() } }
            .navigationTitle(L.t("سجل النقاط", "Points history"))
            .navigationBarTitleDisplayMode(.inline)
            .task { await load() }
            .refreshable {
                await session.refreshUser()
                await load()
            }
    }

    // MARK: Loading

    private func load() async {
        guard let user = session.user else { isLoading = false; loaded = true; return }
        isLoading = true
        defer { isLoading = false }
        let store = FirestoreService.shared
        do {
            let bookings = try await store.fetchBookings(uid: user.id)
            let hobbies = try await store.fetchHobbies(uid: user.id)
            // Reviews are saved under each place with the user's id. Any place can be reviewed, even one
            // that was never booked, so every place is a candidate; a place with no reviews at all is skipped,
            // which keeps the reads few. Places no longer in the app (from the user's own lists) are always checked.
            var candidates = Set(bookings.map(\.itemId))
            candidates.formUnion(hobbies.compactMap(\.itemId))
            candidates.formUnion(user.saved)
            candidates.formUnion(catalog.items.map(\.id))
            let placeIds = candidates.filter { id in catalog.item(id: id).map { $0.reviewCount > 0 } ?? true }
            let reviews = try await store.ownReviews(uid: user.id, itemIds: Array(placeIds))

            let titles = Dictionary(bookings.map { ($0.itemId, $0.itemTitle) }, uniquingKeysWith: { first, _ in first })
                .merging(hobbies.compactMap { entry in entry.itemId.map { ($0, entry.title) } }, uniquingKeysWith: { first, _ in first })
            let history = Self.history(
                balance: user.points, owned: user.rewards, bookings: bookings, hobbies: hobbies,
                reviews: reviews.map { review in
                    (itemId: review.itemId,
                     title: catalog.item(id: review.itemId)?.title ?? titles[review.itemId] ?? L.t("مكان في ديرتنا", "A place in Diratna"),
                     date: review.date)
                })
            entries = history.entries
            spending = history.spending
            errorMessage = nil
        } catch {
            errorMessage = L.t("تعذّر تحميل سجل النقاط. اسحب للأسفل لإعادة المحاولة.", "Couldn't load the points history. Pull down to try again.")
        }
        loaded = true
    }

    /// Builds the history from what is saved, newest first. The lines and the rewards bought always
    /// add up to `balance`: what they do not explain becomes one "Earlier points" line at the end.
    static func history(balance: Int, owned: [String: Int], bookings: [Booking], hobbies: [HobbyEntry],
                        reviews: [(itemId: String, title: String, date: Date?)]) -> (entries: [PointsEntry], spending: [PointsSpending]) {
        var entries: [PointsEntry] = []
        for booking in bookings {
            entries.append(PointsEntry(id: "booking-" + booking.id, kind: .booking,
                                       title: booking.itemTitle.isEmpty ? L.t("حجز", "Booking") : booking.itemTitle,
                                       date: booking.createdAt, points: Reward.bookingPoints))
        }
        for review in reviews {
            entries.append(PointsEntry(id: "review-" + review.itemId, kind: .review, title: review.title,
                                       date: review.date, points: Reward.reviewPoints))
        }
        for entry in hobbies where entry.points > 0 {
            entries.append(PointsEntry(id: "hobby-" + entry.id, kind: .hobby, title: entry.title,
                                       date: entry.createdAt, points: entry.points))
        }
        // Newest first. A review saved without a date still counts; it is listed after the dated lines.
        entries.sort { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }

        // Rewards bought = the ones still unused + the ones used on a booking.
        let spending = Reward.all.compactMap { reward -> PointsSpending? in
            let count = (owned[reward.id] ?? 0) + bookings.filter { $0.rewardId == reward.id }.count
            return count > 0 ? PointsSpending(reward: reward, count: count) : nil
        }

        let explained = entries.reduce(0) { $0 + $1.points } - spending.reduce(0) { $0 + $1.points }
        let rest = balance - explained
        if rest != 0 {
            entries.append(PointsEntry(id: "earlier", kind: .earlier,
                                       title: rest > 0 ? L.t("نقاط قبل هذا السجل", "Points from before this history")
                                                       : L.t("نقاط خُصمت من رصيدك", "Points taken off your balance"),
                                       date: nil, points: rest))
        }
        return (entries, spending)
    }
}

/// The points history itself: the balance, each month's lines, the rewards bought and how to earn.
struct PointsHistoryList: View {
    let balance: Int
    let entries: [PointsEntry]
    let spending: [PointsSpending]
    var loaded = true
    var errorMessage: String? = nil

    private var dated: [PointsEntry] { entries.filter { $0.date != nil } }
    /// Lines without a date: the "Earlier points" line, and a review saved without its date.
    private var undated: [PointsEntry] { entries.filter { $0.date == nil } }
    private var earlier: PointsEntry? { entries.first { $0.kind == .earlier } }
    private var earned: Int { entries.filter { $0.points > 0 }.reduce(0) { $0 + $1.points } }
    private var spent: Int { spending.reduce(0) { $0 + $1.points } + entries.filter { $0.points < 0 }.reduce(0) { $0 - $1.points } }

    var body: some View {
        List {
            Section { summary }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.app(13)).foregroundStyle(Theme.dangerText)
                }
            }

            if loaded && entries.isEmpty && spending.isEmpty && errorMessage == nil {
                Section { emptyState }
            }

            if !dated.isEmpty {
                Section(L.t("النشاط", "Activity")) {
                    ForEach(dated) { entryRow($0) }
                }
            }

            if !spending.isEmpty {
                Section {
                    ForEach(spending) { spendingRow($0) }
                } header: {
                    Text(L.t("مكافآت اشتريتها بالنقاط", "Rewards bought with points"))
                } footer: {
                    Text(L.t("تُستخدم كل مكافأة مرة واحدة كخصم على حجز.", "Each reward is used once, as a discount on a booking."))
                }
            }

            if !undated.isEmpty {
                Section {
                    ForEach(undated) { entryRow($0) }
                } footer: {
                    if earlier != nil {
                        Text(L.t("نقاط لا يشرحها حجز أو تقييم أو سجل محفوظ، مثل نقاط الحساب التجريبي أو سجلات هوايات محذوفة.",
                                 "Points no saved booking, review or entry explains, such as demo account points or deleted hobby entries."))
                    }
                }
            }

            Section {
                earnRow(L.t("حجز", "A booking"), icon: "ticket.fill", points: Reward.bookingPoints)
                earnRow(L.t("تقييم مكان", "Reviewing a place"), icon: "star.fill", points: Reward.reviewPoints)
                earnRow(L.t("سجل هواية (حتى \(HobbyEntry.paidEntriesPerDay) في اليوم)",
                            "A hobby entry (up to \(HobbyEntry.paidEntriesPerDay) a day)"),
                        icon: "book.closed.fill", points: HobbyEntry.pointsPerEntry)
            } header: {
                Text(L.t("كيف تكسب النقاط", "How you earn points"))
            }
        }
        .font(.app(15))
    }

    // MARK: Parts

    /// The balance, and what was earned and spent in total.
    private var summary: some View {
        VStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(L.t("رصيدك", "Your balance")).font(.app(13)).foregroundStyle(Theme.muted)
                Text(L.code("\(balance)"))
                    .font(.app(36, .heavy)).foregroundStyle(Theme.ink).monospacedDigit()
                Text(L.t(L.arabicNoun(balance, singular: "نقطة", plural: "نقاط"), balance == 1 ? "point" : "points"))
                    .font(.app(13, .semibold)).foregroundStyle(Theme.goldText)
            }
            HStack(spacing: 0) {
                total(L.t("كسبت", "Earned"), value: "+\(earned)", color: Theme.successText)
                Divider().frame(height: 34)
                total(L.t("صرفت", "Spent"), value: spent == 0 ? "0" : "−\(spent)", color: Theme.dangerText)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func total(_ title: String, value: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(L.code(value)).font(.app(18, .bold)).foregroundStyle(color).monospacedDigit()
            Text(title).font(.app(12)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "star.circle")
                .font(.system(size: 30)).foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
            Text(L.t("لا توجد نقاط بعد", "No points yet")).font(.app(16, .semibold))
            Text(L.t("احجز نشاطاً أو قيّم مكاناً أو سجّل هواية، وستظهر نقاطك هنا.",
                     "Book something, review a place or log a hobby, and your points show here."))
                .font(.app(13)).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
    }

    private func entryRow(_ entry: PointsEntry) -> some View {
        HStack(spacing: 12) {
            iconTile(entry.icon, color: entry.color)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title).font(.app(15, .medium)).foregroundStyle(Theme.ink).lineLimit(2)
                Text(entry.date.map { L.line(entry.kindTitle, dayText($0)) } ?? entry.kindTitle)
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 8)
            pointsText(entry.points)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private func spendingRow(_ item: PointsSpending) -> some View {
        HStack(spacing: 12) {
            iconTile("gift.fill", color: Theme.danger)
            VStack(alignment: .leading, spacing: 2) {
                Text(item.reward.title).font(.app(15, .medium)).foregroundStyle(Theme.ink).lineLimit(2)
                Text(L.t(L.line("اشتريتها " + L.arabicCount(item.count, one: "مرة واحدة", two: "مرتين", few: "مرات", many: "مرة"),
                                "\(item.reward.cost) نقطة للمرة"),
                         L.line("Bought " + L.plural(item.count, "time", "times"), "\(item.reward.cost) points each")))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 8)
            pointsText(-item.points)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    private func earnRow(_ title: String, icon: String, points: Int) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.app(14, .medium)).foregroundStyle(Theme.tealText)
                .frame(width: 24).accessibilityHidden(true)
            Text(title).font(.app(14)).foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            pointsText(points)
        }
        .accessibilityElement(children: .combine)
    }

    /// "29 December", or "29 December 2025" when it is not this year.
    private func dayText(_ date: Date) -> String {
        guard !Calendar.current.isDate(date, equalTo: Date(), toGranularity: .year) else { return Fmt.day(date) }
        let f = DateFormatter()
        f.locale = Locale(identifier: L.isArabic ? "ar" : "en")
        f.dateFormat = "d MMMM yyyy"
        return f.string(from: date)
    }

    private func iconTile(_ icon: String, color: Color) -> some View {
        Image(systemName: icon)
            .font(.app(14, .semibold)).foregroundStyle(color)
            .frame(width: 34, height: 34)
            .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
            .accessibilityHidden(true)
    }

    /// "+50" in green or "−200" in red. The sign stays in front in Arabic too.
    private func pointsText(_ points: Int) -> some View {
        Text(L.code(points >= 0 ? "+\(points)" : "−\(-points)"))
            .font(.app(15, .bold))
            .foregroundStyle(points >= 0 ? Theme.successText : Theme.dangerText)
            .monospacedDigit()
    }
}
