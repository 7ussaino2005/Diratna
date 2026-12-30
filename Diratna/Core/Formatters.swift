// Diratna – Dates, times and prices as text

import Foundation

/// Shared helpers for dates and prices.
enum Fmt {
    /// Date formatters are slow to make, and lists format many dates while they scroll,
    /// so each format is made once per language and kept.
    private static var formatters: [String: DateFormatter] = [:]
    private static var relativeFormatters: [String: RelativeDateTimeFormatter] = [:]

    private static var language: String { L.isArabic ? "ar" : "en" }

    private static func formatter(_ format: String) -> DateFormatter {
        let key = language + "|" + format
        if let made = formatters[key] { return made }
        let f = DateFormatter()
        f.locale = Locale(identifier: language)
        f.dateFormat = format
        formatters[key] = f
        return f
    }

    /// "BD 5", "Free" or a note such as "Ticketed".
    static func price(_ value: Double, note: String? = nil) -> String {
        if let note, !note.isEmpty { return note }
        if value == 0 { return L.t("مجاني", "Free") }
        let number = value.truncatingRemainder(dividingBy: 1) == 0 ? String(format: "%.0f", value) : String(format: "%.2f", value)
        return L.t("\(number) د.ب", "BD \(number)")
    }

    /// Sprint 4: an amount of money for income and payments, such as "BD 12", "BD 2.50" or "BD 3.125".
    /// Unlike `price`, 0 reads "BD 0", and fils (3 decimals) are kept so an audit sees the exact amount.
    static func money(_ amount: Double) -> String {
        // Rounded to fils first, so a sum such as 0.7 + 0.1 + 0.2 (0.9999…) reads "BD 1", not "BD 1.00".
        let value = (amount * 1000).rounded() / 1000
        let number: String
        if value.truncatingRemainder(dividingBy: 1) == 0 {
            number = String(format: "%.0f", value)
        } else if abs(value * 100 - (value * 100).rounded()) < 0.0001 {
            number = String(format: "%.2f", value)
        } else {
            number = String(format: "%.3f", value)
        }
        return L.t("\(number) د.ب", "BD \(number)")
    }

    /// "4:00 PM" in the current language.
    static func hour(_ hour: Int) -> String {
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        return formatter("h:mm a").string(from: date)
    }

    /// Reads a typed price. Accepts Arabic digits and a decimal comma. Returns nil if it is not a number.
    static func number(from text: String) -> Double? {
        let latin = text.applyingTransform(.toLatin, reverse: false) ?? text
        let clean = latin.replacingOccurrences(of: ",", with: ".").replacingOccurrences(of: "٫", with: ".")
        return Double(clean.trimmingCharacters(in: .whitespaces))
    }

    /// "16 December"
    static func day(_ date: Date) -> String {
        formatter("d MMMM").string(from: date)
    }

    /// "Wed"
    static func weekdayShort(_ date: Date) -> String {
        formatter("EEE").string(from: date)
    }

    /// "Wednesday 16 December"
    static func fullDay(_ date: Date) -> String {
        formatter("EEEE d MMMM").string(from: date)
    }

    /// "December 2026"
    static func monthYear(_ date: Date) -> String {
        formatter("MMMM yyyy").string(from: date)
    }

    /// "11:04 AM": the time of day, for records such as a confirmation.
    static func time(_ date: Date) -> String {
        formatter("h:mm a").string(from: date)
    }

    /// "25": the day of the month, for timelines.
    static func dayNumber(_ date: Date) -> String {
        formatter("d").string(from: date)
    }

    /// "2 hours ago"
    static func relative(_ date: Date) -> String {
        let f: RelativeDateTimeFormatter
        if let made = relativeFormatters[language] {
            f = made
        } else {
            f = RelativeDateTimeFormatter()
            f.locale = Locale(identifier: language)
            f.unitsStyle = .full
            relativeFormatters[language] = f
        }
        return f.localizedString(for: date, relativeTo: Date())
    }

    /// "From 1 December to 30 December", or a single day.
    static func range(_ start: Date?, _ end: Date?) -> String {
        guard let start else { return L.t("متوفر طوال العام", "Available all year") }
        guard let end, !Calendar.current.isDate(start, inSameDayAs: end) else { return day(start) }
        return L.t("من \(day(start)) إلى \(day(end))", "\(day(start)) – \(day(end))")
    }
}

// MARK: - Text length

nonisolated extension String {
    /// The text cut to at most `limit` UTF-16 units, without cutting a letter in half.
    /// firestore.rules measure text with `size()`, and the Firestore emulator counts these units
    /// there (an emoji is two, and so is a letter with a diacritic). A text cut this way also fits
    /// a count in Unicode scalars, because a text never has more scalars than UTF-16 units.
    func cut(toSize limit: Int) -> String {
        var result = ""
        var units = 0
        for letter in self { // one pass, so a very long pasted text stays fast
            units += letter.utf16.count
            if units > limit { break }
            result.append(letter)
        }
        return result
    }
}
