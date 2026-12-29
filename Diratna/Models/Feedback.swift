// Diratna – Sprint 4 · Complaints & suggestions

import Foundation
import FirebaseFirestore

/// A complaint or a suggestion sent from the app. Stored in `feedback/{id}`.
/// The admin reads every message and replies; the sender only sees their own.
struct FeedbackMessage: Identifiable, Hashable {
    /// Complaint or suggestion.
    enum Kind: String, CaseIterable, Identifiable {
        case complaint, suggestion
        var id: String { rawValue }
        var title: String {
            switch self {
            case .complaint: L.t("شكوى", "Complaint")
            case .suggestion: L.t("اقتراح", "Suggestion")
            }
        }
        var icon: String {
            switch self {
            case .complaint: "exclamationmark.bubble"
            case .suggestion: "lightbulb"
            }
        }
    }

    /// New until the admin replies.
    enum Status: String {
        case new, done
        var title: String {
            switch self {
            case .new: L.t("جديدة", "New")
            case .done: L.t("تم الرد", "Answered")
            }
        }
    }

    var id: String
    var userId: String
    var name: String
    var role: String          // the sender's role: user, provider or host
    var kind: Kind
    var message: String
    var status: Status = .new
    var reply: String = ""
    var createdAt: Date = Date()

    /// Is the sender a shop or an organizer (not an explorer)?
    var fromOrganizer: Bool { role == UserType.provider.rawValue || role == UserType.host.rawValue }

    /// Creates the value in the app.
    init(id: String, userId: String, name: String, role: String, kind: Kind, message: String) {
        self.id = id; self.userId = userId; self.name = name; self.role = role; self.kind = kind; self.message = message
    }

    /// Builds the value from a Firestore document. Returns nil if a required field is missing.
    init?(id: String, data d: [String: Any]) {
        guard let userId = d["userId"] as? String,
              let kind = Kind(rawValue: d["kind"] as? String ?? "") else { return nil }
        self.init(id: id, userId: userId, name: d["name"] as? String ?? "", role: d["role"] as? String ?? "",
                  kind: kind, message: d["message"] as? String ?? "")
        status = Status(rawValue: d["status"] as? String ?? "") ?? .new
        reply = d["reply"] as? String ?? ""
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }
}
