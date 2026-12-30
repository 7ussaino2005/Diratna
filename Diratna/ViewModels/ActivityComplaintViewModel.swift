// Diratna – Final polish · A complaint about one activity, sent from its page

import Foundation
import Observation

/// The "Send a complaint" sheet on an activity's page: the text, sending, and the thank-you message.
/// The complaint is a normal message in "Complaints & suggestions", so the admin answers it with the
/// other messages and the sender reads the reply in their profile.
@MainActor
@Observable
final class ActivityComplaintViewModel {
    /// Why the person is complaining. With a named reason the details are optional;
    /// with "Other" they are required, so the admin always has something to act on.
    enum Reason: String, CaseIterable, Identifiable {
        case misleading, unsafe, inappropriate, scam, wrongInfo, other
        var id: String { rawValue }
        var title: String {
            switch self {
            case .misleading: L.t("معلومات مضللة", "Misleading information")
            case .unsafe: L.t("نشاط غير آمن", "Unsafe activity")
            case .inappropriate: L.t("محتوى غير لائق", "Inappropriate content")
            case .scam: L.t("احتيال أو نصب", "Scam or fraud")
            case .wrongInfo: L.t("سعر أو موقع خاطئ", "Wrong price or location")
            case .other: L.t("سبب آخر", "Other")
            }
        }
        var icon: String {
            switch self {
            case .misleading: "exclamationmark.bubble"
            case .unsafe: "exclamationmark.shield"
            case .inappropriate: "hand.raised"
            case .scam: "creditcard.trianglebadge.exclamationmark"
            case .wrongInfo: "tag.slash"
            case .other: "ellipsis.circle"
            }
        }
    }

    /// The chosen reason; sending needs one.
    var reason: Reason?
    var text = ""
    var isSending = false
    var errorMessage: String?
    /// True once the complaint is saved: the sheet shows the thank-you message.
    var sent = false

    /// The same lower limit as the other complaints (firestore.rules).
    static let minLength = 10
    /// The brief's cap for the details field. With the reason line and the activity's name (see
    /// `deliver`) the whole message stays far under the database's 1000.
    static let maxLength = 500

    private let service = ExtrasService.shared

    var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Characters as the database counts them (an emoji or a letter with a mark counts as two).
    var length: Int { trimmed.utf16.count }
    var tooLong: Bool { length > Self.maxLength }
    var canSend: Bool {
        reason != nil && !tooLong && !isSending
            && (reason != .other || length >= Self.minLength)
    }

    /// Saves the complaint with the activity's id and name. The reason opens the message text,
    /// so it reaches the admin whichever database rules are live.
    func send(about item: Item, from user: AppUser) async {
        guard let reason, canSend else { return }
        isSending = true
        errorMessage = nil
        defer { isSending = false }
        var body = L.t("السبب: ", "Reason: ") + reason.title
        if !trimmed.isEmpty { body += "\n\n" + trimmed }
        var message = FeedbackMessage(id: UUID().uuidString, userId: user.id, name: user.fullName,
                                      role: user.type.rawValue, kind: .complaint, message: body)
        message.activityId = item.id
        message.activityTitle = FeedbackMessage.clippedTitle(item.title)
        do {
            try await deliver(message)
            text = ""
            sent = true
        } catch {
            errorMessage = FirestoreService.isUnavailable(error)
                ? L.t("لا يوجد اتصال بالإنترنت. تحقّق من الاتصال ثم حاول مرة أخرى.",
                      "No internet connection. Check your connection and try again.")
                : L.t("تعذّر إرسال البلاغ. حاول مرة أخرى، أو تواصل مع دعم ديرتنا.",
                      "The report couldn't be sent. Try again, or contact Diratna support.")
        }
    }

    /// Database rules from before this change accept only the general fields of a message. When they
    /// refuse the activity fields, the complaint is sent again with the activity's name in the text.
    private func deliver(_ message: FeedbackMessage) async throws {
        do {
            try await service.send(message)
        } catch {
            guard FirestoreService.isPermissionDenied(error) else { throw error }
            try await service.send(message.withActivityInText())
        }
    }
}
