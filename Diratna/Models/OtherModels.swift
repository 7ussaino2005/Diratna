// Diratna – User, booking, review and listing request

import Foundation
import FirebaseFirestore

/// A signed-up user. Stored in `users/{uid}`.
struct AppUser: Identifiable, Hashable {
    var id: String            // Firebase Auth uid
    var firstName: String
    var lastName: String
    var username: String
    var email: String
    var details = AccountDetails() // what this account type was asked at sign-up
    var type: UserType = .explorer // saved as "role"
    var points: Int = 0
    var interests: [String] = []
    var saved: [String] = []  // saved item ids
    var rewards: [String: Int] = [:] // reward id -> how many are ready to use
    // Sprint 4 (F7)
    var photoURL: String? = nil          // profile photo on Cloudinary
    var hobbyDay: String? = nil          // day of the last hobby entry that earned points ("2026-12-25")
    var hobbyCount: Int = 0              // how many entries earned points on that day
    // F10: what the account may do. Only an admin can change it (firestore.rules),
    // so it is read from Firestore but never part of `data`.
    var access = AccountAccess()
    // Sprint 4: the admin's check of an organizer's details. Only an admin approves (firestore.rules).
    var organizerReview = OrganizerReview()

    var fullName: String { "\(firstName) \(lastName)" }
    var initials: String { "\(firstName.prefix(1))\(lastName.prefix(1))" }
    var isAdmin: Bool { type == .admin }
    /// The status that counts right now (a restriction with an end date stops by itself).
    var status: AccountStatus { access.current }
    /// False for a restricted or banned account: no booking, reviews, listings, rewards or points.
    var canAct: Bool { status == .active }
    /// An organizer adds listings only after the admin approves their details. The admin always can.
    var mayAddListings: Bool { isAdmin || (type.isOrganizer && organizerReview.status == .approved) }

    /// Creates the value in the app.
    init(id: String, firstName: String, lastName: String, username: String, email: String) {
        self.id = id; self.firstName = firstName; self.lastName = lastName
        self.username = username; self.email = email
    }

    /// Builds the value from a Firestore document. Returns nil if a required field is missing.
    init?(id: String, data d: [String: Any]) {
        guard let username = d["username"] as? String else { return nil }
        self.init(id: id,
                  firstName: d["firstName"] as? String ?? "",
                  lastName: d["lastName"] as? String ?? "",
                  username: username,
                  email: d["email"] as? String ?? "")
        details = AccountDetails(data: d["details"] as? [String: Any])
        type = UserType(rawValue: d["role"] as? String ?? "") ?? .explorer
        points = d["points"] as? Int ?? 0
        interests = d["interests"] as? [String] ?? []
        saved = d["saved"] as? [String] ?? []
        rewards = d["rewards"] as? [String: Int] ?? [:]
        photoURL = d["photoURL"] as? String
        hobbyDay = d["hobbyDay"] as? String
        hobbyCount = d["hobbyCount"] as? Int ?? 0
        access.status = AccountStatus(rawValue: d["status"] as? String ?? "") ?? .active
        access.reasons = (d["statusReasons"] as? [String] ?? []).compactMap { AccessReason(rawValue: $0) }
        access.note = d["statusNote"] as? String ?? ""
        access.until = (d["statusUntil"] as? Timestamp)?.dateValue()
        access.changedAt = (d["statusAt"] as? Timestamp)?.dateValue()
        access.changedBy = d["statusBy"] as? String
        organizerReview = OrganizerReview(data: d)
    }

    /// The fields saved when the account is created: only keys that firestore.rules allow.
    /// `details` is saved right after, by its own update.
    /// The Sprint 4 fields (photo, hobby counter) are written later, each by its own update.
    var data: [String: Any] {
        ["firstName": firstName, "lastName": lastName, "username": username, "email": email,
         "role": type.rawValue, "points": points, "interests": interests,
         "saved": saved, "rewards": rewards]
    }
}

/// The admin's check of an organizer's details (Sprint 4). Saved as `orgStatus`, `orgReason`, `orgAt`
/// in `users/{uid}`. An organizer with no `orgStatus` is waiting for the admin.
struct OrganizerReview: Hashable {
    enum Status: String {
        case pending, approved, rejected
        var title: String {
            switch self {
            case .pending: L.t("قيد المراجعة", "Under review")
            case .approved: L.t("موثّق", "Verified")
            case .rejected: L.t("مرفوض", "Rejected")
            }
        }
    }

    var status: Status = .pending
    /// Why the admin rejected the details (shown to the organizer).
    var reason = ""
    /// When the details were sent or decided.
    var at: Date?

    init() {}

