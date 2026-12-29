// Diratna – Final polish · Confidential reports about an activity

import Foundation
import SwiftUI
import FirebaseFirestore

/// A report someone sent about an activity. Stored in `reports/{id}`.
/// It is confidential: only admins can read reports (firestore.rules), so the organizer and
/// other users never see who reported what.
/// The id is "<activityId>_<reporter uid>", so each person can report an activity once.
struct ActivityReport: Identifiable, Hashable {
    /// Why the activity was reported. "Other" needs a written explanation.
    enum Reason: String, CaseIterable, Identifiable {
        case misleading, unsafe, inappropriate, scam, wrongInfo, other
        var id: String { rawValue }
        var title: String {
            switch self {
            case .misleading: L.t("معلومات مضللة", "Misleading information")
            case .unsafe: L.t("نشاط غير آمن", "Unsafe activity")
            case .inappropriate: L.t("محتوى غير لائق", "Inappropriate content")
            case .scam: L.t("احتيال أو نصب", "Scam or fraud")
            case .wrongInfo: L.t("سعر أو موقع غير صحيح", "Wrong price or location")
            case .other: L.t("سبب آخر", "Other")
            }
        }
        var icon: String {
            switch self {
            case .misleading: "exclamationmark.bubble"
            case .unsafe: "exclamationmark.triangle"
            case .inappropriate: "eye.slash"
            case .scam: "creditcard.trianglebadge.exclamationmark"
            case .wrongInfo: "mappin.slash"
            case .other: "ellipsis.bubble"
            }
        }
        /// Scams and unsafe activities can be treated as serious at the first violation.
        var isSerious: Bool { self == .scam || self == .unsafe }
    }

    /// Where the report is in the admin's review.
    enum Status: String, CaseIterable, Identifiable {
        case pending, reviewed, actionTaken, dismissed
        var id: String { rawValue }
        var title: String {
            switch self {
            case .pending: L.t("قيد المراجعة", "Pending")
            case .reviewed: L.t("تمت المراجعة", "Reviewed")
            case .actionTaken: L.t("اتُّخذ إجراء", "Action taken")
            case .dismissed: L.t("مرفوض", "Dismissed")
            }
        }
        var icon: String {
            switch self {
            case .pending: "hourglass"
            case .reviewed: "checkmark.circle.fill"
            case .actionTaken: "hammer.fill"
            case .dismissed: "xmark.circle.fill"
            }
        }
        /// Text colour (readable in light and dark mode) and the fill behind it.
        var colors: (text: Color, fill: Color) {
            switch self {
            case .pending: (Theme.goldText, Theme.gold)
            case .reviewed: (Theme.tealText, Theme.teal)
            case .actionTaken: (Theme.dangerText, Theme.danger)
            case .dismissed: (Theme.muted, Theme.muted)
            }
        }
    }

    /// The measure taken against the listing. Kept equal to the penalty policy in the terms of use.
    enum Penalty: String, CaseIterable, Identifiable {
        case none, warning, suspension, removal
        var id: String { rawValue }
        var title: String {
            switch self {
            case .none: L.t("بلا إجراء", "No action")
            case .warning: L.t("إنذار", "Warning")
            case .suspension: L.t("إيقاف مؤقت للإعلان", "Temporary suspension")
            case .removal: L.t("حذف الإعلان", "Listing removal")
            }
        }
        var icon: String {
            switch self {
            case .none: "minus.circle"
            case .warning: "exclamationmark.circle.fill"
            case .suspension: "pause.circle.fill"
            case .removal: "trash.circle.fill"
            }
        }
        /// What the penalty does, shown under the choice.
        var explanation: String {
            switch self {
            case .none: ""
            case .warning:
                L.t("يُسجَّل الإنذار في هذا البلاغ ويُحتسب عند العقوبة التالية، ويبقى الإعلان ظاهراً للزوار.",
                    "The warning is recorded on this report and counts toward the next penalty. The listing stays visible to visitors.")
            case .suspension:
                L.t("يختفي الإعلان عن الزوار مدة \(L.arabicCount(ActivityReport.suspensionDays, one: "يوم", two: "يومين", few: "أيام", many: "يوماً"))، ثم يعود تلقائياً.",
                    "The listing is hidden from visitors for \(ActivityReport.suspensionDays) days, then comes back by itself.")
            case .removal:
                L.t("يُخفى الإعلان عن الزوار إلى أن تعيد الإدارة إظهاره، وتبقى الحجوزات السابقة.",
                    "The listing is hidden from visitors until an admin shows it again. Earlier bookings stay.")
            }
        }
    }

