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
        L.t("الصور غير واضحة", "Photos are unclear"),
        L.t("مكرّر لإعلان موجود", "Duplicates an existing listing"),
        L.t("مخالف لشروط التطبيق", "Violates app terms"),
        L.t("التواريخ أو الأسعار غير صحيحة", "Wrong dates or prices")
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
    /// The photos are already uploaded by then (`RequestFormViewModel.uploadPhotos`).
    func submit(_ request: ListingRequest) async -> Bool {
        var request = request
        request.status = .pending
        request.reason = nil
        errorMessage = nil
        do {
            try await store.submitRequest(request)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    /// Admin side: approves the request and publishes it as a new item.
    /// Sprint 4: `fee` is the price the admin sets. Above 0 it is sent to the organizer to accept and pay;
    /// 0 publishes it straight away.
    func approve(_ request: ListingRequest, fee: Double = 0, catalog: CatalogViewModel) async -> Bool {
        errorMessage = nil
        do {
            try await store.approve(requestId: request.id, publishing: makeItem(from: request), fee: fee)
            update(request.id) {
                $0.status = fee > 0 ? .priced : .approved
                $0.fee = fee
                $0.reason = nil
                $0.declinedFee = nil
            }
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
        // Sprint 4: Cloudinary photos. Final polish: Base64 photos saved inside the request
        // become data: URLs, which the same AsyncImage galleries load.
        let photoURLs = request.photoURLs.isEmpty ? request.dataPhotoURLs : request.photoURLs
        item.imageURL = request.logoURL ?? photoURLs.first
        item.imageURLs = photoURLs
        item.photoName = request.photoName
        item.symbol = request.kind.icon
        item.start = request.start
        item.ownerId = request.ownerId
        item.requestId = request.id
        // Sprint 4: the organizer and their Instagram show on the listing page, and the type puts
        // the listing under its chip inside the section (for example Activities · Football).
        if !request.ownerName.isEmpty {
            item.organizerAR = request.ownerName
            item.organizerEN = request.ownerName
        }
        item.instagram = request.instagram.isEmpty ? nil : request.instagram
        if request.kind.category.subTypes.contains(where: { $0.id == request.subType }) { item.subType = request.subType }
        // Sprint 4: private parking that the visitor adds while booking.
        if request.kind.offersParking { item.parkingPrice = request.parkingPrice }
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
        case .activity:
            // Sprint 4: an activity is open from its first day, with no last day.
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

    /// Sprint 4, organizer side: pays the price (demo) with the chosen method, and the listing goes live.
    func pay(_ request: ListingRequest, method: BookingViewModel.Payment, catalog: CatalogViewModel) async -> Bool {
        errorMessage = nil
        do {
            try await store.payAndPublish(request, method: method)
            update(request.id) {
                $0.status = .approved
                $0.paidAt = Date()
                $0.paymentMethod = method.rawValue
                $0.paidAmount = $0.fee
            }
            await catalog.load()
            return true
        } catch {
            errorMessage = FirestoreService.isPermissionDenied(error)
                ? L.t("تعذّر إتمام الدفع: رفضت قاعدة البيانات الطلب. يُرجى المحاولة لاحقاً أو التواصل مع إدارة ديرتنا.",
                      "The payment couldn't be completed: the database refused it. Please try again later or contact Diratna.")
                : error.localizedDescription
            return false
        }
    }

    /// Sprint 4, organizer side: "the price does not suit me" sends it back to the admin.
    func declinePrice(_ request: ListingRequest) async -> Bool {
        errorMessage = nil
        do {
            try await store.declinePrice(request)
            update(request.id) { $0.declinedFee = $0.fee; $0.status = .pending }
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
