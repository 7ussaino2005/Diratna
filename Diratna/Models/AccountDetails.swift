// Diratna – F1 · The extra information each account type gives

import Foundation

/// What an Explorer, a Provider or a Host tells us about themselves.
/// Each type fills in only its own fields; the others stay empty.
/// Stored as one map, `details`, in `users/{uid}`. Keep the keys equal to `validDetails` in firestore.rules.
struct AccountDetails: Hashable {
    /// Everyone: the area they live or work in (`Area.id`).
    var area = ""
    /// Provider: the business name. Host: the community name.
    var name = ""
    /// Explorer: a `Company`. Provider: an `ItemCategory`. Host: a `MeetupGroup`. Always the raw value.
    var focus = ""
    /// Provider only: the commercial registration (CR) number. Optional.
    var registration = ""

    static let maxNameLength = 60

    /// Who an Explorer usually goes out with.
    enum Company: String, CaseIterable, Identifiable {
        case family, friends, alone
        var id: String { rawValue }
        var title: String {
            switch self {
            case .family: L.t("العائلة", "Family")
            case .friends: L.t("الربع", "Friends")
            case .alone: L.t("بروحي", "On my own")
            }
        }
    }

    init() {}

    /// Reads the map saved in Firestore. Accounts made before this have no map.
    init(data: [String: Any]?) {
        area = data?["area"] as? String ?? ""
        name = data?["name"] as? String ?? ""
        focus = data?["focus"] as? String ?? ""
        registration = data?["registration"] as? String ?? ""
    }

    /// Only the fields that belong to this account type, trimmed.
    /// So text typed before switching to another type is never saved.
    func cleaned(for type: UserType) -> AccountDetails {
        var result = self
        result.name = String(name.trimmingCharacters(in: .whitespaces).prefix(Self.maxNameLength))
        result.registration = registration.trimmingCharacters(in: .whitespaces)
        if type != .provider { result.registration = "" }
        if type == .explorer || type == .admin { result.name = "" }
        if !Self.choices(for: type).contains(where: { $0.id == focus }) { result.focus = "" }
        return result
    }

    var data: [String: Any] {
        ["area": area, "name": name, "focus": focus, "registration": registration]
    }

    /// One line for the profile, such as "Pearl Café · Muharraq". Empty when nothing was filled in.
    var summary: String {
        let parts = [name, area.isEmpty ? "" : Area.title(for: area)].filter { !$0.isEmpty }
        guard let first = parts.first else { return "" }
        return parts.count == 1 ? first : L.line(first, parts[1])
    }

    // MARK: What each type is asked

    struct Choice: Identifiable, Hashable {
        let id: String
        let title: String
    }

    /// The answers for `focus`.
    static func choices(for type: UserType) -> [Choice] {
        switch type {
        case .explorer: Company.allCases.map { Choice(id: $0.rawValue, title: $0.title) }
        case .provider: ItemCategory.allCases.filter { $0 != .gatherings }.map { Choice(id: $0.rawValue, title: $0.title) }
        case .host: MeetupGroup.allCases.map { Choice(id: $0.rawValue, title: $0.title) }
        case .admin: []
        }
    }

    /// The question for `focus`.
    static func focusTitle(for type: UserType) -> String {
        switch type {
        case .explorer, .admin: L.t("تطلع عادةً مع", "You usually go out with")
        case .provider: L.t("شنو تقدّم؟", "What do you offer?")
        case .host: L.t("تجمعاتك لمنو؟", "Who are your meetups for?")
        }
    }

    /// The label for `name`, or nil when this type has no name to give.
    static func nameTitle(for type: UserType) -> String? {
        switch type {
        case .provider: L.t("اسم المحل أو الجهة", "Business name")
        case .host: L.t("اسم المجموعة", "Community name")
        case .explorer, .admin: nil
        }
    }
}