    init(data d: [String: Any]) {
        status = Status(rawValue: d["orgStatus"] as? String ?? "") ?? .pending
        reason = d["orgReason"] as? String ?? ""
        at = (d["orgAt"] as? Timestamp)?.dateValue()
    }

    var title: String { status.title }
}

/// A confirmed booking or registration. Stored in `bookings`.
struct Booking: Identifiable, Hashable {
    var id: String
    var userId: String
    var itemId: String
    var itemTitle: String
    var date: Date
    var time: String
    var people: Int
    var total: Double
    var discount: Double = 0
    var payment: String = ""
    var rewardId: String? = nil   // the reward used as a discount
    var pointsSpent: Int = 0      // points paid for the reward at booking time; 0 = an owned reward or none
    var parking: Double = 0       // Sprint 4: price of the private parking spot (one car), 0 = none
    var referenceCode: String? = nil // final polish: payment reference such as "DRT-2026-000123"
    var userName: String = ""        // final polish: who booked, for the admin payments screen
    var createdAt: Date = Date()

    var code: String { "DR-" + id.prefix(5).uppercased() }
    /// The payment reference shown on the ticket and in the admin payments list.
    /// Bookings made before references existed keep their short code.
    var reference: String { referenceCode ?? code }

    /// "DRT-2026-000123": built once from the booking id with a fixed hash, so the same booking
    /// always gets the same reference (Swift's own `hashValue` changes between runs).
    static func makeReference(id: String, on date: Date = Date()) -> String {
        let year = PrayerTime.calendar.component(.year, from: date)
        let digits = id.unicodeScalars.reduce(UInt64(5381)) { ($0 &* 33) &+ UInt64($1.value) } % 1_000_000
        return String(format: "DRT-%d-%06d", year, Int(digits))
    }

    /// Creates the value in the app.
    init(id: String, userId: String, itemId: String, itemTitle: String, date: Date, time: String, people: Int, total: Double) {
        self.id = id; self.userId = userId; self.itemId = itemId; self.itemTitle = itemTitle
        self.date = date; self.time = time; self.people = people; self.total = total
    }

    /// Builds the value from a Firestore document. Returns nil if a required field is missing.
    init?(id: String, data d: [String: Any]) {
        guard let userId = d["userId"] as? String, let itemId = d["itemId"] as? String else { return nil }
        self.init(id: id, userId: userId, itemId: itemId,
                  itemTitle: d["itemTitle"] as? String ?? "",
                  date: (d["date"] as? Timestamp)?.dateValue() ?? Date(),
                  time: d["time"] as? String ?? "",
                  people: d["people"] as? Int ?? 1,
                  total: (d["total"] as? NSNumber)?.doubleValue ?? 0)
        discount = (d["discount"] as? NSNumber)?.doubleValue ?? 0
        payment = d["payment"] as? String ?? ""
        rewardId = d["rewardId"] as? String
        pointsSpent = d["pointsSpent"] as? Int ?? 0
        parking = (d["parking"] as? NSNumber)?.doubleValue ?? 0
        referenceCode = d["referenceCode"] as? String
        userName = d["userName"] as? String ?? ""
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    /// The fields saved in Firestore.
    var data: [String: Any] {
        var d: [String: Any] = ["userId": userId, "itemId": itemId, "itemTitle": itemTitle, "date": Timestamp(date: date),
         "time": time, "people": people, "total": total, "discount": discount, "payment": payment, "createdAt": Timestamp(date: createdAt)]
        if let rewardId { d["rewardId"] = rewardId }
        if pointsSpent > 0 { d["pointsSpent"] = pointsSpent }
        if parking > 0 { d["parking"] = parking }
        if let referenceCode { d["referenceCode"] = referenceCode }
        if !userName.isEmpty { d["userName"] = userName }
        return d
    }
}

/// A user review. Stored in `items/{itemId}/reviews`.
struct Review: Identifiable, Hashable {
    var id: String
    var userId: String
    var userName: String
    var rating: Int
    var text: String
    var createdAt: Date = Date()

    /// Creates the value in the app.
    init(id: String, userId: String, userName: String, rating: Int, text: String) {
        self.id = id; self.userId = userId; self.userName = userName; self.rating = rating; self.text = text
    }

