import Foundation
import FirebaseFirestore

// FEATURE 9 – XP rewards
/// Firestore access for XP.
///
/// - `users/{uid}.points`         current balance (can be spent)
/// - `users/{uid}.lifetimePoints` everything ever earned (decides the level)
/// - `users/{uid}/xpHistory`      every earn / spend
/// - `users/{uid}/redemptions`    voucher codes
@MainActor
final class XPService {
    static let shared = XPService()
    private init() {}

    private var db: Firestore { Firestore.firestore() }
    private func userRef(_ uid: String) -> DocumentReference { db.collection("users").document(uid) }

    enum XPError: LocalizedError {
        case notEnoughPoints
        var errorDescription: String? { L.t("رصيدك ما يكفي لهالمكافأة", "You don't have enough points for this reward") }
    }

    /// Gives XP for an action and records it in the history (one atomic batch).
    @discardableResult
    func award(_ action: XPAction, to uid: String, note: String = "") async -> Int {
        let points = action.points
        guard points > 0 else { return 0 }
        let transaction = XPTransaction(action: action, points: points, note: note)
        let batch = db.batch()
        batch.updateData(["points": FieldValue.increment(Int64(points)),
                          "lifetimePoints": FieldValue.increment(Int64(points))], forDocument: userRef(uid))
        batch.setData(transaction.data, forDocument: userRef(uid).collection("xpHistory").document(transaction.id))
        do {
            try await batch.commit()
            return points
        } catch {
            return 0
        }
    }

    /// Spends XP on a reward. Checks the balance on the server first.
    func redeem(_ reward: XPReward, uid: String) async throws -> Redemption {
        let snapshot = try await userRef(uid).getDocument()
        let balance = snapshot.data()?["points"] as? Int ?? 0
        guard balance >= reward.cost else { throw XPError.notEnoughPoints }

        let redemption = Redemption(reward: reward)
        let transaction = XPTransaction(action: .redeem, points: -reward.cost, note: reward.title)
        let batch = db.batch()
        batch.updateData(["points": FieldValue.increment(Int64(-reward.cost))], forDocument: userRef(uid))
        batch.setData(redemption.data, forDocument: userRef(uid).collection("redemptions").document(redemption.id))
        batch.setData(transaction.data, forDocument: userRef(uid).collection("xpHistory").document(transaction.id))
        try await batch.commit()
        return redemption
    }

    /// Total XP ever earned (falls back to the current balance for older accounts).
    func lifetimePoints(uid: String) async -> Int {
        let data = try? await userRef(uid).getDocument().data()
        return data?["lifetimePoints"] as? Int ?? data?["points"] as? Int ?? 0
    }

    func history(uid: String) async -> [XPTransaction] {
        let snapshot = try? await userRef(uid).collection("xpHistory")
            .order(by: "createdAt", descending: true).limit(to: 50).getDocuments()
        return snapshot?.documents.compactMap { XPTransaction(id: $0.documentID, data: $0.data()) } ?? []
    }

    func redemptions(uid: String) async -> [Redemption] {
        let snapshot = try? await userRef(uid).collection("redemptions")
            .order(by: "createdAt", descending: true).getDocuments()
        return snapshot?.documents.compactMap { Redemption(id: $0.documentID, data: $0.data()) } ?? []
    }
}
