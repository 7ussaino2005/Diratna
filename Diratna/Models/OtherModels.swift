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
    var phone: String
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

    var fullName: String { "\(firstName) \(lastName)" }
    var initials: String { "\(firstName.prefix(1))\(lastName.prefix(1))" }
    var isAdmin: Bool { type == .admin }
    /// The status that counts right now (a restriction with an end date stops by itself).
    var status: AccountStatus { access.current }
    /// False for a restricted or banned account: no booking, reviews, listings, rewards or points.
    var canAct: Bool { status == .active }

    /// Creates the value in the app.
    init(id: String, firstName: String, lastName: String, username: String, email: String, phone: String) {
        self.id = id; self.firstName = firstName; self.lastName = lastName
        self.username = username; self.email = email; self.phone = phone
    }

    /// Builds the value from a Firestore document. Returns nil if a required field is missing.
    init?(id: String, data d: [String: Any]) {
        guard let username = d["username"] as? String else { return nil }
        self.init(id: id,
                  firstName: d["firstName"] as? String ?? "",
                  lastName: d["lastName"] as? String ?? "",
                  username: username,
                  email: d["email"] as? String ?? "",
                  phone: d["phone"] as? String ?? "")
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
    }

    /// The fields saved in Firestore. The Sprint 4 fields are added only when they have a value,
    /// because firestore.rules allow exactly the first ten keys when an account is created.
    var data: [String: Any] {
        var d: [String: Any] = ["firstName": firstName, "lastName": lastName, "username": username, "email": email,
                                "phone": phone, "role": type.rawValue, "points": points, "interests": interests,
                                "saved": saved, "rewards": rewards]
        if let photoURL { d["photoURL"] = photoURL }
        if let hobbyDay { d["hobbyDay"] = hobbyDay; d["hobbyCount"] = hobbyCount }
        return d
    }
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
    var createdAt: Date = Date()

    var code: String { "DR-" + id.prefix(5).uppercased() }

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
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    /// The fields saved in Firestore.
    var data: [String: Any] {
        var d: [String: Any] = ["userId": userId, "itemId": itemId, "itemTitle": itemTitle, "date": Timestamp(date: date),
         "time": time, "people": people, "total": total, "discount": discount, "payment": payment, "createdAt": Timestamp(date: createdAt)]
        if let rewardId { d["rewardId"] = rewardId }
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
        case shop, event, course, gathering, ad
        var id: String { rawValue }
        var title: String {
            switch self {
            case .shop: L.t("محل / مطعم / كافيه", "Shop / restaurant / café")
            case .event: L.t("فعالية", "Event")
            case .course: L.t("دورة", "Course")
            case .gathering: L.t("تجمع", "Meetup")
            case .ad: L.t("إعلان مدفوع", "Paid ad")
            }
        }
        var icon: String {
            switch self {
            case .shop: "storefront"
            case .event: "sparkles"
            case .course: "graduationcap"
            case .gathering: "person.3"
            case .ad: "megaphone"
            }
        }
        var category: ItemCategory {
            switch self {
            case .shop, .ad: .openings
            case .event: .events
            case .course: .courses
            case .gathering: .gatherings
            }
        }
    }

    /// Where the request is in the review.
    enum Status: String {
        case pending, approved, rejected
        var title: String {
            switch self {
            case .pending: L.t("قيد المراجعة", "Under review")
            case .approved: L.t("مقبول", "Approved")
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
    var confirmedAt: Date? = nil      // Sprint 4 (F8): when it was sent with the honest listing box ticked (server time)
    var photoName: String? = nil      // photo inside Assets.xcassets (demo requests)

    /// Id of the item that is published when an admin approves this request.
    var itemID: String { "req-" + id }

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
        group = d["group"] as? String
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
        if let confirmedAt { d["confirmedAt"] = Timestamp(date: confirmedAt) }
        if let photoName { d["photoName"] = photoName }
        if let reason { d["reason"] = reason }
        if let adPlacement { d["adPlacement"] = adPlacement }
        if let group { d["group"] = group }
        if let start { d["start"] = Timestamp(date: start) }
        if let end { d["end"] = Timestamp(date: end) }
        return d
    }
}
