// Diratna – Event, activity, course, opening or meetup

import Foundation
import FirebaseFirestore

/// Anything a user can discover: an event, activity, course, new opening or meetup.
/// Stored in the Firestore collection `items`.
struct Item: Identifiable, Hashable {
    var id: String
    var category: ItemCategory
    var titleAR: String
    var titleEN: String
    var areaAR: String
    var areaEN: String
    var placeAR: String
    var placeEN: String
    var aboutAR: String
    var aboutEN: String
    var timeAR: String
    var timeEN: String
    var start: Date?
    var end: Date?
    var weekdays: [Int] = []          // 1 = Sunday ... 7 = Saturday (Calendar weekday). Empty = every day
    var price: Double = 0
    var priceNoteAR: String? = nil    // e.g. "Ticketed"
    var priceNoteEN: String? = nil
    var agesAR: String = "كل الأعمار"
    var agesEN: String = "All ages"
    var audience: Audience = .all
    var womenOnly: Bool = false       // F2: only for women and girls
    var seniorFriendly: Bool = false  // F2: easy for older people (Seniors' Corner)
    var subType: String? = nil
    var symbol: String = "star"       // SF Symbol shown when there is no photo
    var imageURL: String? = nil       // Cloudinary URL (cover)
    var imageURLs: [String] = []      // Sprint 4 (F8): all listing photos, cover first
    var photoName: String? = nil      // photo inside Assets.xcassets (demo items)
    var latitude: Double = 26.2235
    var longitude: Double = 50.5876
    var bookable: Bool = false
    var rating: Double = 0
    var reviewCount: Int = 0
    var isSample: Bool = false
    var offerAR: String? = nil
    var offerEN: String? = nil
    // Meetups only
    var groupAR: String? = nil
    var groupEN: String? = nil
    var capacity: Int = 0
    var joined: Int = 0
    var meetPointAR: String? = nil
    var meetPointEN: String? = nil
    var adPlacement: String? = nil    // "home" or "category" for paid ads
    var createdAt: Date = Date()

    // MARK: Localised accessors
    var title: String { L.t(titleAR, titleEN) }
    var area: String { L.t(areaAR, areaEN) }
    var place: String { L.t(placeAR, placeEN) }
    var about: String { L.t(aboutAR, aboutEN) }
    var time: String { L.t(timeAR, timeEN) }
    var ages: String { L.t(agesAR, agesEN) }
    var group: String? { groupAR.map { L.t($0, groupEN ?? $0) } }
    var meetPoint: String? { meetPointAR.map { L.t($0, meetPointEN ?? $0) } }
    var offer: String? { offerAR.map { L.t($0, offerEN ?? $0) } }
    /// Text such as "Ticketed" or "$$" for items without an exact price.
    var priceNote: String? { priceNoteAR.map { L.t($0, priceNoteEN ?? $0) } }
    var priceText: String { Fmt.price(price, note: priceNote) }
    var seatsLeft: Int { max(0, capacity - joined) }
    /// Items with a capacity of 0 have no seat limit.
    var hasSeatLimit: Bool { capacity > 0 }
    /// F2: shown when the women-only filter is on. Girls' meetups count too.
    var isForWomen: Bool { womenOnly || groupEN == MeetupGroup.girls.en }
    /// F2: shown in Seniors' Corner. Seniors' meetups count too.
    var isForSeniors: Bool { seniorFriendly || groupEN == MeetupGroup.seniors.en }
    var isFull: Bool { hasSeatLimit && seatsLeft == 0 }

    /// Opening hours read from the English time text, e.g. "Daily 8:00 AM – 8:00 PM" gives 8 to 20.
    /// With one time only, such as a meetup, it lasts about three hours. Returns nil if there is no time.
    var openHours: ClosedRange<Int>? {
        let hours = timeEN.matches(of: #/(\d{1,2})(?::\d{2})?\s*(AM|PM)/#).compactMap { match -> Int? in
            guard let hour = Int(match.1), (1...12).contains(hour) else { return nil }
            return hour % 12 + (match.2 == "PM" ? 12 : 0)
        }
        guard let open = hours.first else { return nil }
        guard hours.count > 1 else { return open...(open + 3) }
        return open...(hours[1] > open ? hours[1] : hours[1] + 24) // closes after midnight
    }

