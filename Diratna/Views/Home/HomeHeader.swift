// Diratna – F2 · Top of the Home screen

import SwiftUI

/// The picture and greeting change with the time of day, on Bahrain time, following the real sun
/// in Manama (`PrayerTime`: sunrise, Asr with shadow factor 1, and Maghrib):
/// - 12:00 AM – sunrise: night. "Good morning" with a Bahrain night photo, because the sun is not up yet.
/// - sunrise – 6:59 AM: first light. "Good morning" with a sunrise photo.
/// - 7:00 AM – 11:59 AM: morning. "Good morning" with a daytime photo.
/// - 12:00 PM – Asr: afternoon. "Good afternoon" (مساء النور) with a midday photo.
/// - Asr – Maghrib: golden hour. "Good evening" with a sunset photo.
/// - Maghrib – 11:59 PM: evening. "Good evening" with a city-lights photo.
/// Within each part, the day of the year picks one of its photos, so the header changes day to day.
enum DayPart {
    case night, sunrise, morning, afternoon, golden, evening

    /// The part of the day right now.
    static var now: DayPart { at(Date()) }

    /// The part of the day at a given moment.
    static func at(_ date: Date) -> DayPart {
        let calendar = PrayerTime.calendar
        let day = calendar.startOfDay(for: date)
        if date < PrayerTime.sunrise(on: date) { return .night }
        if date < day.addingTimeInterval(7 * 3600) { return .sunrise }
        if date < day.addingTimeInterval(12 * 3600) { return .morning }
        if date < PrayerTime.asr(on: date) { return .afternoon }
        if date < PrayerTime.maghrib(on: date) { return .golden }
        return .evening
    }

    /// The next moment the part of the day changes: sunrise, 7:00 AM, 12:00 PM, Asr, Maghrib or midnight.
    static func nextChange(after date: Date) -> Date {
        let calendar = PrayerTime.calendar
        let day = calendar.startOfDay(for: date)
        let midnight = calendar.date(byAdding: .day, value: 1, to: day) ?? day.addingTimeInterval(24 * 3600)
        let changes = [PrayerTime.sunrise(on: date), day.addingTimeInterval(7 * 3600),
                       day.addingTimeInterval(12 * 3600), PrayerTime.asr(on: date),
                       PrayerTime.maghrib(on: date), midnight].sorted()
        return changes.first { $0 > date } ?? midnight
    }

    var greeting: String {
        switch self {
        case .night, .sunrise, .morning: L.t("صباح الخير", "Good morning")
        case .afternoon: L.t("مساء النور", "Good afternoon")
        case .golden, .evening: L.t("مساء الخير", "Good evening")
        }
    }

    var question: String {
        switch self {
        case .night: L.t("تخطّط ليومك؟", "Planning your day?")
        case .sunrise: L.t("الشمس توّها طالعة.. نبدأ؟", "The sun is just up. Shall we start?")
        case .morning: L.t("يوم جديد.. من أين نبدأ؟", "A new day. Where shall we start?")
        case .afternoon: L.t("إلى أين اليوم؟", "Where to today?")
        case .golden: L.t("إلى أين قبل المغرب؟", "Where to before sunset?")
        case .evening: L.t("إلى أين الليلة؟", "Where to tonight?")
        }
    }

    var icon: String {
        switch self {
        case .night: "moon.stars.fill"
        case .sunrise: "sunrise.fill"
        case .morning: "sun.max.fill"
        case .afternoon: "sun.max.fill"
        case .golden: "sunset.fill"
        case .evening: "moon.fill"
        }
    }

    /// This part's photos, by asset name. The day of the year picks one, so the header changes daily.
    var photoNames: [String] {
        switch self {
        case .night: ["header_night_1", "header_night_2", "header_night_3", "header_night_4", "header_night_5"]
        case .sunrise: ["header_sunrise_1", "header_sunrise_2"]
        case .morning: ["header_morning_1", "header_morning_2", "header_morning_3"]
        case .afternoon: ["header_afternoon_1", "header_afternoon_2", "header_afternoon_3"]
        case .golden: ["header_golden_1", "header_golden_2", "header_golden_3"]
        case .evening: ["header_evening_1", "header_evening_2", "header_evening_3"]
        }
    }

