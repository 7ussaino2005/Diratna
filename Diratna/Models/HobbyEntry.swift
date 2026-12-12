// Diratna – F6 · Hobby log entry

import Foundation
import FirebaseFirestore

/// Something the user did and wants to remember (F6). Stored in `users/{uid}/hobbies`.
struct HobbyEntry: Identifiable, Hashable {
    var id: String
    var title: String
    var category: ItemCategory
    var date: Date
    var note: String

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
    }

    /// The fields saved in Firestore.
    var data: [String: Any] {
        ["title": title, "category": category.rawValue, "date": Timestamp(date: date), "note": note]
    }
}
