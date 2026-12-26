// Diratna – F7 · Hobby log entry

import Foundation
import FirebaseFirestore

/// Something the user did and wants to remember (F7). Stored in `users/{uid}/hobbies`.
/// Sprint 4: an entry points at a real activity in the app (`itemId`) and remembers the points
/// it earned, so the log is a timeline of things that exist in Diratna, not free text.
struct HobbyEntry: Identifiable, Hashable {
    /// Points one entry earns, and how many entries a day can earn them. Keep equal to firestore.rules.
    static let pointsPerEntry = 5
    static let paidEntriesPerDay = 3

    var id: String
    var title: String
    var category: ItemCategory
    var date: Date                 // the day the user did it
    var note: String
    var itemId: String? = nil      // the activity in the catalog (nil only for entries from Sprint 3)
    var points: Int = 0            // points earned when it was logged (0 after the daily limit)
    var createdAt: Date = Date()   // when it was logged
    var isFavourite = false        // "My favourite experience": at most one entry has this
    var favouriteNote = ""         // what the user thought of it, shown on the profile card

    /// Creates an entry in the app.
    init(id: String, title: String, category: ItemCategory, date: Date, note: String) {
        self.id = id; self.title = title; self.category = category; self.date = date; self.note = note
    }

    /// Builds an entry from a Firestore document. Returns nil if the title is missing.
    init?(id: String, data d: [String: Any]) {
        guard let title = d["title"] as? String else { return nil }
        self.init(id: id, title: title,
                  category: ItemCategory(rawValue: d["category"] as? String ?? "") ?? .activities,
                  date: (d["date"] as? Timestamp)?.dateValue() ?? Date(),
                  note: d["note"] as? String ?? "")
        itemId = d["itemId"] as? String
        points = d["points"] as? Int ?? 0
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? date
        isFavourite = d["isFavourite"] as? Bool ?? false
        favouriteNote = d["favouriteNote"] as? String ?? ""
    }

    /// The fields saved in Firestore.
    var data: [String: Any] {
        var d: [String: Any] = ["title": title, "category": category.rawValue, "date": Timestamp(date: date),
                                "note": note, "points": points, "createdAt": Timestamp(date: createdAt),
                                "isFavourite": isFavourite, "favouriteNote": favouriteNote]
        if let itemId { d["itemId"] = itemId }
        return d
    }

    /// "2026-12-25": the day used for the three-entries-a-day limit. It is always a Bahrain day,
    /// because firestore.rules build the same key from the server clock (`todayKey`).
    static func dayKey(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "Asia/Bahrain")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    /// Trims the text and cuts it to `limit` units (see `String.cut`), so firestore.rules accept its length.
    static func clip(_ text: String, to limit: Int) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).cut(toSize: limit)
    }
}
