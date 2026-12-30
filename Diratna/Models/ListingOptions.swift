// Diratna – F9, F10 · Ad placements and meetup groups

import Foundation

/// The weekly meetup groups (F10).
enum MeetupGroup: String, CaseIterable, Identifiable {
    case seniors, girls, youth
    var id: String { rawValue }
    var ar: String {
        switch self {
        case .seniors: "كبار السن"
        case .girls: "البنات"
        case .youth: "الشباب"
        }
    }
    var en: String {
        switch self {
        case .seniors: "Seniors"
        case .girls: "Girls"
        case .youth: "Youth"
        }
    }
    var title: String { L.t(ar, en) }
}

/// Where a paid ad appears, and its price per day (F9).
enum AdPlacement: String, CaseIterable, Identifiable {
    case home, category
    var id: String { rawValue }
    var title: String {
        switch self {
        case .home: L.t("لافتة الصفحة الرئيسية", "Home banner")
        case .category: L.t("مميز في القسم", "Featured in category")
        }
    }
    var pricePerDay: Double {
        switch self {
        case .home: 5
        case .category: 3
        }
    }
}
