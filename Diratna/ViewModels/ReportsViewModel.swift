// Diratna – Final polish · Reporting an activity, and the admin's review of reports

import Foundation
import Observation

/// The "Report this activity" sheet: the reason, the explanation and sending.
@MainActor
@Observable
final class ReportActivityViewModel {
    var reason: ActivityReport.Reason?
    var details = ""
    var isSending = false
    var errorMessage: String?
    /// True once the report is saved: the sheet shows the thank-you message.
    var sent = false

    private let service = ReportService.shared

    var trimmedDetails: String { details.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Characters as the database counts them (an Arabic letter with a mark counts as two).
    var detailsLength: Int { trimmedDetails.unicodeScalars.count }
    var detailsTooLong: Bool { detailsLength > ActivityReport.maxDetails }
    /// "Other" needs at least 10 characters of explanation, counted the same way as the counter on screen.
    var needsMoreDetails: Bool { reason == .other && detailsLength < ActivityReport.minOtherDetails }

    var canSend: Bool { reason != nil && !needsMoreDetails && !detailsTooLong && !isSending }

    /// Saves the report. Returns true when it was sent.
    func send(about item: Item, from user: AppUser) async -> Bool {
        guard let reason, canSend else { return false }
        isSending = true
        errorMessage = nil
        defer { isSending = false }
        let report = ActivityReport(activityId: item.id, activityTitle: ActivityReport.clippedTitle(item.title),
                                    providerId: item.ownerId ?? "",
                                    reporterUserId: user.id, reason: reason, details: trimmedDetails)
        do {
            try await service.send(report)
            Self.remember(item.id, uid: user.id)
            sent = true
            return true
        } catch {
            // The database refuses a second report from the same person about the same activity.
            errorMessage = FirestoreService.isPermissionDenied(error)
                ? L.t("تعذّر إرسال البلاغ. إن كنت أبلغت عن هذا النشاط من قبل، فبلاغك لدى فريق ديرتنا وهو قيد المراجعة.",
                      "The report couldn't be sent. If you already reported this activity, the Diratna team has your report and is reviewing it.")
                : error.localizedDescription
            return false
        }
    }

    // MARK: Reports sent from this phone

    private static func key(_ uid: String) -> String { "reportedActivities." + uid }

    /// Has this person already reported the activity from this phone? Used to show the flag as sent.
    static func hasReported(_ itemId: String, uid: String?) -> Bool {
        guard let uid else { return false }
        return (UserDefaults.standard.stringArray(forKey: key(uid)) ?? []).contains(itemId)
    }

    static func remember(_ itemId: String, uid: String) {
        var ids = UserDefaults.standard.stringArray(forKey: key(uid)) ?? []
        guard !ids.contains(itemId) else { return }
        ids.append(itemId)
        UserDefaults.standard.set(ids, forKey: key(uid))
    }
}

/// The admin's list of reports: filter by status, open one, decide it and apply a penalty.
@MainActor
@Observable
final class AdminReportsViewModel {
    var reports: [ActivityReport] = []
    var isLoading = false
    var errorMessage: String?
    /// Show only this status. Nil shows every report.
    var filter: ActivityReport.Status? = .pending

    private let service = ReportService.shared

    func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            reports = try await service.allReports()
            errorMessage = nil
        } catch {
            errorMessage = FirestoreService.isPermissionDenied(error)
                ? L.t("رفضت قاعدة البيانات الطلب. ربما لم تُحدَّث قواعدها بعد.",
                      "The database refused this request. Its rules may not be updated yet.")
                : error.localizedDescription
        }
    }

    var shown: [ActivityReport] {
        guard let filter else { return reports }
        return reports.filter { $0.status == filter }
    }

    func count(_ status: ActivityReport.Status?) -> Int {
        guard let status else { return reports.count }
        return reports.filter { $0.status == status }.count
    }

    func report(id: String) -> ActivityReport? { reports.first { $0.id == id } }

    /// Earlier penalties against the same organizer (or the same listing when it has no organizer
    /// account), not counting this report. This is what the penalty policy counts.
    /// For a report decided before, only penalties decided before it count.
    func earlierPenalties(for report: ActivityReport) -> [ActivityReport] {
        let cutOff = report.reviewedAt ?? .distantFuture
        return reports.filter { other in
            guard other.id != report.id, other.status == .actionTaken, other.penalty != .none,
                  (other.reviewedAt ?? .distantPast) < cutOff else { return false }
            return report.providerId.isEmpty
                ? other.activityId == report.activityId
                : other.providerId == report.providerId
        }
    }

    /// The penalty policy in the terms of use: 1st violation a warning, 2nd a temporary suspension,
    /// 3rd the listing is removed. A serious case can go straight to removal; the admin decides that.
    func recommendedPenalty(for report: ActivityReport) -> ActivityReport.Penalty {
        switch earlierPenalties(for: report).count {
        case 0: .warning
        case 1: .suspension
        default: .removal
        }
    }

    /// Saves the decision and applies the penalty. Returns true when it was saved.
    func decide(_ report: ActivityReport, status: ActivityReport.Status, penalty: ActivityReport.Penalty,
                by admin: AppUser?) async -> Bool {
        guard let admin, admin.isAdmin else { return false }
        errorMessage = nil
        do {
            try await service.decide(report, status: status, penalty: penalty, by: admin.id)
            await load()
            return true
        } catch {
            errorMessage = FirestoreService.isPermissionDenied(error)
                ? L.t("رفضت قاعدة البيانات الطلب. ربما لم تُحدَّث قواعدها بعد.",
                      "The database refused this request. Its rules may not be updated yet.")
                : error.localizedDescription
            return false
        }
    }
}