    /// The photo used before the header sets existed, and whenever a set photo is missing.
    var legacyPhoto: String {
        switch self {
        case .night, .evening: "home_evening"    // Manama skyline at night
        case .sunrise, .morning: "home_morning"  // Bahrain in the morning
        case .afternoon: "bahrain_fort_hero"     // Bahrain Fort at midday
        case .golden: "home_sunset"              // late light over Muharraq
        }
    }

    /// A real photo of Bahrain for this part, picked by the day of the year.
    func photo(on date: Date) -> String {
        let names = photoNames
        let day = PrayerTime.calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        let name = names[day % names.count]
        return AppAsset.exists(name) ? name : legacyPhoto
    }

    /// Today's photo (for places that show the header photo without a timeline, such as Profile).
    var photo: String { photo(on: Date()) }
}

/// Wakes the Home header only when the part of the day changes (sunrise, 7:00 AM, 12:00 PM, Asr,
/// Maghrib and midnight), so the greeting stays right when the app is left open, without a timer
/// running every second.
struct DayPartSchedule: TimelineSchedule {
    func entries(from startDate: Date, mode: TimelineScheduleMode) -> AnyIterator<Date> {
        var next: Date? = startDate
        return AnyIterator {
            guard let current = next else { return nil }
            next = DayPart.nextChange(after: current)
            return current
        }
    }
}

/// Photo header with waves from the Diratna logo, a search bar and a floating points card.
struct HomeHeader: View {
    let firstName: String
    let points: Int
    /// How many events and activities are on right now.
    let liveCount: Int
    /// Height of the status bar, so the photo can reach the top of the screen.
    let topInset: CGFloat

    var body: some View {
        // F2: the greeting and photo follow the time of day, and change by themselves when the app stays open.
        TimelineView(DayPartSchedule()) { context in
            let part = DayPart.at(context.date)
            VStack(spacing: 0) {
                banner(part, date: context.date)
                PointsCard(points: points)
                    .padding(.horizontal)
                    .padding(.top, -44) // floats over the waves
            }
            .animation(.easeInOut(duration: 1.6), value: part) // crossfades photo and greeting at each boundary
        }
    }

    // MARK: Banner

    private func banner(_ part: DayPart, date: Date) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image("LogoWhite").resizable().scaledToFit().frame(height: 58)
                    .accessibilityLabel(L.t("ديرتنا", "Diratna"))
                Spacer()
                Label(Fmt.fullDay(date), systemImage: part.icon)
                    .font(.app(12, .semibold))
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(.black.opacity(0.3), in: Capsule())
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(part.greeting + L.t("،", ",")).font(.app(17, .medium)).opacity(0.95)
                Text(firstName).font(.app(36, .heavy)).lineLimit(1).minimumScaleFactor(0.6)
                Text(part.question).font(.app(15)).opacity(0.95)
            }
            .accessibilityElement(children: .combine)
            searchBar
            if liveCount > 0 { liveLabel }
        }
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.35), radius: 6, y: 1)
        .padding(.horizontal)
        .padding(.top, 10)
        .padding(.bottom, 118)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { photo(part, date: date) }
    }

    /// Looks like a text field and opens the search screen.
    private var searchBar: some View {
        NavigationLink { ExploreView(category: nil) } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.teal)
                Text(L.t("خيل، كيك، المحرق...", "Horses, cake, Muharraq...")).foregroundStyle(Color(hex: 0x58686B))
                    .lineLimit(1).minimumScaleFactor(0.6)
                Spacer()
                Image(systemName: "arrow.forward.circle.fill").font(.system(size: 22)).foregroundStyle(Theme.teal)
            }
            .font(.app(14))
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
            .background(.white.opacity(0.95), in: Capsule())
            .compositingGroup() // the shadow goes around the bar, not around its text
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L.t("بحث", "Search"))
    }

    private var liveLabel: some View {
        HStack(spacing: 8) {
            Image(systemName: "dot.radiowaves.left.and.right").foregroundStyle(Theme.gold)
            Text(L.t("يُقام الآن في البحرين: \(liveCount)", "\(liveCount) happening now in Bahrain"))
        }
        .font(.app(13, .semibold))
        .accessibilityElement(children: .combine)
    }

    /// The Bahrain photo. It reaches behind the status bar and stretches when the page is pulled down.
    /// A dark gradient keeps the white text readable on bright morning and midday photos, in light and dark mode.
    private func photo(_ part: DayPart, date: Date) -> some View {
        Color.clear
            .overlay {
                Image(part.photo(on: date)).resizable().scaledToFill()
                    .id(part) // a new identity at each boundary, so the swap fades instead of snapping
                    .transition(.opacity)
            }
            .overlay {
                LinearGradient(colors: [.black.opacity(0.6), .black.opacity(0.35), Theme.tealDark.opacity(0.65)],
                               startPoint: .top, endPoint: .bottom)
            }
            .clipped()
            .padding(.top, -topInset)
            .visualEffect { content, proxy in
                let frame = proxy.frame(in: .scrollView)
                let pull = max(0, frame.minY)
                return content.scaleEffect(1 + pull / max(frame.height, 1), anchor: .bottom)
            }
            .overlay(alignment: .bottom) { waves }
            .accessibilityHidden(true)
    }

    /// Three waves in the colours of the logo and the Bahrain flag.
    private var waves: some View {
        ZStack(alignment: .bottom) {
            WaveShape(start: 0.3, end: 0.35).fill(Theme.danger).frame(height: 112)
            WaveShape(start: 0.5, end: 0.25).fill(Theme.teal).frame(height: 104)
            WaveShape(start: 0.6, end: 0.3).fill(Theme.bg).frame(height: 90)
        }
        .offset(y: 1) // hides the hairline under the waves
    }
}

