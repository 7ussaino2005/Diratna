// Diratna – Final polish · Confidential reports in Firestore

import Foundation
import FirebaseFirestore

/// Saves reports in `reports/{id}`, lets admins read and decide them, and applies the penalty
/// to the listing (`items/{id}`). The matching rules are the `reports` block in firestore.rules.
@MainActor
final class ReportService {
    static let shared = ReportService()
    private init() {}

    private var db: Firestore { Firestore.firestore() }

    /// Sends a new report. It starts as "pending". A second report from the same person about the
    /// same activity is refused by the database (people cannot change a report).
    func send(_ report: ActivityReport) async throws {
        try await db.collection("reports").document(report.id).setData(report.newData)
    }

    /// Admin only: every report, newest first.
    func allReports() async throws -> [ActivityReport] {
        let snap = try await db.collection("reports").getDocuments()
        return snap.documents.compactMap { ActivityReport(id: $0.documentID, data: $0.data()) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    /// Admin only: saves the decision and, in the same write, applies the penalty to the listing:
    /// a suspension hides it until `suspendedUntil`, a removal hides it (`hidden`), a warning is
    /// only recorded on the report. A listing that no longer exists only gets the decision saved.
    /// Returns the end of the suspension, if there is one.
    @discardableResult
    func decide(_ report: ActivityReport, status: ActivityReport.Status, penalty: ActivityReport.Penalty,
                by uid: String) async throws -> Date? {
        let penalty = status == .actionTaken ? penalty : .none
        let itemRef = db.collection("items").document(report.activityId)
        let listingExists = try await itemRef.getDocument().exists
        let batch = db.batch()
        batch.updateData([
            "status": status.rawValue, "penalty": penalty.rawValue,
            "reviewedBy": uid, "reviewedAt": FieldValue.serverTimestamp(),
        ], forDocument: db.collection("reports").document(report.id))
        var until: Date?
        if listingExists {
            switch penalty {
            case .suspension:
                let end = Calendar.current.date(byAdding: .day, value: ActivityReport.suspensionDays, to: Date()) ?? Date()
                batch.updateData(["suspendedUntil": Timestamp(date: end)], forDocument: itemRef)
                until = end
            case .removal:
                batch.updateData(["hidden": true], forDocument: itemRef)
            case .none, .warning:
                break
            }
        }
        try await batch.commit()
        return until
    }

    /// Admin ("Load demo data"): adds the sample reports that are not there yet. Reports already
    /// saved, and the admin's decisions on them, are kept. Returns how many were added.
    @discardableResult
    func uploadSamples(_ samples: [ActivityReport]) async throws -> Int {
        let existing = Set(try await db.collection("reports").getDocuments().documents.map(\.documentID))
        let missing = samples.filter { !existing.contains($0.id) }
        guard !missing.isEmpty else { return 0 }
        let batch = db.batch()
        for report in missing {
            batch.setData(report.sampleData, forDocument: db.collection("reports").document(report.id))
        }
        try await batch.commit()
        return missing.count
    }
}
