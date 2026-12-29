// Diratna – F2 · Asr prayer time in Manama, for the Home greeting

import Foundation

/// Works out the Asr prayer time with the standard astronomical formula (shadow factor 1).
/// Asr begins when the shadow of an object is as long as the object plus its shadow at noon.
/// The steps follow the well-known PrayTimes method: the sun's position for the day, then the time
/// the sun drops to the Asr height after noon.
enum PrayerTime {
    /// Manama, Bahrain.
    static let manamaLatitude = 26.2235
    static let manamaLongitude = 50.5876

    /// Bahrain time: UTC+3, with no daylight saving.
    static let bahrain = TimeZone(identifier: "Asia/Bahrain") ?? TimeZone(secondsFromGMT: 3 * 3600) ?? .current

    /// A Gregorian calendar on Bahrain time, used for every time-of-day decision.
    static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = bahrain
        return calendar
    }

    /// Hours after midnight used when the formula gives no answer: 3:00 PM.
    static let fallbackHours = 15.0

    /// The start of Asr on the day of `date`, in Bahrain. Falls back to 3:00 PM if the formula fails.
    static func asr(on date: Date) -> Date {
        let calendar = calendar
        let day = calendar.startOfDay(for: date)
        let parts = calendar.dateComponents([.year, .month, .day], from: day)
        var hours = fallbackHours
        if let year = parts.year, let month = parts.month, let dayOfMonth = parts.day,
           let worked = asrHours(year: year, month: month, day: dayOfMonth,
                                 latitude: manamaLatitude, longitude: manamaLongitude,
                                 timeZoneHours: Double(bahrain.secondsFromGMT(for: day)) / 3600) {
            hours = worked
        }
        return day.addingTimeInterval(hours * 3600)
    }

    /// Asr as hours after local midnight (14.6 = 2:36 PM), or nil when there is no answer
    /// (the sun never reaches the Asr height, which cannot happen in Bahrain).
    static func asrHours(year: Int, month: Int, day: Int, latitude: Double, longitude: Double,
                         timeZoneHours: Double, shadowFactor: Double = 1) -> Double? {
        // The day as a Julian date, moved to the given longitude. The sun is checked near 1 PM,
        // the usual first guess for Asr.
        let julianDate = julian(year: year, month: month, day: day) - longitude / (15 * 24)
        let sun = sunPosition(julianDate: julianDate + 13.0 / 24)

        // Noon, when the sun is highest (in hours, before the time-zone change below).
        let noon = fixed(12 - sun.equationOfTime, by: 24)
        // The sun's height at Asr: cot(height) = shadow factor + tan(|latitude − declination|).
        let height = degrees(atan(1 / (shadowFactor + tan(radians(abs(latitude - sun.declination))))))
        let cosine = (sin(radians(height)) - sin(radians(sun.declination)) * sin(radians(latitude)))
            / (cos(radians(sun.declination)) * cos(radians(latitude)))
        guard cosine.isFinite, abs(cosine) <= 1 else { return nil }
        let afterNoon = degrees(acos(cosine)) / 15

        let hours = noon + afterNoon + timeZoneHours - longitude / 15
        guard hours.isFinite, (0..<24).contains(hours) else { return nil }
        return hours
    }

    // MARK: The sun

    /// The sun's declination (degrees) and the equation of time (hours) on a Julian date.
    private static func sunPosition(julianDate: Double) -> (declination: Double, equationOfTime: Double) {
        let d = julianDate - 2451545.0
        let meanAnomaly = fixed(357.529 + 0.98560028 * d, by: 360)
        let meanLongitude = fixed(280.459 + 0.98564736 * d, by: 360)
        let longitude = fixed(meanLongitude + 1.915 * sin(radians(meanAnomaly))
                              + 0.020 * sin(radians(2 * meanAnomaly)), by: 360)
        let tilt = 23.439 - 0.00000036 * d
        let rightAscension = degrees(atan2(cos(radians(tilt)) * sin(radians(longitude)), cos(radians(longitude)))) / 15
        let equationOfTime = meanLongitude / 15 - fixed(rightAscension, by: 24)
        let declination = degrees(asin(sin(radians(tilt)) * sin(radians(longitude))))
        return (declination, equationOfTime)
    }

    /// The Julian date at the start of a Gregorian day.
    private static func julian(year: Int, month: Int, day: Int) -> Double {
        var y = Double(year), m = Double(month)
        if month <= 2 { y -= 1; m += 12 }
        let a = (y / 100).rounded(.down)
        let b = 2 - a + (a / 4).rounded(.down)
        return (365.25 * (y + 4716)).rounded(.down) + (30.6001 * (m + 1)).rounded(.down) + Double(day) + b - 1524.5
    }

    private static func radians(_ degrees: Double) -> Double { degrees * .pi / 180 }
    private static func degrees(_ radians: Double) -> Double { radians * 180 / .pi }

    /// Keeps a value between 0 and `range` (for example an angle between 0 and 360).
    private static func fixed(_ value: Double, by range: Double) -> Double {
        let rest = value - range * (value / range).rounded(.down)
        return rest < 0 ? rest + range : rest
    }
}
