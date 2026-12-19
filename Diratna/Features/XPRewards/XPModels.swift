import Foundation
import FirebaseFirestore

// FEATURE 9 – XP rewards
//
// Users earn XP (shown as "points" in the UI) for using the app,
// level up based on the total they have ever earned,
// and spend their balance on rewards that give them a voucher code.

/// Actions that earn XP.
enum XPAction: String, CaseIterable, Identifiable {
    case welcome    // finishing sign-up
    case booking    // every booking or registration
    case review     // every review
    case redeem     // spending XP on a reward (negative)

    var id: String { rawValue }

    /// XP earned for the action. Redeeming uses the reward cost instead.
    var points: Int {
        switch self {
        case .welcome: 100
        case .booking: 50
        case .review: 20
        case .redeem: 0
        }
    }

    var title: String {
        switch self {
        case .welcome: L.t("هدية التسجيل", "Welcome bonus")
        case .booking: L.t("حجز أو تسجيل", "Booking")
        case .review: L.t("كتابة تعليق", "Writing a review")
        case .redeem: L.t("استبدال مكافأة", "Redeemed a reward")
        }
    }

    var icon: String {
        switch self {
        case .welcome: "hand.wave"
        case .booking: "calendar.badge.checkmark"
        case .review: "star.bubble"
        case .redeem: "gift"
        }
    }
}

/// One line in the XP history. Stored in `users/{uid}/xpHistory`.
struct XPTransaction: Identifiable, Hashable {
    var id: String
    var action: XPAction
    var points: Int          // positive = earned, negative = spent
    var note: String
    var createdAt: Date = Date()

    init(id: String = UUID().uuidString, action: XPAction, points: Int, note: String) {
        self.id = id; self.action = action; self.points = points; self.note = note
    }

    init?(id: String, data d: [String: Any]) {
        guard let action = XPAction(rawValue: d["action"] as? String ?? "") else { return nil }
        self.init(id: id, action: action, points: d["points"] as? Int ?? 0, note: d["note"] as? String ?? "")
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    var data: [String: Any] {
        ["action": action.rawValue, "points": points, "note": note, "createdAt": Timestamp(date: createdAt)]
    }
}

/// A reward users can buy with XP.
struct XPReward: Identifiable, Hashable {
    let id: String
    let titleAR: String
    let titleEN: String
    let cost: Int
    let icon: String

    var title: String { L.t(titleAR, titleEN) }

    static let catalog: [XPReward] = [
        XPReward(id: "bus-ride", titleAR: "ركوب باص مجاني لأي تجمع", titleEN: "Free bus ride to any meetup", cost: 150, icon: "bus"),
        XPReward(id: "booking-10", titleAR: "خصم 10٪ على أي حجز", titleEN: "10% off any booking", cost: 200, icon: "percent"),
        XPReward(id: "museum", titleAR: "دخول مجاني للمتحف الوطني", titleEN: "Free National Museum entry", cost: 300, icon: "building.columns"),
        XPReward(id: "course-5", titleAR: "خصم 5 د.ب على الدورات", titleEN: "BD 5 off courses", cost: 500, icon: "graduationcap")
    ]
}

/// A redeemed reward with its voucher code. Stored in `users/{uid}/redemptions`.
struct Redemption: Identifiable, Hashable {
    var id: String
    var rewardId: String
    var title: String
    var code: String
    var cost: Int
    var createdAt: Date = Date()

    init(id: String = UUID().uuidString, reward: XPReward) {
        self.id = id
        rewardId = reward.id
        title = reward.title
        cost = reward.cost
        code = "DIR-" + String((0..<6).map { _ in "ABCDEFGHJKLMNPQRSTUVWXYZ23456789".randomElement()! })
    }

    init?(id: String, data d: [String: Any]) {
        guard let code = d["code"] as? String else { return nil }
        self.id = id
        self.code = code
        rewardId = d["rewardId"] as? String ?? ""
        title = d["title"] as? String ?? ""
        cost = d["cost"] as? Int ?? 0
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    var data: [String: Any] {
        ["rewardId": rewardId, "title": title, "code": code, "cost": cost, "createdAt": Timestamp(date: createdAt)]
    }
}

/// Levels are based on the total XP a user has ever earned (spending does not lower the level).
struct XPLevel: Identifiable, Hashable {
    let id: Int
    let nameAR: String
    let nameEN: String
    let minXP: Int
    let icon: String

    var name: String { L.t(nameAR, nameEN) }

    static let all: [XPLevel] = [
        XPLevel(id: 1, nameAR: "مستكشف", nameEN: "Explorer", minXP: 0, icon: "binoculars"),
        XPLevel(id: 2, nameAR: "مغامر", nameEN: "Adventurer", minXP: 200, icon: "figure.hiking"),
        XPLevel(id: 3, nameAR: "خبير ديرتنا", nameEN: "Diratna Expert", minXP: 500, icon: "star.circle"),
        XPLevel(id: 4, nameAR: "سفير البحرين", nameEN: "Bahrain Ambassador", minXP: 1000, icon: "crown")
    ]

    static func current(for lifetimeXP: Int) -> XPLevel {
        all.last { lifetimeXP >= $0.minXP } ?? all[0]
    }

    static func next(after level: XPLevel) -> XPLevel? {
        all.first { $0.minXP > level.minXP }
    }

    /// 0...1 progress from the current level to the next one.
    static func progress(for lifetimeXP: Int) -> Double {
        let level = current(for: lifetimeXP)
        guard let next = next(after: level) else { return 1 }
        return Double(lifetimeXP - level.minXP) / Double(next.minXP - level.minXP)
    }
}