    /// Is there at least one hour left to visit at this time? Places with unknown hours, such as museums, are only suggested in the daytime.
    func isOpen(at hour: Int) -> Bool {
        guard let openHours else { return (9...17).contains(hour) }
        return hour >= openHours.lowerBound && hour + 1 <= openHours.upperBound
    }

    /// The last day has passed (events, courses and paid ads).
    var hasEnded: Bool {
        guard let last = end ?? (category == .events || category == .courses ? start : nil) else { return false }
        return Calendar.current.startOfDay(for: last) < Calendar.current.startOfDay(for: Date())
    }

    /// Status badge text shown on cards.
    var status: (text: String, live: Bool)? {
        let today = Calendar.current.startOfDay(for: Date())
        if category == .gatherings {
            if isFull { return (L.t("مكتمل", "Full"), false) }
            if !hasSeatLimit { return (L.t("التسجيل مفتوح", "Registration open"), true) }
            return seatsLeft <= 5 ? (L.t("باقي \(seatsLeft) مقاعد", "Only \(L.plural(seatsLeft, "seat", "seats")) left"), false)
                                  : (L.t("التسجيل مفتوح", "Registration open"), true)
        }
        if category == .openings, let start {
            let days = Calendar.current.dateComponents([.day], from: start, to: today).day ?? 0
            if days < 0 { return (L.t("يفتح \(Fmt.day(start))", "Opens \(Fmt.day(start))"), false) }
            return days <= 30 ? (L.t("جديد", "New"), true) : nil
        }
        guard let start else { return nil }
        let endDay = end ?? start
        if isFull && !hasEnded { return (L.t("مكتمل", "Full"), false) }
        if today >= Calendar.current.startOfDay(for: start) && today <= endDay { return (L.t("شغّال الحين", "Happening now"), true) }
        if today < start { return (L.t("يبدأ \(Fmt.day(start))", "Starts \(Fmt.day(start))"), false) }
        return (L.t("انتهى", "Ended"), false)
    }

    /// Is this item available on a given day? Used by filters and the "Pick for me" feature.
    func isAvailable(on date: Date) -> Bool {
        let cal = Calendar.current
        if !weekdays.isEmpty && !weekdays.contains(cal.component(.weekday, from: date)) { return false }
        if isFull { return false }
        if category == .gatherings { return cal.startOfDay(for: date) >= cal.startOfDay(for: start ?? date) }
        if category == .openings { return (start ?? .distantPast) <= date }
        guard let start else { return true }
        let day = cal.startOfDay(for: date)
        return day >= cal.startOfDay(for: start) && day <= cal.startOfDay(for: end ?? start)
    }

    /// Next date this meetup happens.
    var nextMeetupDate: Date? {
        guard let wd = weekdays.first else { return nil }
        return Calendar.current.nextDate(after: Calendar.current.startOfDay(for: Date()).addingTimeInterval(-1),
                                         matching: DateComponents(weekday: wd), matchingPolicy: .nextTime)
    }

    // MARK: Firestore mapping
    init(id: String, category: ItemCategory, titleAR: String, titleEN: String, areaAR: String, areaEN: String,
         placeAR: String, placeEN: String, aboutAR: String, aboutEN: String, timeAR: String, timeEN: String) {
        self.id = id; self.category = category
        self.titleAR = titleAR; self.titleEN = titleEN
        self.areaAR = areaAR; self.areaEN = areaEN
        self.placeAR = placeAR; self.placeEN = placeEN
        self.aboutAR = aboutAR; self.aboutEN = aboutEN
        self.timeAR = timeAR; self.timeEN = timeEN
    }

