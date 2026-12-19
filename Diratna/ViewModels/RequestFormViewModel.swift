// Diratna – F9 · Listing form logic

import Foundation
import Observation

/// State of the "Add your listing" form (F9). Also used to fix a rejected request.
@MainActor
@Observable
final class RequestFormViewModel {
    var kind: ListingRequest.Kind
    var businessName = ""
    var title = ""
    var area = Area.all[0].id
    var place = ""
    var hours = ""
    var start = Date()
    var end = Date()
    var price = ""
    var about = ""
    var contact = ""
    var placement: AdPlacement = .home
    var adDays = 7
    var capacity = 20
    var group: MeetupGroup = .youth
    var meetPoint = ""
    var photoData: Data?

    /// The rejected request being fixed, or nil for a new one.
    let editing: ListingRequest?

    /// The request types this user can choose from.
    let kinds: [ListingRequest.Kind]

    /// Offers the request types of this user type, and fills in the old answers when fixing a request.
    init(type: UserType, editing: ListingRequest? = nil) {
        self.editing = editing
        kinds = type.requestKinds
        kind = type.requestKinds.first ?? .shop
        guard let old = editing else { return }
        kind = old.kind
        businessName = old.ownerName
        title = old.title
        area = old.area
        place = old.place
        hours = old.dates
        start = old.start ?? Date()
        end = old.end ?? start
        price = old.price == 0 ? "" : String(old.price)
        about = old.about
        contact = old.contact
        placement = AdPlacement(rawValue: old.adPlacement ?? "") ?? .home
        adDays = max(1, old.adDays)
        capacity = max(1, old.capacity)
        group = MeetupGroup(rawValue: old.group ?? "") ?? .youth
        meetPoint = old.meetPoint
    }

    /// Sprint 3: 8 digits, with or without +973. Landlines start with 1 or 7, mobiles with 3 or 6.
    static func isBahrainiPhone(_ text: String) -> Bool {
        var digits = text.filter(\.isNumber)
        if digits.count == 11, digits.hasPrefix("973") { digits.removeFirst(3) }
        guard digits.count == 8, let first = digits.first else { return false }
        return "1367".contains(first)
    }

    var needsEndDate: Bool { kind == .event || kind == .course }
    var needsCapacity: Bool { kind == .event || kind == .course || kind == .gathering }
    var adCost: Double { placement.pricePerDay * Double(adDays) }

    /// The first problem in the form, or nil when it can be sent.
    var problem: String? {
        if isBlank(businessName) { return L.t("اكتب اسم المحل أو الجهة", "Enter the shop or organizer name") }
        if isBlank(title) { return L.t("اكتب الاسم اللي يطلع في التطبيق", "Enter the name shown in the app") }
        if isBlank(hours) { return L.t("اكتب الوقت أو ساعات العمل", "Enter the time or opening hours") }
        // Sprint 3: a new event, course or meetup can't start in the past. (A shop may already be open.)
        if editing == nil, kind != .shop, Calendar.current.startOfDay(for: start) < Calendar.current.startOfDay(for: Date()) {
            return L.t("أول يوم ما يكون في الماضي", "The first day can't be in the past")
        }
        if needsEndDate, Calendar.current.startOfDay(for: end) < Calendar.current.startOfDay(for: start) {
            return L.t("آخر يوم لازم يكون بعد أول يوم", "The last day must be after the first day")
        }
        if kind == .gathering, isBlank(meetPoint) { return L.t("اكتب نقطة التجمع", "Enter the meeting point") }
        if kind != .ad, !isBlank(price), (Fmt.number(from: price) ?? -1) < 0 {
            return L.t("السعر لازم يكون رقم", "The price must be a number")
        }
        if about.trimmingCharacters(in: .whitespacesAndNewlines).count < 10 {
            return L.t("اكتب وصف من 10 حروف على الأقل", "Write a description of at least 10 characters")
        }
        if !Self.isBahrainiPhone(contact) {
            return L.t("رقم تواصل بحريني من 8 أرقام (يبدأ بـ 1 أو 3 أو 6 أو 7)", "An 8-digit Bahraini number (starts with 1, 3, 6 or 7)")
        }
        return nil
    }

    /// Is the text empty or only spaces?
    private func isBlank(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Builds the request. A fixed request keeps its id, so it replaces the rejected one.
    func makeRequest(ownerId: String) -> ListingRequest {
        var request = ListingRequest(id: editing?.id ?? UUID().uuidString, ownerId: ownerId, ownerName: businessName,
                                     kind: kind, title: title, area: area,
                                     place: isBlank(place) ? Area.title(for: area) : place, dates: hours,
                                     price: kind == .ad ? 0 : (Fmt.number(from: price) ?? 0),
                                     about: about, contact: contact)
        request.logoURL = editing?.logoURL
        request.createdAt = Date()
        request.start = Calendar.current.startOfDay(for: start)
        if needsEndDate { request.end = Calendar.current.startOfDay(for: end) }
        if needsCapacity { request.capacity = capacity }
        if kind == .gathering {
            request.group = group.rawValue
            request.meetPoint = meetPoint
        }
        if kind == .ad {
            request.adPlacement = placement.rawValue
            request.adDays = adDays
            request.adCost = adCost
            request.end = Calendar.current.date(byAdding: .day, value: adDays - 1, to: Calendar.current.startOfDay(for: start))
        }
        return request
    }
}
