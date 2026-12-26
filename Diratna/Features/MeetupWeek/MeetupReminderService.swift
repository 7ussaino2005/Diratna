// Diratna – F10 · Meetup reminders on this iPhone (Sprint 4)

import Foundation
import UserNotifications

/// Local notifications for meetups. Nothing is sent to a server and Firestore is not used.
enum MeetupReminderService {
    enum ReminderError: Error { case notAllowed, tooLate }

    private static let prefix = "meetup-"

    /// The ids of the meetups that have a reminder waiting.
    static func activeIDs() async -> Set<String> {
        let identifiers = await withCheckedContinuation { (continuation: CheckedContinuation<[String], Never>) in
            UNUserNotificationCenter.current().getPendingNotificationRequests { @Sendable requests in
                continuation.resume(returning: requests.map(\.identifier))
            }
        }
        return Set(identifiers.filter { $0.hasPrefix(prefix) }.map { String($0.dropFirst(prefix.count)) })
    }

    /// Asks for permission the first time, then schedules one reminder. Returns when it will appear.
    static func add(for meetup: UpcomingMeetup) async throws -> Date {
        guard let date = MeetupSchedule.reminderDate(for: meetup, after: Date()) else { throw ReminderError.tooLate }
        let center = UNUserNotificationCenter.current()
        guard try await center.requestAuthorization(options: [.alert, .sound]) else { throw ReminderError.notAllowed }

        let content = UNMutableNotificationContent()
        content.title = meetup.item.title
        content.body = L.t("موعد التجمع: \(when(meetup)). ", "Your meetup: \(when(meetup)). ")
            + (meetup.item.meetPoint.map { L.t("نقطة التجمع: \($0)", "Meeting point: \($0)") } ?? meetup.item.place)
        content.sound = .default

        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        // The same identifier replaces an older reminder, so a meetup never has two.
        try await center.add(UNNotificationRequest(identifier: prefix + meetup.id, content: content,
                                                   trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        return date
    }

    static func remove(id: String) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [prefix + id])
    }

    /// "Sunday 27 December, 9:00 AM", or only the day when the hour is unknown.
    static func when(_ meetup: UpcomingMeetup) -> String {
        meetup.hasTime ? "\(Fmt.fullDay(meetup.date))\(L.t("، ", ", "))\(clockText(meetup.date))" : Fmt.fullDay(meetup.date)
    }

    static func clockText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: L.isArabic ? "ar" : "en")
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}
