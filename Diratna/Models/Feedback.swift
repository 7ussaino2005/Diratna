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

    /// Received until the admin opens it, under review until the admin answers or dismisses it.
    /// The raw values stay the stored ones, so older documents keep decoding.
    enum Status: String {
        case new, review, done, dismissed
        var title: String {
            switch self {
            case .new: L.t("مستلمة", "Received")
            case .review: L.t("قيد المراجعة", "Under review")
            case .done: L.t("تم الحل", "Resolved")
            case .dismissed: L.t("مرفوضة", "Dismissed")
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
    /// When the admin answered or dismissed it; nil while it waits. Shown on the status timeline.
    var repliedAt: Date? = nil
    /// Final polish: a complaint sent from an activity's page names that activity. Nil for other messages.
    var activityId: String? = nil
    var activityTitle: String? = nil

    /// The longest activity name saved with a complaint, in the units firestore.rules count.
    static let maxActivityTitle = 150

    /// The activity's name cut to fit `maxActivityTitle`.
    static func clippedTitle(_ title: String) -> String {
        title.cut(toSize: maxActivityTitle)
    }

    /// The same complaint for database rules that don't know the activity fields yet: the activity's
    /// name moves to the top of the text, so the admin still knows which activity it is about.
    /// Both fields are always cleared, so the second try never repeats a refused write.
    func withActivityInText() -> FeedbackMessage {
        var copy = self
        if let activityTitle, !activityTitle.isEmpty {
            // The marks keep a title in the other language (or ending in a bracket) in its own order.
            copy.message = L.t("النشاط: ", "Activity: ") + "\u{2068}\(activityTitle)\u{2069}" + "\n\n" + message
        }
        copy.activityId = nil
        copy.activityTitle = nil
        return copy
    }

    /// Is the sender a shop or an organizer (not an explorer)?
    var fromOrganizer: Bool { role == UserType.provider.rawValue || role == UserType.host.rawValue }

    /// Splits a message written by the report form into its reason line and the details.
    /// Suggestions, and messages from before the reason list, have no reason line.
    var reasonAndDetails: (reason: String?, details: String) {
        for prefix in ["السبب: ", "Reason: "] where message.hasPrefix(prefix) {
            let rest = message.dropFirst(prefix.count)
            if let gap = rest.range(of: "\n\n") {
                return (String(rest[..<gap.lowerBound]), String(rest[gap.upperBound...]))
            }
            return (String(rest), "")
        }
        return (nil, message)
    }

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
        repliedAt = (d["repliedAt"] as? Timestamp)?.dateValue()
        if let activityId = d["activityId"] as? String, !activityId.isEmpty {
            self.activityId = activityId
            activityTitle = d["activityTitle"] as? String ?? ""
        }
    }
}
