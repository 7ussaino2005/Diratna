// Diratna – F5 · Booking form logic

import Foundation
import Observation

/// State and calculations of the booking form (F5).
@MainActor
@Observable
final class BookingViewModel {
    /// Payment choices. This is a demo: the choice is saved but no money is taken.
    enum Payment: String, CaseIterable, Identifiable {
        case applePay, benefitPay, card
        var id: String { rawValue }
        var title: String {
            switch self {
            case .applePay: "Apple Pay"
            case .benefitPay: "BenefitPay"
            case .card: L.t("بطاقة", "Card")
            }
        }
        /// Logo picture. A normal card has none, so it shows an SF Symbol.
        var logo: String? {
            switch self {
            case .applePay: "apple_pay_logo"
            case .benefitPay: "benefitpay_logo"
            case .card: nil
            }
        }
    }

    let item: Item
    let days: [Date]
    var day: Date? { didSet { if !times.contains(time) { time = times.first ?? "" } } }
    var time = ""
    var people = 1
    var payment: Payment = .applePay
    var reward: Reward?
    /// True when the chosen reward is paid with points at confirm time,
    /// false when it is a reward the user already owns from the rewards screen.
    var spendPoints = false
    var wantsParking = false   // Sprint 4: one private parking spot
    var confirmed: Booking?
    var errorMessage: String?
    var isSaving = false

    /// Start hours for activities: 4, 5, 6 and 7 PM.
    private static let hours = [16, 17, 18, 19]

    /// Starts with the first available day and time.
    init(item: Item) {
        self.item = item
        days = Self.bookableDays(for: item)
        day = days.first
        time = times.first ?? ""
    }

    /// The next days this item can be booked.
    private static func bookableDays(for item: Item) -> [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let first = max(today, calendar.startOfDay(for: item.start ?? today))
        let limit = item.category == .gatherings ? 3 : 7
        return Array((0..<60)
            .compactMap { calendar.date(byAdding: .day, value: $0, to: first) }
            .filter { item.isAvailable(on: $0) && !startTimes(for: item, on: $0).isEmpty }
            .prefix(limit))
    }

    /// Activities have a choice of hours. Everything else has one fixed time.
    private static func startTimes(for item: Item, on day: Date) -> [String] {
        guard item.category == .activities else { return [item.time] }
        let isToday = Calendar.current.isDateInToday(day)
        let now = Calendar.current.component(.hour, from: Date())
        return hours.filter { !isToday || $0 > now }.map { Fmt.hour($0) }
    }

    var times: [String] { day.map { Self.startTimes(for: item, on: $0) } ?? [] }
    var maxPeople: Int { item.hasSeatLimit ? min(10, max(1, item.seatsLeft)) : 10 }
    var subtotal: Double { item.price * Double(people) }
    var discount: Double { reward?.discount(on: subtotal) ?? 0 }
    /// Sprint 4: the parking spot is not part of the points discount.
    var parking: Double { wantsParking && item.hasPrivateParking ? item.parkingPrice : 0 }
    var total: Double { subtotal - discount + parking }
    var canBook: Bool { day != nil && !isSaving && !item.isFull }

    /// Saves the booking, then refreshes the items so the seats left are correct.
    func confirm(session: SessionViewModel, catalog: CatalogViewModel) async {
        guard let day, canBook else { return }
        isSaving = true
        defer { isSaving = false }
        let booking = await session.book(item, date: day, time: time, people: people,
                                         payment: payment.rawValue, reward: reward,
                                         spendPoints: spendPoints, parking: parking)
        errorMessage = booking == nil ? session.errorMessage : nil
        await catalog.load()
        confirmed = booking
    }
}
