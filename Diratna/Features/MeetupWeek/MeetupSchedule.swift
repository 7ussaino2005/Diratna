// Diratna – F10 · Meetup schedule: when each weekly meetup happens next (Sprint 4)

import Foundation

/// One meetup and the next time it happens.
struct UpcomingMeetup: Identifiable {
    let item: Item
    /// The next date. It includes the hour when `hasTime` is true, otherwise it is the start of the day.
    let date: Date
    let hasTime: Bool

    var id: String { item.id }
    var day: Date { Calendar.current.startOfDay(for: date) }
}

/// Works out dates only. It reads nothing from Firestore, so it is easy to follow and test.
enum MeetupSchedule {
    /// Reads the hour from the time text: "Every Sunday 9:00 AM" gives 9 and 0. Nil if there is no hour in it.
    /// Hosts type this text themselves, so "٥:٠٠ م" (Arabic digits, ص and م) works too.
    static func clock(in text: String) -> (hour: Int, minute: Int)? {
        var latin = ""
        for letter in text {
            if let digit = letter.wholeNumberValue { latin += "\(digit)" } else { latin.append(letter) }
        }
        latin = latin.replacingOccurrences(of: "ص", with: "AM").replacingOccurrences(of: "م", with: "PM").uppercased()
        guard let match = latin.firstMatch(of: #/(\d{1,2})(?::(\d{2}))?\s*(AM|PM)/#),
              let hour = Int(match.1), (1...12).contains(hour) else { return nil }
        let minute = match.2.flatMap { Int($0) } ?? 0
        guard (0...59).contains(minute) else { return nil }
        return (hour % 12 + (match.3 == "PM" ? 12 : 0), minute)
    }

    /// The next time this meetup happens after `now`. A meetup that already started today moves
    /// to next week, and one with a first day in the future waits for that day.
    static func next(_ item: Item, after now: Date) -> UpcomingMeetup? {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        let first = max(today, calendar.startOfDay(for: item.start ?? now))
        let startTime = clock(in: item.timeEN)
        // Eight days are enough: if today's meetup has started, the next one is seven days later.
        for offset in 0...7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: first) else { continue }
            guard item.weekdays.isEmpty || item.weekdays.contains(calendar.component(.weekday, from: day)) else { continue }
            guard let startTime else { return UpcomingMeetup(item: item, date: day, hasTime: false) }
            if let date = calendar.date(bySettingHour: startTime.hour, minute: startTime.minute, second: 0, of: day), date > now {
                return UpcomingMeetup(item: item, date: date, hasTime: true)
            }
        }
        return nil
    }

    /// When to remind the user: 8 PM the evening before, or two hours before if that evening has passed.
    /// Nil when the meetup is too close (or its hour is unknown and the evening has passed).
    static func reminderDate(for meetup: UpcomingMeetup, after now: Date) -> Date? {
        let calendar = Calendar.current
        if let dayBefore = calendar.date(byAdding: .day, value: -1, to: meetup.day),
           let evening = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: dayBefore), evening > now {
            return evening
        }
        guard meetup.hasTime else { return nil }
        let twoHoursBefore = meetup.date.addingTimeInterval(-2 * 60 * 60)
        return twoHoursBefore > now ? twoHoursBefore : nil
    }
}