    /// Builds the value from a Firestore document. Returns nil if a required field is missing.
    init?(id: String, data d: [String: Any]) {
        guard let text = d["text"] as? String else { return nil }
        self.init(id: id, userId: d["userId"] as? String ?? "", userName: d["userName"] as? String ?? "",
                  rating: d["rating"] as? Int ?? 5, text: text)
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    /// The fields saved in Firestore.
    var data: [String: Any] {
        ["userId": userId, "userName": userName, "rating": rating, "text": text, "createdAt": Timestamp(date: createdAt)]
    }
}

/// A request from a shop or organizer to be listed in the app. Stored in `requests`.
struct ListingRequest: Identifiable, Hashable {
    /// What the shop wants to publish.
    enum Kind: String, CaseIterable, Identifiable {
        case shop, event, activity, course, gathering, ad // Sprint 4: "activity" (horse riding, pitches...)
        var id: String { rawValue }
        var title: String {
            switch self {
            case .shop: L.t("محل / مطعم / مقهى", "Shop / restaurant / café")
            case .event: L.t("فعالية", "Event")
            case .activity: L.t("نشاط", "Activity")
            case .course: L.t("دورة", "Course")
            case .gathering: L.t("تجمع", "Meetup")
            case .ad: L.t("إعلان مدفوع", "Paid ad")
            }
        }
        var icon: String {
            switch self {
            case .shop: "storefront"
            case .event: "sparkles"
            case .activity: "figure.run"
            case .course: "graduationcap"
            case .gathering: "person.3"
            case .ad: "megaphone"
            }
        }
        var category: ItemCategory {
            switch self {
            case .shop, .ad: .openings
            case .event: .events
            case .activity: .activities
            case .course: .courses
            case .gathering: .gatherings
            }
        }

        /// Sprint 4: only events, activities and courses can offer a private parking spot.
        /// Shops are walk-in, ads are not booked, and meetups only charge the bus fee.
        var offersParking: Bool { self == .event || self == .activity || self == .course }
    }

    /// Where the request is in the review.
    /// Sprint 4: `priced` = the admin accepted the listing and set a price; it goes live once the organizer pays.
    enum Status: String {
        case pending, priced, approved, rejected
        var title: String {
            switch self {
            case .pending: L.t("قيد المراجعة", "Under review")
            case .priced: L.t("مقبول، ينتظر الدفع", "Accepted, waiting for payment")
            case .approved: L.t("منشور", "Published")
            case .rejected: L.t("مرفوض", "Rejected")
            }
        }
    }

    var id: String
    var ownerId: String
    var ownerName: String
    var kind: Kind
    var title: String
    var area: String
    var place: String
    var dates: String            // opening hours or time, as text
    var price: Double
    var about: String
    var contact: String
    var logoURL: String? = nil        // cover photo (the first of `photoURLs`)
    var photoURLs: [String] = []      // Sprint 4 (F8): up to 5 photos on Cloudinary, cover first
    /// Final polish: while Cloudinary is off, up to 3 compressed JPEGs live inside the request
    /// itself as Base64, so photos still reach the admin and the published listing.
    var photosData: [String] = []
    /// The Base64 photos as `data:` URLs, so the galleries that show Cloudinary photos show these too.
    var dataPhotoURLs: [String] { photosData.map { "data:image/jpeg;base64," + $0 } }
    /// The photos to show, wherever they live: Cloudinary addresses, or the Base64 copies.
    var displayPhotoURLs: [String] { photoURLs.isEmpty ? dataPhotoURLs : photoURLs }
    var confirmedAt: Date? = nil      // Sprint 4 (F8): when it was sent with the honest listing box ticked (server time)
    var photoName: String? = nil      // photo inside Assets.xcassets (demo requests)

    /// Id of the item that is published when an admin approves this request.
    var itemID: String { "req-" + id }

    /// Sprint 4: the section, and the type inside it, where the listing shows once approved ("Activities · Football").
    var listedUnder: String {
        let section = kind.category.title
        guard let type = kind.category.subTypes.first(where: { $0.id == subType }) else { return section }
        return L.line(section, type.title)
    }

    var status: Status = .pending
    var reason: String? = nil
    var adPlacement: String? = nil
    var adDays: Int = 0
    var adCost: Double = 0
    var start: Date? = nil       // first day
    var end: Date? = nil         // last day
    var capacity: Int = 0        // 0 = no seat limit
    var meetPoint: String = ""   // meetups only
    var group: String? = nil     // meetups only: seniors, girls or youth
    var parkingPrice: Double = 0 // Sprint 4: events, activities and courses – private parking price, 0 = none
    var subType: String? = nil   // Sprint 4: activities and courses – the type it shows under (football, cooking...)
    var instagram = ""           // Sprint 4: the organizer's Instagram account from their profile, without "@"
    var fee: Double = 0             // Sprint 4: the price the admin set to publish it (0 = free)
    var declinedFee: Double? = nil  // Sprint 4: the last price the organizer said does not suit them
    var paidAt: Date? = nil         // Sprint 4: when the organizer paid the price (server time); read only
    var paymentMethod: String? = nil // Sprint 4: how they paid (`BookingViewModel.Payment`); nil for older payments
    var paidAmount: Double? = nil   // Sprint 4: the amount paid, saved with the payment; nil for older payments
    var createdAt: Date = Date()

