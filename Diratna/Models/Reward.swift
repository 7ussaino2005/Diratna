// Diratna – F7 · Points and rewards

import Foundation

/// A discount the user buys with points and then uses on one booking (F7).
struct Reward: Identifiable, Hashable {
    let id: String
    let titleAR: String
    let titleEN: String
    let cost: Int                     // price in points
    let percentOff: Double            // 0.10 = 10%
    let amountOff: Double             // fixed discount in BD
    let onlyCategory: ItemCategory?   // nil = works on every category

    var title: String { L.t(titleAR, titleEN) }

    /// Points earned for each action.
    static let bookingPoints = 50
    static let reviewPoints = 20

    /// All rewards shown on the rewards screen.
    static let all: [Reward] = [
        Reward(id: "ten-percent", titleAR: "خصم 10٪ على أي حجز", titleEN: "10% off any booking",
               cost: 200, percentOff: 0.10, amountOff: 0, onlyCategory: nil),
        Reward(id: "activity-2", titleAR: "خصم 2 د.ب على الأنشطة", titleEN: "BD 2 off activities",
               cost: 300, percentOff: 0, amountOff: 2, onlyCategory: .activities),
        Reward(id: "course-5", titleAR: "خصم 5 د.ب على الدورات", titleEN: "BD 5 off courses",
               cost: 500, percentOff: 0, amountOff: 5, onlyCategory: .courses)
    ]

    /// Can this reward be used on the given item?
    func applies(to item: Item) -> Bool {
        item.price > 0 && (onlyCategory == nil || onlyCategory == item.category)
    }

    /// The discount in BD. It is never bigger than the price.
    func discount(on subtotal: Double) -> Double {
        min(subtotal, subtotal * percentOff + amountOff)
    }
}
