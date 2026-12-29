// Diratna – F7 · Hobby log logic

import Foundation
import Observation

/// The user's hobby log (F7). Every entry is an activity from the catalog, so the log is a
/// timeline of things that really exist in Diratna. A new entry earns 5 points, three times a day,
/// and one entry can be marked as "My favourite experience" for the profile.
@MainActor
@Observable
final class HobbyLogViewModel {
    var entries: [HobbyEntry] = []
    var isLoading = false
    var errorMessage: String?
    /// Short confirmation after a save, e.g. "+5 points". Cleared when the log opens or closes.
    var notice: String?
    /// True after Firestore refused the points although today's limit was not reached and the daily
    /// counter was right, for example because the updated security rules are not deployed yet.
    /// From then on entries are saved without points and the screens stop promising "+5". It is
    /// off again when the profile screen is built again (log in, language switch, app restart).
    var pointsPaused = false
    /// False until the entries were loaded once. Before that an empty list only means "not known yet".
    private(set) var hasLoaded = false
    /// True when the last try to load the entries failed.
    private(set) var loadFailed = false
    /// Saves that are still running, by activity. A second try for the same activity (a sheet that
    /// was closed during a slow save and then opened again) waits for the first one and gets its
    /// entry, so the activity is not saved twice by accident.
    private var runningSaves: [String: Task<HobbyEntry?, Never>] = [:]

    private let store = FirestoreService.shared

    // MARK: Loading

    /// Loads the saved entries, newest first.
    func load(uid: String?) async {
        guard let uid else { return }
        if loadFailed { errorMessage = nil } // a new try: the old reason is not shown while it runs
        isLoading = true
        defer { isLoading = false }
        do {
            entries = try await store.fetchHobbies(uid: uid)
            hasLoaded = true
            loadFailed = false
            errorMessage = nil
        } catch {
            loadFailed = true
            errorMessage = error.localizedDescription
        }
    }

    /// Pull to refresh. It also gives the points another try, in case they were paused for a
    /// reason that is over by now (the rules were updated, or the refusal was a one-time one).
    func refresh(uid: String?) async {
        pointsPaused = false
        await load(uid: uid)
    }

    // MARK: Points

    /// How many entries earned points today. The counter lives on the profile (`hobbyDay`, `hobbyCount`).
    static func paidToday(_ user: AppUser) -> Int {
        user.hobbyDay == HobbyEntry.dayKey(Date()) ? user.hobbyCount : 0
    }

    /// Points the next entry earns right now: 5 for the first three entries of the day, then 0.
    func pointsForNextEntry(_ user: AppUser) -> Int {
        if pointsPaused || !user.canAct { return 0 } // F10: a restricted account earns no points
        return Self.paidToday(user) < HobbyEntry.paidEntriesPerDay ? HobbyEntry.pointsPerEntry : 0
    }

    /// Said after an entry is saved for a restricted account (F10).
    private static var restrictedNotice: String {
        L.t("تم الحفظ دون نقاط، لأن حسابك مقيّد", "Saved without points, because your account is restricted")
    }

    /// Said when an entry was saved but its points were not.
    private static var noPointsNotice: String {
        L.t("تم حفظ النشاط، لكن تعذّرت إضافة النقاط الآن", "Saved, but the points couldn't be added right now")
    }

    // MARK: Adding and deleting

    /// Saves `item` as a new entry and returns it, or nil if it failed.
    ///
    /// The points are written together with the entry (see `FirestoreService.addHobby`). If Firestore
    /// refuses the points, the entry is saved again without points, so the activity is never lost.
    @discardableResult
    func add(item: Item, date: Date, note: String, session: SessionViewModel) async -> HobbyEntry? {
        if let running = runningSaves[item.id] { return await running.value }
        let save = Task { await self.saveEntry(item: item, date: date, note: note, session: session) }
        runningSaves[item.id] = save
        let entry = await save.value
        runningSaves[item.id] = nil
        return entry
    }

