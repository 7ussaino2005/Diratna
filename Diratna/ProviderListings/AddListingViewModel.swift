// Diratna – F9 · Logic of the listing form

import Foundation
import Observation

/// The answers in the "Add a Listing" form, and sending them for review.
@MainActor
@Observable
final class AddListingViewModel {
    var kind: ListingRequest.Kind = .event
    var ownerName = ""
    var title = ""
    var area = Area.all[0].id
    var place = ""
    var hours = ""
    var start = Date()
    var end = Date()
    var seats = 20
    var price = ""
    var about = ""
    var contact = ""

    var isSending = false
    var errorMessage: String?

    private let store = FirestoreService.shared

    /// What each user type can add. The Firestore rules check the same list.
    static func kinds(for role: String) -> [ListingRequest.Kind] {
        switch role {
        case "provider": [.shop, .event, .course]
        case "host": [.gathering, .event]
        case "admin": [.shop, .event, .course, .gathering]
        default: [] // Explorer
        }
    }

    /// A shop has no last day and no seats. A meetup has seats but repeats every week.
    var needsEndDate: Bool { kind == .event || kind == .course }
    var needsSeats: Bool { kind != .shop }

    /// The first problem in the form, or nil when it can be sent.
    var problem: String? {
        if isBlank(ownerName) { return L.t("اكتب اسم المحل أو المنظم", "Enter the shop or organizer name") }
        if isBlank(title) { return L.t("اكتب العنوان", "Enter a title") }
        if isBlank(place) { return L.t("اكتب المكان", "Enter the place") }
        if isBlank(hours) { return L.t("اكتب الوقت", "Enter the time") }
        if needsEndDate, end < start { return L.t("آخر يوم لازم يكون بعد أول يوم", "The last day must be after the first day") }
        if !isBlank(price), (Fmt.number(from: price) ?? -1) < 0 { return L.t("السعر لازم يكون رقم", "The price must be a number") }
        if about.count < 10 { return L.t("اكتب وصف من 10 حروف على الأقل", "Write at least 10 characters about it") }
        if contact.filter(\.isNumber).count < 8 { return L.t("اكتب رقم تواصل صحيح", "Enter a valid contact number") }
        return nil
    }

    private func isBlank(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Saves the request as "pending". Returns false if it failed.
    func send(ownerId: String) async -> Bool {
        isSending = true
        defer { isSending = false }
        var request = ListingRequest(id: UUID().uuidString, ownerId: ownerId, ownerName: ownerName, kind: kind,
                                     title: title, area: area, place: place, dates: hours,
                                     price: Fmt.number(from: price) ?? 0, about: about, contact: contact)
        request.start = Calendar.current.startOfDay(for: start)
        if needsEndDate { request.end = Calendar.current.startOfDay(for: end) }
        if needsSeats { request.capacity = seats }
        if kind == .gathering { request.meetPoint = place }
        do {
            try await store.submitRequest(request)
            errorMessage = nil
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
