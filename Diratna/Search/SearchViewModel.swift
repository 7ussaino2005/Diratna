// Searches the catalogue, applies category/region/sort filters and remembers recent searches.
import Foundation

enum Region: String, CaseIterable, Identifiable {
    case capital = "Capital"
    case muharraq = "Muharraq"
    case northern = "Northern"
    case southern = "Southern"

    var id: String { rawValue }
}

enum SearchSort: String, CaseIterable, Identifiable {
    case nearest = "Nearest"
    case popular = "Popular"
    case newest = "Newest"

    var id: String { rawValue }
}

extension Activity {
    /// Governorate and rough distance (km) from Manama for each sample location.
    private var place: (region: Region, distance: Double) {
        let town = location.components(separatedBy: ",").first ?? location
        switch town {
        case "Manama": return (.capital, 0)
        case "Juffair": return (.capital, 2)
        case "Karbabad": return (.capital, 5)
        case "Sanabis": return (.capital, 4)
        case "City Center": return (.capital, 6)
        case "A’ali": return (.northern, 12)
        case "Salmabad": return (.northern, 13)
        case "Saar": return (.northern, 11)
        case "Hamad Town": return (.northern, 20)
        case "Polytechnic": return (.southern, 9)
        case "Zallaq": return (.southern, 30)
        case "Sakhir Desert": return (.southern, 32)
        default: return (.capital, 50)
        }
    }

    var region: Region { place.region }
    var distance: Double { place.distance }
}

@Observable
final class SearchViewModel {
    var query = ""
    /// The text the current results are for; `nil` while the user is still typing/browsing suggestions.
    private(set) var submitted: String?
    var category: ActivityCategory?
    var region: Region?
    var sort = SearchSort.nearest
    private(set) var recentSearches: [String] {
        didSet { defaults.set(recentSearches, forKey: Self.recentKey) }
    }

    let popularSearches = ["Escape rooms", "Food festivals", "Bahrain Fort", "Basic mechanics"]
    let emptySuggestions = ["Diving", "Food Festival", "Museums", "Cooking", "Kayaking"]

    private static let recentKey = "diratna.recentSearches"
    private let defaults: UserDefaults
    private let catalogue: [Activity]

    init(catalogue: [Activity] = Activity.samples, defaults: UserDefaults = .standard) {
        self.catalogue = catalogue
        self.defaults = defaults
        recentSearches = defaults.stringArray(forKey: Self.recentKey) ?? ["Horse riding", "Snow skiing"]
    }

    var hasFilters: Bool { category != nil || region != nil }

    var results: [Activity] {
        guard let submitted else { return [] }
        let tokens = Self.words(in: submitted)
        let matches = catalogue.filter { activity in
            guard category == nil || activity.category == category,
                  region == nil || activity.region == region else { return false }
            let haystack = Self.words(in: "\(activity.name) \(activity.location) \(activity.category.rawValue)")
            // Every typed word must match the start of a word in the activity (so "festivals" finds "Festival").
            return tokens.allSatisfy { token in
                haystack.contains { $0.hasPrefix(token) || ($0.count > 3 && token.hasPrefix($0)) }
            }
        }
        switch sort {
        case .nearest: return matches.sorted { $0.distance < $1.distance }
        case .popular: return matches.sorted { $0.rating > $1.rating }
        case .newest: return Array(matches.reversed())
        }
    }

    func search(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        query = trimmed
        submitted = trimmed
        recentSearches.removeAll { $0.caseInsensitiveCompare(trimmed) == .orderedSame }
        recentSearches.insert(trimmed, at: 0)
        recentSearches = Array(recentSearches.prefix(6))
    }

    /// Goes back from results to the suggestions screen, keeping the typed text.
    func backToSuggestions() { submitted = nil }

    func clearQuery() {
        query = ""
        submitted = nil
    }

    func removeRecent(_ text: String) { recentSearches.removeAll { $0 == text } }
    func clearRecents() { recentSearches.removeAll() }

    func applyFilters(category: ActivityCategory?, region: Region?, sort: SearchSort) {
        self.category = category
        self.region = region
        self.sort = sort
    }

    /// Empty-state button: drop the filters first; if there were none, start a new search.
    func clearFilters() {
        if hasFilters {
            applyFilters(category: nil, region: nil, sort: .nearest)
        } else {
            sort = .nearest
            clearQuery()
        }
    }

    private static func words(in text: String) -> [String] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
    }
}
