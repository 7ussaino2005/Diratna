import Foundation
import FirebaseFirestore

// FEATURE 10 – Admin approval
/// A request from a shop or organizer to be listed in the app. Stored in `requests`.
struct ApprovalRequest: Identifiable, Hashable {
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
    var dates: String
    var price: Double
    var about: String
    var contact: String
    var logoURL: String? = nil
    var status: Status = .pending
    var reason: String? = nil
    var adPlacement: String? = nil
    var adDays: Int = 0
    var adCost: Double = 0
    var createdAt: Date = Date()

    init(id: String, ownerId: String, ownerName: String, kind: Kind, title: String, area: String,
         place: String, dates: String, price: Double, about: String, contact: String) {
        self.id = id; self.ownerId = ownerId; self.ownerName = ownerName; self.kind = kind; self.title = title
        self.area = area; self.place = place; self.dates = dates; self.price = price; self.about = about; self.contact = contact
    }

    init?(id: String, data d: [String: Any]) {
        guard let kind = Kind(rawValue: d["kind"] as? String ?? "") else { return nil }
        self.init(id: id, ownerId: d["ownerId"] as? String ?? "", ownerName: d["ownerName"] as? String ?? "",
                  kind: kind, title: d["title"] as? String ?? "", area: d["area"] as? String ?? "",
                  place: d["place"] as? String ?? "", dates: d["dates"] as? String ?? "",
                  price: (d["price"] as? NSNumber)?.doubleValue ?? 0, about: d["about"] as? String ?? "",
                  contact: d["contact"] as? String ?? "")
        logoURL = d["logoURL"] as? String
        status = Status(rawValue: d["status"] as? String ?? "") ?? .pending
        reason = d["reason"] as? String
        adPlacement = d["adPlacement"] as? String
        adDays = d["adDays"] as? Int ?? 0
        adCost = (d["adCost"] as? NSNumber)?.doubleValue ?? 0
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    var data: [String: Any] {
        var d: [String: Any] = ["ownerId": ownerId, "ownerName": ownerName, "kind": kind.rawValue, "title": title,
                                "area": area, "place": place, "dates": dates, "price": price, "about": about,
                                "contact": contact, "status": status.rawValue, "adDays": adDays, "adCost": adCost,
                                "createdAt": Timestamp(date: createdAt)]
        if let logoURL { d["logoURL"] = logoURL }
        if let reason { d["reason"] = reason }
        if let adPlacement { d["adPlacement"] = adPlacement }
        return d
    }
}
