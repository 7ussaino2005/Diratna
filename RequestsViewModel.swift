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

    static var rejectReasons: [String] { [
        L.t("المعلومات ناقصة", "Missing information"),
        L.t("الصور مو واضحة", "Photos are unclear"),
        L.t("مكرر مع شي موجود", "Duplicates an existing listing"),
        L.t("مخالف لشروط التطبيق", "Violates app terms"),
        L.t("التواريخ أو الأسعار غلط", "Wrong dates or prices")
    ] }

    func load(ownerId: String? = nil) async {
        isLoading = true
        defer { isLoading = false }
        requests = (try? await store.fetchRequests(ownerId: ownerId)) ?? []
    }

    func count(_ status: ListingRequest.Status) -> Int { requests.filter { $0.status == status }.count }

    /// Shop side: send a new request (optionally with a logo uploaded to Cloudinary).
    func submit(_ request: ListingRequest, imageData: Data?) async -> Bool {
        var request = request
        if let imageData, CloudinaryService.isConfigured {
            request.logoURL = try? await CloudinaryService.upload(imageData: imageData, folder: "diratna/requests")
        }
        do {
            try await store.submitRequest(request)
            requests.insert(request, at: 0)
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }

    func resubmit(_ request: ListingRequest) async {
        try? await store.updateRequest(id: request.id, status: .pending)
        update(request.id) { $0.status = .pending; $0.reason = nil }
    }

    /// Admin side: approve and publish the listing as a new item.
    func approve(_ request: ListingRequest, catalog: CatalogViewModel) async {
        var item = Item(id: "req-" + request.id, category: request.kind.category,
                        titleAR: request.title, titleEN: request.title,
                        areaAR: request.area, areaEN: request.area,
                        placeAR: request.place, placeEN: request.place,
                        aboutAR: request.about, aboutEN: request.about,
                        timeAR: request.dates, timeEN: request.dates)
        item.price = request.price
        item.imageURL = request.logoURL
        item.symbol = request.kind.icon
        item.bookable = request.kind != .shop && request.kind != .ad
        if request.kind == .shop || request.kind == .ad { item.start = Date() }
        do {
            try await store.saveItem(item)
            try await store.updateRequest(id: request.id, status: .approved)
            update(request.id) { $0.status = .approved }
            await catalog.load()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Admin side: reject — a reason is required and is shown to the shop.
    func reject(_ request: ListingRequest, reason: String) async {
        do {
            try await store.updateRequest(id: request.id, status: .rejected, reason: reason)
            update(request.id) { $0.status = .rejected; $0.reason = reason }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func update(_ id: String, _ change: (inout ListingRequest) -> Void) {
        if let index = requests.firstIndex(where: { $0.id == id }) { change(&requests[index]) }
    }
}
