// Diratna – Categories, sub-types and audiences

import SwiftUI

/// The five main sections of the app. Each one has its own colour and icon.
enum ItemCategory: String, CaseIterable, Identifiable, Hashable {
    case events, activities, courses, openings, gatherings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .events: L.t("فعاليات", "Events")
        case .activities: L.t("أنشطة", "Activities")
        case .courses: L.t("دورات", "Courses")
        case .openings: L.t("افتتاحات جديدة", "New Openings")
        case .gatherings: L.t("تجمعات", "Meetups")
        }
    }

    var subtitle: String {
        switch self {
        case .events: L.t("مهرجانات وحفلات ومعارض", "Festivals, concerts and exhibitions")
        case .activities: L.t("كرة القدم، تنس، خيل، بحر وصحراء", "Football, tennis, horses, sea and desert")
        case .courses: L.t("طبخ، مهارات البيت، إسعافات", "Cooking, home skills, first aid")
        case .openings: L.t("محلات، مطاعم ومقاهٍ", "Shops, restaurants and cafés")
        case .gatherings: L.t("تجمعات دورية، والرسوم للحافلة فقط", "Regular meetups, fee covers the bus only")
        }
    }

    /// SF Symbol name.
    var icon: String {
        switch self {
        case .events: "sparkles"
        case .activities: "figure.run"
        case .courses: "graduationcap"
        case .openings: "bag"
        case .gatherings: "person.3"
        }
    }

    private var colorHex: UInt32 {
        switch self {
        case .events: 0x0D4F55
        case .activities: 0x5C2630
        case .courses: 0x5E4012
        case .openings: 0x372B63
        case .gatherings: 0x1B4A31
        }
    }

    private var tintHex: UInt32 {
        switch self {
        case .events: 0x86DCDD
        case .activities: 0xF5A8B2
        case .courses: 0xF3CB7E
        case .openings: 0xC7B9F7
        case .gatherings: 0x9BE0B4
        }
    }

    /// Deep colour for backgrounds (headers, tiles and buttons with white text).
    var color: Color { Color(hex: colorHex) }

    /// Colour for text and icons on cards: deep in Light mode, light in Dark mode.
    var textColor: Color { Color(uiColor: .dynamic(light: colorHex, dark: tintHex)) }

    /// Light tint used for the icon on top of `color`.
    var tint: Color { Color(hex: tintHex) }

    /// Cover photo of the category card.
    var photo: String {
        switch self {
        case .events: "food_festival"
        case .activities: "horse_riding_detail"
        case .courses: "kids_pottery"
        case .openings: "fereej_cafe"
        case .gatherings: "elders_meetup"
        }
    }

    /// Drawing behind the symbol of items that have no photo.
    var illustration: String {
        switch self {
        case .events, .openings: "illustration_heritage_houses"
        case .activities, .gatherings: "illustration_kayak"
        case .courses: "illustration_pottery"
        }
    }

    /// "39 activities" or «39 نشاطاً»: the number with the word in the form that number needs.
    func countText(_ count: Int) -> String {
        switch self {
        case .events:
            L.t(L.arabicCount(count, one: "فعالية واحدة", two: "فعاليتان", few: "فعاليات", many: "فعالية"),
                L.plural(count, "event", "events"))
        case .activities:
            L.t(L.arabicCount(count, one: "نشاط واحد", two: "نشاطان", few: "أنشطة", many: "نشاطاً", hundreds: "نشاط"),
                L.plural(count, "activity", "activities"))
        case .courses:
            L.t(L.arabicCount(count, one: "دورة واحدة", two: "دورتان", few: "دورات", many: "دورة"),
                L.plural(count, "course", "courses"))
        case .openings:
            L.t(L.arabicCount(count, one: "محل واحد", two: "محلان", few: "محلات", many: "محلاً", hundreds: "محل"),
                L.plural(count, "place", "places"))
        case .gatherings:
            L.t(L.arabicCount(count, one: "تجمع واحد", two: "تجمعان", few: "تجمعات", many: "تجمعاً", hundreds: "تجمع"),
                L.plural(count, "meetup", "meetups"))
        }
    }

    /// Sub-types shown inside Activities and Courses.
    var subTypes: [SubType] {
        switch self {
        case .activities:
            [.init(id: "football", ar: "كرة القدم", en: "Football", icon: "soccerball"),
             .init(id: "tennis", ar: "تنس", en: "Tennis", icon: "tennisball"),
             .init(id: "horse", ar: "ركوب الخيل", en: "Horse riding", icon: "figure.equestrian.sports"),
             .init(id: "bike", ar: "ركوب الدراجات", en: "Cycling", icon: "bicycle"),
             .init(id: "adventure", ar: "مغامرات ورحلات", en: "Adventures", icon: "tent"),
             .init(id: "heritage", ar: "تراث", en: "Heritage", icon: "building.columns")]
        case .courses:
            [.init(id: "sea", ar: "بحر وغوص", en: "Sea & Diving", icon: "water.waves"),
             .init(id: "cooking", ar: "طبخ وحلويات", en: "Cooking & sweets", icon: "frying.pan"),
             .init(id: "home", ar: "مهارات البيت", en: "Home skills", icon: "wrench.and.screwdriver"),
             .init(id: "safety", ar: "إسعافات وسلامة", en: "First aid & safety", icon: "cross.case")]
        default: []
        }
    }
}

/// A type inside a category, such as football or cooking.
struct SubType: Identifiable, Hashable {
    let id: String
    let ar: String
    let en: String
    let icon: String
    var title: String { L.t(ar, en) }
}

/// Who an item is for.
enum Audience: String, CaseIterable, Identifiable {
    case all, kids, adults
    var id: String { rawValue }
    var title: String {
        switch self {
        case .all: L.t("للجميع", "Everyone")
        case .kids: L.t("للأطفال", "Kids")
        case .adults: L.t("للكبار", "Adults")
        }
    }
}
