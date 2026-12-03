// Defines discovery categories, activity data and the sprint demo catalogue.
import SwiftUI

enum ActivityCategory: String, CaseIterable, Identifiable, Hashable {
    case entertainment = "Entertainment"
    case heritage = "Heritage"
    case lifeSkills = "Life Skills"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .entertainment: "ticket"
        case .heritage: "building.columns"
        case .lifeSkills: "wrench.and.screwdriver"
        }
    }

    var categoryIcon: String {
        switch self {
        case .entertainment: "cat_entertainment"
        case .heritage: "cat_heritage"
        case .lifeSkills: "cat_lifeskills"
        }
    }

    var interestIcon: String {
        switch self {
        case .entertainment: "interest_entertainment"
        case .heritage: "interest_heritage"
        case .lifeSkills: "interest_lifeskills"
        }
    }

    var accent: Color {
        switch self {
        case .entertainment: .dTeal
        case .heritage: .dRed
        case .lifeSkills: .orange
        }
    }

    var interestDescription: String {
        switch self {
        case .entertainment: "Shows, festivals, sports and fun outings"
        case .heritage: "Forts, museums, souqs and traditions"
        case .lifeSkills: "Cooking, crafts, first aid and workshop courses"
        }
    }
}

struct Activity: Identifiable, Hashable {
    var id: String { imageName }
    let name: String
    let location: String
    let category: ActivityCategory
    let price: Decimal
    let rating: Double
    let imageName: String
    let description: String

    var formattedPrice: String {
        "BD " + price.formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: "en_BH")))
    }

    private init(_ name: String, _ location: String, _ category: ActivityCategory, _ price: Decimal,
                 _ rating: Double, _ imageName: String, _ description: String) {
        self.name = name
        self.location = location
        self.category = category
        self.price = price
        self.rating = rating
        self.imageName = imageName
        self.description = description
    }

    static let samples: [Self] = [
        .init("Horse Riding", "Zallaq, Bahrain", .entertainment, 2.99, 4.8, "home_horse_riding", "Enjoy a guided horse ride in Zallaq. The experience is suitable for beginners and includes an introduction to riding safely."),
        .init("Escape Rooms", "City Center, Bahrain", .entertainment, 8, 4.6, "escape_rooms", "Work with your group to solve puzzles and escape before time runs out."),
        .init("Desert Camping Night", "Sakhir Desert, Bahrain", .entertainment, 12, 4.7, "desert_camping", "Spend an evening outdoors and enjoy Bahrain’s desert landscape."),
        .init("Color Run", "Saar, Bahrain", .entertainment, 6, 4.5, "color_run", "Join a colourful outdoor run with friends and family."),
        .init("Food Festival", "Polytechnic, Bahrain", .entertainment, 4, 4.7, "food_festival", "Explore local dishes and food stalls at a community festival."),
        .init("Bahrain Fort Visit", "Karbabad, Bahrain", .heritage, 0, 4.9, "bahrain_fort_visit", "Explore Bahrain Fort and discover the archaeological history of the site."),
        .init("Beit Al Quran", "Juffair, Bahrain", .heritage, 1, 4.6, "beit_al_quran", "Explore a collection of Quranic manuscripts and Islamic art."),
        .init("Dilmun Mounds", "A’ali, Bahrain", .heritage, 0, 4.6, "dilmun_mounds", "Discover the burial mounds and learn about the ancient Dilmun civilisation."),
        .init("Museum Visit", "Manama, Bahrain", .heritage, 1, 4.8, "museum_visit", "Explore galleries about Bahrain’s history, traditions and daily life."),
        .init("Plumbing Basics", "Hamad Town, Bahrain", .lifeSkills, 19.99, 4.7, "plumbing_basics", "Learn to identify common plumbing tools, diagnose simple leaks and practise basic household repairs in a guided workshop."),
        .init("Mechanic Basics", "Salmabad, Bahrain", .lifeSkills, 15, 4.6, "mechanic_basics", "Learn routine vehicle checks and the basics of maintaining your car."),
        .init("Home Fixing for Kids", "Sanabis, Bahrain", .lifeSkills, 12, 4.6, "home_fixing_kids", "Practise simple home repair skills in a guided workshop."),
        .init("Makeup Tutorial", "Saar, Bahrain", .lifeSkills, 18, 4.8, "makeup_tutorial", "Practise everyday makeup techniques with guidance from an instructor.")
    ]
}