    /// The save itself. `add` makes sure that only one runs for an activity at a time.
    private func saveEntry(item: Item, date: Date, note: String, session: SessionViewModel) async -> HobbyEntry? {
        // The daily counter is sent with the points, and the rules refuse an old one. Another phone
        // may have logged an activity today, so read the profile again before counting.
        if !pointsPaused { await session.refreshUser() }
        guard let user = session.user else { return nil }
        var entry = HobbyEntry(id: UUID().uuidString, title: HobbyEntry.clip(item.title, to: 200), category: item.category,
                               date: min(date, Date()), note: HobbyEntry.clip(note, to: 500))
        entry.itemId = item.id
        let paidToday = Self.paidToday(user)
        entry.points = pointsForNextEntry(user)
        errorMessage = nil
        do {
            try await store.addHobby(entry, uid: user.id, countToday: paidToday + 1)
            if entry.points > 0 {
                // Reload the balance instead of adding to it here. The live profile (F10) already
                // shows the new points, so adding them again would count them twice on screen.
                await session.refreshUser()
                notice = L.t("تم الحفظ، وحصلت على \(entry.points) نقاط", "Saved, you earned \(entry.points) points")
            } else if !user.canAct {
                notice = Self.restrictedNotice
            } else if paidToday >= HobbyEntry.paidEntriesPerDay {
                notice = L.t("تم الحفظ. نفدت نقاط اليوم (3 أنشطة في اليوم)", "Saved. Today's points are used up (3 activities a day)")
            } else {
                notice = Self.noPointsNotice // neither a restriction nor the daily limit: the points are paused
            }
        } catch let refusal where entry.points > 0 {
            // The points were refused. Reload the profile so the counters are right, then keep the
            // activity without points.
            await session.refreshUser()
            // F10: the account was restricted a moment ago. That alone explains the refusal.
            let restricted = session.user?.canAct == false
            // Stop promising points only when the rules refused them although the account may earn
            // and the counter that was sent is still the saved one. Then it is not a one-time problem
            // (another phone logging at the same moment, a lost connection): the updated rules are
            // not deployed yet.
            let counterWasRight = session.user.map { Self.paidToday($0) == paidToday } ?? false
            let rulesRefusePoints = FirestoreService.isPermissionDenied(refusal) && counterWasRight && !restricted
            entry.points = 0
            do {
                try await store.addHobby(entry, uid: user.id)
                if rulesRefusePoints { pointsPaused = true } // only now: the entry itself was accepted
                notice = restricted ? Self.restrictedNotice : Self.noPointsNotice
            } catch {
                errorMessage = error.localizedDescription
                return nil
            }
        } catch {
            errorMessage = error.localizedDescription
            return nil
        }
        entries = (entries + [entry]).sorted { $0.date > $1.date }
        return entry
    }

    /// Deletes an entry. Points already earned stay, and so does today's counter.
    func delete(_ entry: HobbyEntry, uid: String?) async {
        guard let uid else { return }
        notice = nil
        errorMessage = nil
        do {
            try await store.deleteHobby(id: entry.id, uid: uid)
            entries.removeAll { $0.id == entry.id }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: Favourite experience

    /// The entry chosen as "My favourite experience", if any.
    var favourite: HobbyEntry? { entries.first { $0.isFavourite } }

    /// Makes `entry` the favourite with the user's opinion. The previous favourite loses the mark.
    func setFavourite(_ entry: HobbyEntry, note: String, uid: String?) async -> Bool {
        guard let uid else { return false }
        var chosen = entry
        chosen.isFavourite = true
        chosen.favouriteNote = HobbyEntry.clip(note, to: 300)
        return await save(chosen, previousId: favourite?.id, uid: uid)
    }

    /// Removes the favourite mark. The entry stays in the log.
    func removeFavourite(uid: String?) async -> Bool {
        guard let uid, var entry = favourite else { return false }
        entry.isFavourite = false
        entry.favouriteNote = ""
        return await save(entry, previousId: nil, uid: uid)
    }

    /// Writes the favourite change to Firestore, then mirrors it in the list.
    private func save(_ entry: HobbyEntry, previousId: String?, uid: String) async -> Bool {
        notice = nil
        errorMessage = nil
        do {
            try await store.setFavourite(entry, previousId: previousId, uid: uid)
            for index in entries.indices where entries[index].isFavourite {
                entries[index].isFavourite = false
                entries[index].favouriteNote = ""
            }
            if let index = entries.firstIndex(where: { $0.id == entry.id }) { entries[index] = entry }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    // MARK: Timeline and summary

    /// Entries grouped by month, newest month first.
    var months: [(month: Date, entries: [HobbyEntry])] {
        let calendar = Calendar(identifier: .gregorian) // like the month headers, also when the phone uses another calendar
        let groups = Dictionary(grouping: entries) { entry in
            calendar.date(from: calendar.dateComponents([.year, .month], from: entry.date)) ?? entry.date
        }
        return groups.keys.sorted(by: >).map { month in
            (month: month, entries: (groups[month] ?? []).sorted { $0.date > $1.date })
        }
    }

    /// Points earned from the log.
    var pointsEarned: Int { entries.reduce(0) { $0 + $1.points } }

    /// Each category the user tried, with how many entries, most tried first.
    var categoryCounts: [(category: ItemCategory, count: Int)] {
        ItemCategory.allCases
            .map { category in (category: category, count: entries.filter { $0.category == category }.count) }
            .filter { $0.count > 0 }
            .sorted { $0.count > $1.count }
    }

    /// How many different activities were tried. An activity logged twice counts once.
    var distinctActivities: Int { Set(entries.map { $0.itemId ?? $0.title }).count }

    /// Is this catalog item already in the log?
    func contains(itemId: String) -> Bool { entries.contains { $0.itemId == itemId } }
}