    /// Builds an item from a Firestore document. Returns nil if the category is unknown.
    init?(id: String, data d: [String: Any]) {
        guard let cat = ItemCategory(rawValue: d["category"] as? String ?? "") else { return nil }
        self.init(id: id, category: cat,
                  titleAR: d["titleAR"] as? String ?? "", titleEN: d["titleEN"] as? String ?? "",
                  areaAR: d["areaAR"] as? String ?? "", areaEN: d["areaEN"] as? String ?? "",
                  placeAR: d["placeAR"] as? String ?? "", placeEN: d["placeEN"] as? String ?? "",
                  aboutAR: d["aboutAR"] as? String ?? "", aboutEN: d["aboutEN"] as? String ?? "",
                  timeAR: d["timeAR"] as? String ?? "", timeEN: d["timeEN"] as? String ?? "")
        start = (d["start"] as? Timestamp)?.dateValue()
        end = (d["end"] as? Timestamp)?.dateValue()
        weekdays = d["weekdays"] as? [Int] ?? []
        price = (d["price"] as? NSNumber)?.doubleValue ?? 0
        priceNoteAR = d["priceNoteAR"] as? String
        priceNoteEN = d["priceNoteEN"] as? String
        agesAR = d["agesAR"] as? String ?? agesAR
        agesEN = d["agesEN"] as? String ?? agesEN
        audience = Audience(rawValue: d["audience"] as? String ?? "") ?? .all
        womenOnly = d["womenOnly"] as? Bool ?? false
        seniorFriendly = d["seniorFriendly"] as? Bool ?? false
        subType = d["subType"] as? String
        symbol = d["symbol"] as? String ?? symbol
        imageURL = d["imageURL"] as? String
        imageURLs = d["imageURLs"] as? [String] ?? []
        photoName = d["photoName"] as? String
        latitude = (d["latitude"] as? NSNumber)?.doubleValue ?? latitude
        longitude = (d["longitude"] as? NSNumber)?.doubleValue ?? longitude
        bookable = d["bookable"] as? Bool ?? false
        rating = (d["rating"] as? NSNumber)?.doubleValue ?? 0
        reviewCount = d["reviewCount"] as? Int ?? 0
        isSample = d["isSample"] as? Bool ?? false
        offerAR = d["offerAR"] as? String
        offerEN = d["offerEN"] as? String
        groupAR = d["groupAR"] as? String
        groupEN = d["groupEN"] as? String
        capacity = d["capacity"] as? Int ?? 0
        joined = d["joined"] as? Int ?? 0
        meetPointAR = d["meetPointAR"] as? String
        meetPointEN = d["meetPointEN"] as? String
        adPlacement = d["adPlacement"] as? String
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
    }

    /// The fields saved in Firestore.
    var data: [String: Any] {
        var d: [String: Any] = [
            "category": category.rawValue, "titleAR": titleAR, "titleEN": titleEN,
            "areaAR": areaAR, "areaEN": areaEN, "placeAR": placeAR, "placeEN": placeEN,
            "aboutAR": aboutAR, "aboutEN": aboutEN, "timeAR": timeAR, "timeEN": timeEN,
            "weekdays": weekdays, "price": price, "agesAR": agesAR, "agesEN": agesEN,
            "audience": audience.rawValue, "womenOnly": womenOnly, "seniorFriendly": seniorFriendly, "symbol": symbol, "latitude": latitude, "longitude": longitude,
            "bookable": bookable, "rating": rating, "reviewCount": reviewCount, "isSample": isSample,
            "capacity": capacity, "joined": joined, "createdAt": Timestamp(date: createdAt)
        ]
        if let start { d["start"] = Timestamp(date: start) }
        if let end { d["end"] = Timestamp(date: end) }
        if let subType { d["subType"] = subType }
        if let adPlacement { d["adPlacement"] = adPlacement }
        if let imageURL { d["imageURL"] = imageURL }
        if !imageURLs.isEmpty { d["imageURLs"] = imageURLs }
        if let photoName { d["photoName"] = photoName }
        if let priceNoteAR { d["priceNoteAR"] = priceNoteAR; d["priceNoteEN"] = priceNoteEN ?? priceNoteAR }
        if let offerAR { d["offerAR"] = offerAR; d["offerEN"] = offerEN ?? offerAR }
        if let groupAR { d["groupAR"] = groupAR; d["groupEN"] = groupEN ?? groupAR }
        if let meetPointAR { d["meetPointAR"] = meetPointAR; d["meetPointEN"] = meetPointEN ?? meetPointAR }
        return d
    }
}
