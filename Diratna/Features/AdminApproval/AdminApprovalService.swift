import Foundation
import FirebaseFirestore

// FEATURE 10 – Admin approval
/// Firestore access for listing requests (collection `requests`).
/// Shops create requests; admins approve (the listing is published to `items`) or reject with a reason.
@MainActor
final class AdminApprovalService {
    static let shared = AdminApprovalService()
    private init() {}

    private var db: Firestore { Firestore.firestore() }

    func submitRequest(_ request: ApprovalRequest) async throws {
        try await db.collection("requests").document(request.id).setData(request.data)
    }

    func fetchRequests(ownerId: String? = nil) async throws -> [ApprovalRequest] {
        var query: Query = db.collection("requests")
        if let ownerId { query = query.whereField("ownerId", isEqualTo: ownerId) }
        let snap = try await query.getDocuments()
        return snap.documents.compactMap { ApprovalRequest(id: $0.documentID, data: $0.data()) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    func updateRequest(id: String, status: ApprovalRequest.Status, reason: String? = nil) async throws {
        var data: [String: Any] = ["status": status.rawValue]
        if let reason {
            data["reason"] = reason
        } else {
            data["reason"] = FieldValue.delete()
        }
        try await db.collection("requests").document(id).updateData(data)
    }

    /// Publishes an approved request as a new item in the `items` collection.
    func publish(_ item: Item) async throws {
        try await db.collection("items").document(item.id).setData(item.data)
    }
}
