// Provides home recommendations and sample upcoming events for the demo.
import SwiftUI

@Observable
final class HomeViewModel {
    struct Event: Identifiable {
        var id: String { title }
        let title: String
        let date: String
        let venue: String
        let imageName: String
    }

    let xp = 350
    let events: [Event] = [
        .init(title: "Heritage Night at the Fort", date: "Nov 14", venue: "Bahrain Fort · 6:00 PM", imageName: "event_heritage_night"),
        .init(title: "Food Festival", date: "Nov 21", venue: "Polytechnic · 5:00 PM", imageName: "food_festival")
    ]

    func recommendations(from savedInterests: String) -> [Activity] {
        let selected = Set(savedInterests.split(separator: "|").map(String.init))
        let matches = Activity.samples.filter { selected.contains($0.category.rawValue) }
        return Array((matches.isEmpty ? Activity.samples : matches).prefix(2))
    }
}
