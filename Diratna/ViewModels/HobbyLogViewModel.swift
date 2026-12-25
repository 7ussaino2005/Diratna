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
    /// True after Firestore refused the points although today's limit was not reached (for example
    /// the updated security rules are not deployed yet). Until the app restarts, entries are saved
    /// without points and the screens stop promising "+5".
    var pointsPaused = false

    private let store = FirestoreService.shared

    // MARK: Loading

    /// Loads the saved entries, newest first.
    func load(uid: String?) async {
        guard let uid else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            entries = try await store.fetchHobbies(uid: uid)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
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
        L.t("انحفظ بدون نقاط، لأن حسابك مقيّد", "Saved without points, because your account is restricted")
    }

    // MARK: Adding and deleting

    /// Saves `item` as a new entry and returns it, or nil if it failed.
    ///
    /// The points are written together with the entry (see `FirestoreService.addHobby`). If Firestore
    /// refuses the points, because today's three were already used on another device or the rules
    /// are not deployed yet, the entry is saved again without points, so the activity is never lost.
    @discardableResult
    func add(item: Item, date: Date, note: String, session: SessionViewModel) async -> HobbyEntry? {
        guard let user = session.user else { return nil }
        var entry = HobbyEntry(id: UUID().uuidString, title: item.title, category: item.category,
                               date: min(date, Date()), note: HobbyEntry.clip(note, to: 500))
        entry.itemId = item.id
        entry.points = pointsForNextEntry(user)
        let paidToday = Self.paidToday(user)
        errorMessage = nil
        do {
            try await store.addHobby(entry, uid: user.id, countToday: paidToday + 1)
            if entry.points > 0 {
                // Reload the balance instead of adding to it here. The live profile (F10) already
                // shows the new points, so adding them again would count them twice on screen.
                await session.refreshUser()
                notice = L.t("انحفظ، وأخذت \(entry.points) نقاط", "Saved, you earned \(entry.points) points")
            } else if !user.canAct {
                notice = Self.restrictedNotice
            } else {
                notice = L.t("انحفظ. نقاط اليوم خلصت (3 نشاطات في اليوم)", "Saved. Today's points are used up (3 activities a day)")
            }
        } catch where entry.points > 0 {
            // The points were refused: today's three were used on another device, the account was
            // restricted a moment ago (F10), or the rules are not deployed yet. Reload the profile so
            // the counters are right, then keep the activity without points.
            await session.refreshUser()
            let restricted = session.user?.canAct == false
            if !restricted, let fresh = session.user, Self.paidToday(fresh) < HobbyEntry.paidEntriesPerDay {
                pointsPaused = true // neither the limit nor a restriction is the reason, so stop promising points
            }
            entry.points = 0
            do {
                try await store.addHobby(entry, uid: user.id, countToday: paidToday)
                notice = restricted ? Self.restrictedNotice
                    : L.t("انحفظ النشاط، بس ما قدرنا نضيف النقاط الحين", "Saved, but the points couldn't be added right now")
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
        let calendar = Calendar.current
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
