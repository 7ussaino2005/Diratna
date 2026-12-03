// Filters the catalogue by the category selected in Discover.
import SwiftUI

@Observable
final class DiscoverViewModel {
    var category: ActivityCategory?

    init(category: ActivityCategory? = nil) {
        self.category = category
    }

    var activities: [Activity] {
        let featured: [String]
        switch category {
        case nil: featured = ["plumbing_basics", "escape_rooms", "dilmun_mounds"]
        case .entertainment: featured = ["desert_camping", "color_run", "food_festival"]
        case .heritage: featured = ["bahrain_fort_visit", "museum_visit", "beit_al_quran"]
        case .lifeSkills: featured = ["home_fixing_kids", "mechanic_basics", "makeup_tutorial"]
        }

        let matches = Activity.samples.filter { category == nil || $0.category == category }
        return featured.compactMap { id in matches.first { $0.id == id } }
            + matches.filter { !featured.contains($0.id) }
    }
}
