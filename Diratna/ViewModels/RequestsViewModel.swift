// Diratna – F9, F11 · Listing requests logic

import Foundation
import Observation

/// Listing requests: shops submit them, admins approve or reject them (with a reason).
@MainActor
@Observable
final class RequestsViewModel {
    var requests: [ListingRequest] = []
    var isLoading = false
    var errorMessage: String?

    private let store = FirestoreService.shared

    /// Ready-made reasons the admin can tap.
    static var rejectReasons: [String] { [
        L.t("المعلومات ناقصة", "Missing information"),
        L.t("الصور مو واضحة", "Photos are unclear"),
        L.t("مكرر مع شي موجود", "Duplicates an existing listing"),
        L.t("مخالف لشروط التطبيق", "Violates app terms"),
        L.t("التواريخ أو الأسعار غلط", "Wrong dates or prices")
    ] }

    /// Loads one shop's requests, or all requests for an admin.
    func load(ownerId: String? = nil) async {
        isLoading = true
        defer { isLoading = false }
        do {
            requests = try await store.fetchRequests(ownerId: ownerId)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// How many requests have this status.
    func count(_ status: ListingRequest.Status) -> Int { requests.filter { $0.status == status }.count }

    /// Shop side: sends a new request, or a rejected one after the shop fixed it.
    /// The logo is uploaded to Cloudinary first.
    func submit(_ request: ListingRequest, imageData: Data?) async -> Bool {
        var request = request
        request.status = .pending
        request.reason = nil
        errorMessage = nil
        do {
            if let imageData, CloudinaryService.isConfigured {
                request.logoURL = try await CloudinaryService.upload(imageData: imageData, folder: "diratna/requests")
            }
            try await store.submitRequest(request)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Admin side: approves the request and publishes it as a new item.
    func approve(_ request: ListingRequest, catalog: CatalogViewModel) async -> Bool {
        errorMessage = nil
        do {
            try await store.approve(requestId: request.id, publishing: makeItem(from: request))
            update(request.id) { $0.status = .approved; $0.reason = nil }
            await catalog.load()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Turns an approved request into an item that users can see.
    private func makeItem(from request: ListingRequest) -> Item {
        let area = Area.find(request.area)
        var item = Item(id: request.itemID, category: request.kind.category,
                        titleAR: request.title, titleEN: request.title,
                        areaAR: request.area, areaEN: area?.en ?? request.area,
                        placeAR: request.place, placeEN: request.place,
                        aboutAR: request.about, aboutEN: request.about,
                        timeAR: request.dates, timeEN: request.dates)
        item.price = request.price
        item.imageURL = request.logoURL
        item.photoName = request.photoName
        item.symbol = request.kind.icon
        item.start = request.start
        if let area {
            item.latitude = area.latitude
            item.longitude = area.longitude
        }
        switch request.kind {
        case .shop:
            break // people just walk in
        case .ad:
            item.end = request.end
            item.adPlacement = request.adPlacement
        case .event, .course:
            item.end = request.end
            item.bookable = true
            item.capacity = request.capacity
        case .gathering:
            // A meetup repeats every week on the weekday of its first date.
            item.weekdays = [Calendar.current.component(.weekday, from: request.start ?? Date())]
            item.bookable = true
            item.capacity = request.capacity
            let group = MeetupGroup(rawValue: request.group ?? "")
            item.groupAR = group?.ar
            item.groupEN = group?.en
            item.meetPointAR = request.meetPoint.isEmpty ? nil : request.meetPoint
        }
        return item
    }

    /// Admin side: reject — a reason is required and is shown to the shop.
    func reject(_ request: ListingRequest, reason: String) async -> Bool {
        errorMessage = nil
        do {
            try await store.reject(requestId: request.id, reason: reason)
            update(request.id) { $0.status = .rejected; $0.reason = reason }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Changes one request in the local list.
    private func update(_ id: String, _ change: (inout ListingRequest) -> Void) {
        if let index = requests.firstIndex(where: { $0.id == id }) { change(&requests[index]) }
    }
}
