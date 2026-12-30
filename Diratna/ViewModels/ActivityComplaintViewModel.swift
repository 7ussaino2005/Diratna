// Diratna – Final polish · A complaint about one activity, sent from its page

import Foundation
import Observation

/// The "Send a complaint" sheet on an activity's page: the text, sending, and the thank-you message.
/// The complaint is a normal message in "Complaints & suggestions", so the admin answers it with the
/// other messages and the sender reads the reply in their profile.
@MainActor
@Observable
final class ActivityComplaintViewModel {
    var text = ""
    var isSending = false
    var errorMessage: String?
    /// True once the complaint is saved: the sheet shows the thank-you message.
    var sent = false

    /// The same lower limit as the other complaints (firestore.rules).
    static let minLength = 10
    /// Leaves room for the activity's name when it has to go in the text (see `deliver`),
    /// so the whole message stays under the database's 1000.
    static let maxLength = 800

    private let service = ExtrasService.shared

    var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// Characters as the database counts them (an emoji or a letter with a mark counts as two).
    var length: Int { trimmed.utf16.count }
    var tooLong: Bool { length > Self.maxLength }
    var canSend: Bool { length >= Self.minLength && !tooLong && !isSending }

    /// Saves the complaint with the activity's id and name.
    func send(about item: Item, from user: AppUser) async {
        guard canSend else { return }
        isSending = true
        errorMessage = nil
        defer { isSending = false }
        var message = FeedbackMessage(id: UUID().uuidString, userId: user.id, name: user.fullName,
                                      role: user.type.rawValue, kind: .complaint, message: trimmed)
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
                : L.t("تعذّر إرسال الشكوى. حاول مرة أخرى، أو تواصل مع دعم ديرتنا.",
                      "The complaint couldn't be sent. Try again, or contact Diratna support.")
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