/// A filled area with one smooth wave as its top edge. `start` and `end` are heights from 0 (top) to 1.
struct WaveShape: Shape {
    let start: CGFloat
    let end: CGFloat

    /// Draws the wave.
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.height * start))
        path.addCurve(to: CGPoint(x: rect.maxX, y: rect.height * end),
                      control1: CGPoint(x: rect.width * 0.35, y: -rect.height * 0.35),
                      control2: CGPoint(x: rect.width * 0.6, y: rect.height * 1.2))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// Points balance and how far the next reward is. Opens the rewards screen.
struct PointsCard: View {
    let points: Int

    /// The cheapest reward the user cannot buy yet.
    private var next: Reward? {
        Reward.all.filter { $0.cost > points }.min { $0.cost < $1.cost }
    }

    private var progress: Double {
        guard let next else { return 1 }
        return Double(points) / Double(next.cost)
    }

    private var message: String {
        guard let next else { return L.t("يمكنك استبدال أي مكافأة!", "You can redeem any reward!") }
        let left = next.cost - points
        let leftText = L.arabicCount(left, one: "نقطة واحدة", two: "نقطتان", few: "نقاط", many: "نقطة")
        return L.t("يتبقى \(leftText) للحصول على: \(next.title)", "\(L.plural(left, "point", "points")) to go: \(next.title)")
    }

    /// The word after the big number: «نقاط» for 3 to 10 points, «نقطة» otherwise ("point" or "points").
    private var pointsWord: String {
        L.t(L.arabicNoun(points, singular: "نقطة", plural: "نقاط"), points == 1 ? "point" : "points")
    }

    var body: some View {
        NavigationLink { RewardsView() } label: {
            HStack(spacing: 14) {
                ring
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(points)").font(.app(26, .heavy)).foregroundStyle(Theme.ink)
                        Text(pointsWord).font(.app(13, .semibold)).foregroundStyle(Theme.goldText)
                    }
                    Text(message).font(.app(12)).foregroundStyle(Theme.muted).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(Theme.muted)
            }
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Theme.line))
            .shadow(color: .black.opacity(0.12), radius: 14, y: 6)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(L.t("يفتح المكافآت", "Opens rewards"))
    }

    /// A gold ring that fills up towards the next reward.
    private var ring: some View {
        ZStack {
            Circle().stroke(Theme.gold.opacity(0.22), lineWidth: 6)
            Circle().trim(from: 0, to: progress)
                .stroke(Theme.gold, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: "gift.fill").font(.system(size: 18)).foregroundStyle(Theme.goldText)
        }
        .frame(width: 54, height: 54)
        .accessibilityHidden(true)
    }
}
