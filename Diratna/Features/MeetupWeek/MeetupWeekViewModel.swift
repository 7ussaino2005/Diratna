// Diratna – F10 · Meetup week logic (Sprint 4)

import Foundation
import Observation

/// Filters of the "Meetups this week" screen, and the reminders the user turned on.
@MainActor
@Observable
final class MeetupWeekViewModel {
    /// Nil shows every group.
    var group: MeetupGroup?
    /// Nil shows the whole week.
    var selectedDay: Date?
    /// Hide the meetups that are full.
    var onlyWithSeats = false

    private(set) var reminderIDs: Set<String> = []
    /// Said in an alert after the user taps the bell.
    var message: String?
    /// The user refused notifications before, so the alert offers the Settings app.
    private(set) var needsSettings = false

    /// Today and the six days after it.
    var week: [Date] {
        let today = Calendar.current.startOfDay(for: Date())
        return (0..<7).compactMap { Calendar.current.date(byAdding: .day, value: $0, to: today) }
    }

    /// Every meetup that passes the group and seats filters, soonest first.
    private func matching(_ items: [Item]) -> [UpcomingMeetup] {
        let now = Date()
        return items
            .filter { $0.category == .gatherings && !$0.hasEnded }
            .filter { group == nil || $0.groupEN == group?.en }
            .filter { !onlyWithSeats || !$0.isFull }
            .compactMap { MeetupSchedule.next($0, after: now) }
            .sorted { $0.date < $1.date }
    }

    /// How many meetups are on this day, for the dots under the days.
    func count(on day: Date, in items: [Item]) -> Int { matching(items).filter { $0.day == day }.count }

    /// The meetups to show, one group per day.
    func days(in items: [Item]) -> [(day: Date, meetups: [UpcomingMeetup])] {
        let shown = matching(items).filter { selectedDay == nil || $0.day == selectedDay }
        return Dictionary(grouping: shown, by: \.day)
            .map { (day: $0.key, meetups: $0.value) }
            .sorted { $0.day < $1.day }
    }

    // MARK: Reminders

    func loadReminders() async { reminderIDs = await MeetupReminderService.activeIDs() }

    /// Turns the reminder of one meetup on or off.
    func toggleReminder(for meetup: UpcomingMeetup) async {
        needsSettings = false
        if reminderIDs.contains(meetup.id) {
            MeetupReminderService.remove(id: meetup.id)
            reminderIDs.remove(meetup.id)
            return
        }
        do {
            let date = try await MeetupReminderService.add(for: meetup)
            reminderIDs.insert(meetup.id)
            let time = MeetupReminderService.clockText(date)
            message = L.t("سنذكّرك يوم \(Fmt.fullDay(date)) الساعة \(time)", "We'll remind you on \(Fmt.fullDay(date)) at \(time)")
        } catch MeetupReminderService.ReminderError.tooLate {
            message = L.t("موعد التجمع قريب جداً، ولا يتسع الوقت لتذكيرك", "This meetup is too soon for a reminder")
        } catch MeetupReminderService.ReminderError.notAllowed {
            needsSettings = true
            message = L.t("الإشعارات معطّلة. فعّلها من الإعدادات.", "Notifications are off. Turn them on in Settings.")
        } catch {
            message = error.localizedDescription
        }
    }
}