    /// Creates the value in the app.
    init(id: String, ownerId: String, ownerName: String, kind: Kind, title: String, area: String,
         place: String, dates: String, price: Double, about: String, contact: String) {
        self.id = id; self.ownerId = ownerId; self.ownerName = ownerName; self.kind = kind; self.title = title
        self.area = area; self.place = place; self.dates = dates; self.price = price; self.about = about; self.contact = contact
    }

    /// Builds the value from a Firestore document. Returns nil if a required field is missing.
    init?(id: String, data d: [String: Any]) {
        guard let kind = Kind(rawValue: d["kind"] as? String ?? "") else { return nil }
        self.init(id: id, ownerId: d["ownerId"] as? String ?? "", ownerName: d["ownerName"] as? String ?? "",
                  kind: kind, title: d["title"] as? String ?? "", area: d["area"] as? String ?? "",
                  place: d["place"] as? String ?? "", dates: d["dates"] as? String ?? "",
                  price: (d["price"] as? NSNumber)?.doubleValue ?? 0, about: d["about"] as? String ?? "",
                  contact: d["contact"] as? String ?? "")
        logoURL = d["logoURL"] as? String
        photoURLs = d["photoURLs"] as? [String] ?? []
        photosData = d["photosData"] as? [String] ?? []
        confirmedAt = (d["confirmedAt"] as? Timestamp)?.dateValue()
        photoName = d["photoName"] as? String
        status = Status(rawValue: d["status"] as? String ?? "") ?? .pending
        reason = d["reason"] as? String
        adPlacement = d["adPlacement"] as? String
        adDays = d["adDays"] as? Int ?? 0
        adCost = (d["adCost"] as? NSNumber)?.doubleValue ?? 0
        start = (d["start"] as? Timestamp)?.dateValue()
        end = (d["end"] as? Timestamp)?.dateValue()
        capacity = d["capacity"] as? Int ?? 0
        meetPoint = d["meetPoint"] as? String ?? ""
        subType = d["subType"] as? String
        instagram = d["instagram"] as? String ?? ""
        group = d["group"] as? String
        parkingPrice = (d["parkingPrice"] as? NSNumber)?.doubleValue ?? 0
        fee = (d["fee"] as? NSNumber)?.doubleValue ?? 0
        declinedFee = (d["declinedFee"] as? NSNumber)?.doubleValue
        paidAt = (d["paidAt"] as? Timestamp)?.dateValue()
        paymentMethod = d["paymentMethod"] as? String
        paidAmount = (d["paidAmount"] as? NSNumber)?.doubleValue
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    /// The fields saved in Firestore.
    var data: [String: Any] {
        var d: [String: Any] = ["ownerId": ownerId, "ownerName": ownerName, "kind": kind.rawValue, "title": title,
                                "area": area, "place": place, "dates": dates, "price": price, "about": about,
                                "contact": contact, "status": status.rawValue, "adDays": adDays, "adCost": adCost,
                                "capacity": capacity, "meetPoint": meetPoint,
                                "createdAt": Timestamp(date: createdAt)]
        if let logoURL { d["logoURL"] = logoURL }
        if !photoURLs.isEmpty { d["photoURLs"] = photoURLs }
        if !photosData.isEmpty { d["photosData"] = photosData }
        if let confirmedAt { d["confirmedAt"] = Timestamp(date: confirmedAt) }
        if let photoName { d["photoName"] = photoName }
        if let reason { d["reason"] = reason }
        if let adPlacement { d["adPlacement"] = adPlacement }
        if let group { d["group"] = group }
        if let subType { d["subType"] = subType }
        if !instagram.isEmpty { d["instagram"] = instagram }
        if parkingPrice > 0 { d["parkingPrice"] = parkingPrice }
        if let start { d["start"] = Timestamp(date: start) }
        if let end { d["end"] = Timestamp(date: end) }
        return d
    }
}

// MARK: - Payment of the listing price (Sprint 4)

extension ListingRequest {
    /// The organizer paid the price. It stays paid if the admin later changes the listing's status.
    var isPaid: Bool { paidAt != nil || (status == .approved && fee > 0) }
    /// What the organizer paid: saved with the payment, or the price for payments made before it was saved.
    var amountPaid: Double { paidAmount ?? fee }
    /// When it was paid. Older payments without a time use the day the request was sent.
    var paymentDate: Date { paidAt ?? createdAt }
    /// The payment's reference for the income page and audits, such as "PAY-3F9A2C1B".
    /// It comes from the request id, so it never changes.
    var paymentReference: String {
        "PAY-" + String(id.filter { $0.isLetter || $0.isNumber }.prefix(8)).uppercased()
    }
}
