// Diratna – F9 · Listing form logic

import Foundation
import Observation
import UIKit

/// State of the "Add your listing" form (F9). Also used to fix a rejected request.
@MainActor
@Observable
final class RequestFormViewModel {
    /// One listing photo: already on Cloudinary (when fixing a rejected request) or just picked.
    struct ListingPhoto: Identifiable {
        let id = UUID()
        var url: String? = nil   // https address on Cloudinary
        var data: Data? = nil    // JPEG picked now, uploaded when the form is sent
    }

    /// Sprint 4 (F8): a listing can have up to five photos; the first one is the cover.
    /// Final polish: while Cloudinary is off the photos are saved inside the request document,
    /// so three smaller copies keep it well under Firestore's 1 MB limit.
    static var maxPhotos: Int { CloudinaryService.isConfigured ? 5 : 3 }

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
    var subType = ""                  // Sprint 4: activities and courses – their type; `otherType` = none of the list
    /// Sprint 4: show the Instagram account from the organizer's account details on the listing page.
    /// Account details are private (privacy policy), so it stays off until the organizer turns it on.
    var showInstagram = false
    var meetPoint = ""
    var parkingPrice = ""             // Sprint 4: empty = no private parking
    var photos: [ListingPhoto] = []   // cover first
    var confirmedHonest = false       // Sprint 4 (F8): the honest listing policy checkbox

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
        subType = old.subType ?? ""
        showInstagram = !old.instagram.isEmpty
        meetPoint = old.meetPoint
        parkingPrice = old.parkingPrice == 0 ? "" : String(old.parkingPrice)
        let oldURLs = old.photoURLs.isEmpty ? [old.logoURL].compactMap { $0 } : old.photoURLs
        photos = oldURLs.prefix(Self.maxPhotos).map { ListingPhoto(url: $0) }
        // Final polish: photos that were saved inside the request come back as picked photos.
        if photos.isEmpty {
            photos = old.photosData.prefix(Self.maxPhotos).compactMap { text in
                Data(base64Encoded: text).map { ListingPhoto(data: $0) }
            }
        }
    }

    // MARK: Photos (F8)

    var canAddPhotos: Bool { photos.count < Self.maxPhotos }

    /// Adds picked photos until the limit of five.
    func add(photoData list: [Data]) {
        for data in list where canAddPhotos { photos.append(ListingPhoto(data: data)) }
    }

    func remove(_ photo: ListingPhoto) { photos.removeAll { $0.id == photo.id } }

    /// Moves the photo to the front, so it becomes the cover.
    func makeCover(_ photo: ListingPhoto) {
        guard let index = photos.firstIndex(where: { $0.id == photo.id }), index > 0 else { return }
        photos.remove(at: index)
        photos.insert(photo, at: 0)
    }

    /// Final polish: the Base64 copies saved with the request when Cloudinary is off.
    /// `uploadPhotos()` fills it; `makeRequest` writes it.
    private(set) var storedPhotos: [String] = []

    /// Uploads the photos that were just picked to Cloudinary, in order, and keeps their addresses.
    /// A photo that is already uploaded is skipped, so trying again after a failure never uploads it twice.
    /// Final polish: with Cloudinary off, the photos are shrunk once more and kept as Base64
    /// inside the request document instead, so they still reach the admin and the listing.
    func uploadPhotos() async throws {
        guard CloudinaryService.isConfigured else {
            var stored: [String] = []
            for photo in photos.prefix(Self.maxPhotos) {
                guard let data = photo.data else { continue }
                // A photo restored from a rejected request is already compressed: its bytes are
                // kept as they are, so fixing a request never costs another round of quality.
                if data.count <= 170_000 {
                    stored.append(data.base64EncodedString())
                    continue
                }
                guard let image = UIImage(data: data) else { continue }
                var small = await PhotoLoader.jpeg(image, maxSide: 900, quality: 0.55)
                // Three Base64 photos must stay well under Firestore's 1 MB document limit,
                // so a photo that is still heavy is shrunk once more (170 KB ≈ 227 KB as Base64).
                if let big = small, big.count > 170_000 {
                    small = await PhotoLoader.jpeg(image, maxSide: 720, quality: 0.4)
                }
                if let big = small, big.count > 170_000 {
                    small = await PhotoLoader.jpeg(image, maxSide: 560, quality: 0.3)
                }
                guard let small else { continue }
                stored.append(small.base64EncodedString())
            }
            storedPhotos = stored
            return
        }
        for id in photos.map(\.id) {
            guard let index = photos.firstIndex(where: { $0.id == id }),
                  photos[index].url == nil, let data = photos[index].data else { continue }
            let url = try await CloudinaryService.upload(imageData: data, folder: "diratna/requests")
            // Look the photo up again: the list may have changed while this one was uploading.
            if let index = photos.firstIndex(where: { $0.id == id }) { photos[index].url = url }
        }
    }

    /// Sprint 3: 8 digits, with or without +973. Landlines start with 1 or 7, mobiles with 3 or 6.
    static func isBahrainiPhone(_ text: String) -> Bool {
        var digits = text.filter(\.isNumber)
        if digits.count == 11, digits.hasPrefix("973") { digits.removeFirst(3) }
        guard digits.count == 8, let first = digits.first else { return false }
        return "1367".contains(first)
    }

    var needsEndDate: Bool { kind == .event || kind == .course }
    var needsCapacity: Bool { kind == .event || kind == .activity || kind == .course || kind == .gathering }
    var adCost: Double { placement.pricePerDay * Double(adDays) }

    /// Sprint 4: the "something else" choice of the type field. It saves no type.
    static let otherType = "other"
    /// The types inside this kind's section (Activities and Courses have them).
    var subTypes: [SubType] { kind.category.subTypes }
    /// Is a type of this kind chosen, or "something else"? A type left from another kind doesn't count.
    var hasValidSubType: Bool { subType == Self.otherType || subTypes.contains { $0.id == subType } }

    /// Sprint 4: an Instagram account name without "@" and spaces, or "" when it is not a valid one.
    nonisolated static func cleanInstagram(_ text: String) -> String {
        let handle = String(text.trimmingCharacters(in: .whitespacesAndNewlines).drop { $0 == "@" })
        return handle.range(of: #"^[A-Za-z0-9._]{1,30}$"#, options: .regularExpression) == nil ? "" : handle
    }

    // MARK: Checks (Sprint 4: one group for each step of the step-by-step form)

    /// The first problem on the "basics" step, in the order of its fields: the names, the price,
    /// the private parking, the description and the contact number.
    var basicsProblem: String? {
        if isBlank(businessName) { return L.t("اكتب اسم المحل أو الجهة", "Enter the shop or organizer name") }
        if isBlank(title) { return L.t("اكتب الاسم الذي يظهر في التطبيق", "Enter the name shown in the app") }
        if !subTypes.isEmpty, !hasValidSubType {
            return kind == .course ? L.t("اختر نوع الدورة", "Choose the course type") : L.t("اختر نوع النشاط", "Choose the activity type")
        }
        // A shop or an ad has no price, and a meetup's price is its bus fee, checked on the meetup step.
        if kind != .ad, kind != .shop, kind != .gathering, !isValidPrice(price) {
            return L.t("يجب أن يكون السعر رقماً", "The price must be a number")
        }
        if kind.offersParking, !isValidPrice(parkingPrice) {
            return L.t("يجب أن يكون سعر الموقف الخاص رقماً", "The private parking price must be a number")
        }
        if about.trimmingCharacters(in: .whitespacesAndNewlines).count < 10 {
            return L.t("اكتب وصفاً من 10 أحرف على الأقل", "Write a description of at least 10 characters")
        }
        if !Self.isBahrainiPhone(contact) {
            return L.t("أدخل رقم تواصل بحرينياً من 8 أرقام (يبدأ بـ 1 أو 3 أو 6 أو 7)", "An 8-digit Bahraini number (starts with 1, 3, 6 or 7)")
        }
        return nil
    }

    /// The first problem on the meetup step: the meeting point and the bus fee. Only meetups have this step.
    var meetupProblem: String? {
        guard kind == .gathering else { return nil }
        if isBlank(meetPoint) { return L.t("اكتب نقطة التجمع", "Enter the meeting point") }
        if !isValidPrice(price) { return L.t("يجب أن تكون رسوم الحافلة رقماً", "The bus fee must be a number") }
        return nil
    }

    /// The first problem on the date step: the dates, then the time.
    var whenProblem: String? {
        // Sprint 3: a new event, course or meetup can't start in the past. (A shop may already be open.)
        if editing == nil, kind != .shop, Calendar.current.startOfDay(for: start) < Calendar.current.startOfDay(for: Date()) {
            return L.t("لا يمكن أن يكون اليوم الأول في الماضي", "The first day can't be in the past")
        }
        if needsEndDate, Calendar.current.startOfDay(for: end) < Calendar.current.startOfDay(for: start) {
            return L.t("يجب ألّا يسبق اليوم الأخير اليوم الأول", "The last day can't be before the first day")
        }
        if isBlank(hours) { return L.t("اكتب الوقت أو ساعات العمل", "Enter the time or opening hours") }
        return nil
    }

    /// The first problem in the whole form, or nil when it can be sent.
    var problem: String? {
        if let problem = basicsProblem ?? meetupProblem ?? whenProblem { return problem }
        // Sprint 4 (F8): the button stays off until the owner confirms the information is true.
        if !confirmedHonest { return L.t("أكّد أن المعلومات صحيحة قبل الإرسال", "Confirm that the information is true before sending") }
        return nil
    }

    /// Empty (free, or no private parking) or a number of 0 or more.
    private func isValidPrice(_ text: String) -> Bool {
        isBlank(text) || (Fmt.number(from: text) ?? -1) >= 0
    }

    /// Is the text empty or only spaces?
    private func isBlank(_ text: String) -> Bool { text.trimmingCharacters(in: .whitespaces).isEmpty }

    /// Builds the request. A fixed request keeps its id, so it replaces the rejected one.
    func makeRequest(ownerId: String, instagram: String = "") -> ListingRequest {
        var request = ListingRequest(id: editing?.id ?? UUID().uuidString, ownerId: ownerId, ownerName: businessName,
                                     kind: kind, title: title, area: area,
                                     place: isBlank(place) ? Area.title(for: area) : place, dates: hours,
                                     price: kind == .ad || kind == .shop ? 0 : (Fmt.number(from: price) ?? 0),
                                     about: about, contact: contact)
        // Only uploaded photos are saved, so call `uploadPhotos()` before this. The first one is the cover.
        request.photoURLs = Array(photos.compactMap(\.url).prefix(Self.maxPhotos))
        request.logoURL = request.photoURLs.first
        // Final polish: with Cloudinary off, the shrunk copies ride inside the request instead.
        if request.photoURLs.isEmpty { request.photosData = storedPhotos }
        // FirestoreService.submitRequest replaces this with the server's own time.
        request.confirmedAt = confirmedHonest ? Date() : nil
        request.createdAt = Date()
        request.start = Calendar.current.startOfDay(for: start)
        if needsEndDate { request.end = Calendar.current.startOfDay(for: end) }
        if needsCapacity { request.capacity = capacity }
        if kind.offersParking { request.parkingPrice = max(0, Fmt.number(from: parkingPrice) ?? 0) }
        // Sprint 4: the type it shows under once approved ("other" is kept, so a fixed request remembers it,
        // and approval files it under the section only), and the organizer's Instagram from their
        // account details, only when they chose to show it on the listing page.
        if !subTypes.isEmpty, hasValidSubType { request.subType = subType }
        request.instagram = showInstagram ? Self.cleanInstagram(instagram) : ""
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