    /// How long a temporary suspension lasts.
    static let suspensionDays = 7
    /// Longest explanation, in characters.
    static let maxDetails = 500
    /// Shortest explanation when the reason is "Other".
    static let minOtherDetails = 10
    /// Longest activity title saved with a report (firestore.rules allow 200).
    static let maxTitle = 200

    /// The activity title cut to what the database accepts, so a very long title can still be reported.
    /// Cut by `cut(toSize:)`, which counts the way firestore.rules `size()` does (an emoji counts as two).
    static func clippedTitle(_ title: String) -> String {
        title.cut(toSize: maxTitle)
    }

    var id: String                 // also saved as `reportId`
    var activityId: String
    var activityTitle: String
    var providerId: String         // the organizer's account, "" for a listing without one (demo data)
    var reporterUserId: String
    var reason: Reason
    var details: String
    var status: Status = .pending
    var penalty: Penalty = .none
    var reviewedBy: String? = nil
    var reviewedAt: Date? = nil
    var createdAt: Date = Date()
    var isSample: Bool = false

    /// The id that keeps one report per person per activity.
    static func id(activityId: String, reporterId: String) -> String { activityId + "_" + reporterId }

    /// A new report from the app.
    init(activityId: String, activityTitle: String, providerId: String, reporterUserId: String,
         reason: Reason, details: String) {
        self.id = Self.id(activityId: activityId, reporterId: reporterUserId)
        self.activityId = activityId
        self.activityTitle = activityTitle
        self.providerId = providerId
        self.reporterUserId = reporterUserId
        self.reason = reason
        self.details = details
    }

    /// Builds the value from a Firestore document. Returns nil if a required field is missing.
    init?(id: String, data d: [String: Any]) {
        guard let activityId = d["activityId"] as? String,
              let reporter = d["reporterUserId"] as? String,
              let reason = Reason(rawValue: d["reason"] as? String ?? "") else { return nil }
        self.init(activityId: activityId, activityTitle: d["activityTitle"] as? String ?? "",
                  providerId: d["providerId"] as? String ?? "", reporterUserId: reporter,
                  reason: reason, details: d["details"] as? String ?? "")
        self.id = id
        status = Status(rawValue: d["status"] as? String ?? "") ?? .pending
        penalty = Penalty(rawValue: d["penalty"] as? String ?? "") ?? .none
        reviewedBy = d["reviewedBy"] as? String
        reviewedAt = (d["reviewedAt"] as? Timestamp)?.dateValue()
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        isSample = d["isSample"] as? Bool ?? false
    }

    /// The fields a new report is saved with. Keep equal to `ownReport()` in firestore.rules.
    var newData: [String: Any] {
        ["reportId": id, "activityId": activityId, "activityTitle": activityTitle, "providerId": providerId,
         "reporterUserId": reporterUserId, "reason": reason.rawValue, "details": details,
         "status": Status.pending.rawValue, "createdAt": FieldValue.serverTimestamp()]
    }

    /// A demo report as "Load demo data" saves it, with its date and decision. Keep equal to `sampleReport()`.
    var sampleData: [String: Any] {
        var d: [String: Any] = [
            "reportId": id, "activityId": activityId, "activityTitle": activityTitle, "providerId": providerId,
            "reporterUserId": reporterUserId, "reason": reason.rawValue, "details": details,
            "status": status.rawValue, "penalty": penalty.rawValue,
            "createdAt": Timestamp(date: createdAt), "isSample": true,
        ]
        if let reviewedBy { d["reviewedBy"] = reviewedBy }
        if let reviewedAt { d["reviewedAt"] = Timestamp(date: reviewedAt) }
        return d
    }
}
