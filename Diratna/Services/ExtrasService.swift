// Diratna – Sprint 4 · Terms of use and complaints & suggestions in Firestore

import Foundation
import FirebaseFirestore

/// Reads and writes the editable terms (`settings/terms`) and the messages in `feedback/{id}`.
/// The matching rules are at the end of firestore.rules.
@MainActor
final class ExtrasService {
    static let shared = ExtrasService()
    private init() {}

    private var db: Firestore { Firestore.firestore() }

    // MARK: Terms of use

    /// The terms the admin saved, as (Arabic, English), or nil when none are saved yet.
    func fetchTerms() async throws -> (ar: String, en: String)? {
        let snap = try await db.collection("settings").document("terms").getDocument()
        guard let d = snap.data(), let ar = d["ar"] as? String, let en = d["en"] as? String,
              !ar.isEmpty, !en.isEmpty else { return nil }
        return (ar, en)
    }

    /// Admin only: saves new terms. Everyone sees them on the terms page.
    func saveTerms(ar: String, en: String, by uid: String) async throws {
        try await db.collection("settings").document("terms").setData([
            "ar": ar, "en": en, "updatedBy": uid, "updatedAt": FieldValue.serverTimestamp()
        ])
    }

    /// Admin only: removes the saved terms, so the app shows the original text again.
    func resetTerms() async throws {
        try await db.collection("settings").document("terms").delete()
    }

    // MARK: Complaints & suggestions

    /// Sends a new message. It starts as "new" with no reply.
    /// Final polish: a complaint about an activity also saves the activity's id and name.
    func send(_ message: FeedbackMessage) async throws {
        var data: [String: Any] = [
            "userId": message.userId, "name": message.name, "role": message.role,
            "kind": message.kind.rawValue, "message": message.message,
            "status": FeedbackMessage.Status.new.rawValue, "reply": "",
            "createdAt": FieldValue.serverTimestamp()
        ]
        if let activityId = message.activityId {
            data["activityId"] = activityId
            data["activityTitle"] = message.activityTitle ?? ""
        }
        try await db.collection("feedback").document(message.id).setData(data)
    }

    /// The messages this user sent, newest first.
    func myMessages(uid: String) async throws -> [FeedbackMessage] {
        let snap = try await db.collection("feedback").whereField("userId", isEqualTo: uid).getDocuments()
        return snap.documents.compactMap { FeedbackMessage(id: $0.documentID, data: $0.data()) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    /// Admin only: every message, newest first.
    func allMessages() async throws -> [FeedbackMessage] {
        let snap = try await db.collection("feedback").getDocuments()
        return snap.documents.compactMap { FeedbackMessage(id: $0.documentID, data: $0.data()) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    /// Admin only: saves the reply and marks the message as answered.
    func reply(to id: String, text: String, by uid: String) async throws {
        try await db.collection("feedback").document(id).updateData([
            "reply": text, "status": FeedbackMessage.Status.done.rawValue,
            "repliedBy": uid, "repliedAt": FieldValue.serverTimestamp()
        ])
    }

    /// Admin only: marks a new message as being looked at, so the sender sees movement.
    func markUnderReview(_ id: String) async throws {
        try await db.collection("feedback").document(id).updateData([
            "status": FeedbackMessage.Status.review.rawValue
        ])
    }

    /// Admin only: closes a complaint without action. A reply written before dismissing goes with it,
    /// so the sender can read why.
    func dismiss(_ id: String, by uid: String, reply: String) async throws {
        var fields: [String: Any] = ["status": FeedbackMessage.Status.dismissed.rawValue,
                                     "repliedBy": uid, "repliedAt": FieldValue.serverTimestamp()]
        if !reply.isEmpty { fields["reply"] = reply }
        try await db.collection("feedback").document(id).updateData(fields)
    }
}
