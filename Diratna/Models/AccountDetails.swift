// Diratna – F1 · The extra information each account type gives

import Foundation

/// What an Explorer, an Activity Provider or a Community Host tells us about themselves.
/// Each type fills in only its own fields; the others stay empty.
/// Stored as one map, `details`, in `users/{uid}`. Keep the keys equal to `validDetails` in firestore.rules.
struct AccountDetails: Hashable {
    /// Everyone: the area they live or work in (`Area.id`).
    var area = ""
    /// Activity Provider: the business name. Community Host: the community name.
    var name = ""
    /// Explorer: a `Company`. Activity Provider: an `ItemCategory`. Community Host: a `MeetupGroup`. Always the raw value.
    var focus = ""
    /// Activity Provider (not a trainer): the commercial registration (CR) number.
    var registration = ""
    /// Activity Provider or Community Host: a Bahraini mobile number.
    var mobile = ""
    /// Activity Provider or Community Host: the Instagram account, without "@". Optional.
    var instagram = ""
    /// Trainer (courses) or Community Host: a short note about their experience, instead of a CR.
    var bio = ""

    static let maxNameLength = 60
    static let maxBioLength = 300

    /// Sprint 4: a phone number with only "+" and the digits 0-9, at most 16 characters.
    /// Arabic digits (٣٦٦) become 366, so the number passes the app's check and the database rules.
    nonisolated static func phoneDigits(_ text: String) -> String {
        String(text.compactMap { character -> String? in
            character == "+" ? "+" : character.wholeNumberValue.flatMap { (0...9).contains($0) ? String($0) : nil }
        }.joined().prefix(16))
    }

    /// Sprint 4: an Activity Provider gives a CR number once they say what they offer,
    /// unless they offer courses (a trainer).
    func needsRegistration(for type: UserType) -> Bool {
        type == .provider && !focus.isEmpty && focus != ItemCategory.courses.rawValue
    }

    /// Sprint 4: a trainer (courses) and a Community Host write about their experience instead of a CR.
    func needsBio(for type: UserType) -> Bool {
        type == .host || (type == .provider && focus == ItemCategory.courses.rawValue)
    }

    /// The chosen answer for this type, such as "Courses" or "Seniors", or nil when none is chosen.
    func chosenFocus(for type: UserType) -> String? {
        Self.choices(for: type).first { $0.id == focus }?.title
    }

    /// Who an Explorer usually goes out with.
    enum Company: String, CaseIterable, Identifiable {
        case family, friends, alone
        var id: String { rawValue }
        var title: String {
            switch self {
            case .family: L.t("العائلة", "Family")
            case .friends: L.t("الأصدقاء", "Friends")
            case .alone: L.t("بمفردي", "On my own")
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
        mobile = data?["mobile"] as? String ?? ""
        instagram = data?["instagram"] as? String ?? ""
        bio = data?["bio"] as? String ?? ""
    }

    /// Only the fields that belong to this account type, trimmed.
    /// So text typed before switching to another type is never saved.
    func cleaned(for type: UserType) -> AccountDetails {
        var result = self
        result.name = String(name.trimmingCharacters(in: .whitespaces).prefix(Self.maxNameLength))
        result.registration = registration.trimmingCharacters(in: .whitespaces)
        result.mobile = Self.phoneDigits(mobile)
        result.instagram = String(instagram.trimmingCharacters(in: .whitespaces).drop(while: { $0 == "@" }).prefix(30))
        result.bio = String(bio.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxBioLength))
        if !type.isOrganizer {
            result.name = ""; result.registration = ""; result.mobile = ""; result.instagram = ""; result.bio = ""
        }
        if !Self.choices(for: type).contains(where: { $0.id == focus }) { result.focus = "" }
        // An Activity Provider gives a CR; a trainer or a Community Host writes a note instead.
        if !result.needsRegistration(for: type) { result.registration = "" }
        if !result.needsBio(for: type) { result.bio = "" }
        return result
    }

    /// The map saved in Firestore. The organizer fields are left out when empty,
    /// so a visitor's details stay valid with older rules too.
    var data: [String: Any] {
        var map: [String: Any] = ["area": area, "name": name, "focus": focus, "registration": registration]
        if !mobile.isEmpty { map["mobile"] = mobile }
        if !instagram.isEmpty { map["instagram"] = instagram }
        if !bio.isEmpty { map["bio"] = bio }
        return map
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
        case .explorer, .admin: L.t("تخرج عادةً مع", "You usually go out with")
        case .provider: L.t("ماذا تقدّم؟", "What do you offer?")
        case .host: L.t("لمن تنظّم تجمعاتك؟", "Who are your meetups for?")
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
