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
    var parkingPrice: Double = 0      // Sprint 4: private parking spot for one car, 0 = no private parking
    // Sprint 4: a priced listing is saved hidden and goes live when its organizer pays.
    var awaitingPayment: Bool = false
    // Sprint 4: the admin hid it from visitors ("Listings" tab). It can be shown again.
    var hidden: Bool = false
    var ownerId: String? = nil        // the organizer who sent the request
    var requestId: String? = nil      // the request it was published from
    var organizerAR: String? = nil    // Sprint 4: who runs it (activity provider or community host)
    var organizerEN: String? = nil
    var instagram: String? = nil      // Sprint 4: the organizer's Instagram account, without "@"
    // Final polish: course extras. What a course includes, its entry requirements, its level,
    // whether it ends with a certificate, and extra bundled photos. Empty on every other item.
    var includesAR: [String] = []
    var includesEN: [String] = []
    var requirementsAR: [String] = []
    var requirementsEN: [String] = []
    var levelAR: String? = nil
    var levelEN: String? = nil
    var certificate: Bool = false
    var photoNames: [String] = []
    var createdAt: Date = Date()

    // MARK: Localised accessors
    var title: String { L.t(titleAR, titleEN) }
    var area: String { L.t(areaAR, areaEN) }
    var organizer: String? { organizerAR.map { L.t($0, organizerEN ?? $0) } }

    /// Sprint 4: the organizer's Instagram account name, or nil when there is no valid one.
    var instagramHandle: String? {
        guard let instagram, instagram.range(of: #"^[A-Za-z0-9._]{1,30}$"#, options: .regularExpression) != nil else { return nil }
        return instagram
    }
    /// The organizer's Instagram page. The made-up demo accounts get no link, because a real stranger
    /// may own an account with the same name.
    var instagramURL: URL? {
        guard let handle = instagramHandle, !SeedData.demoInstagram.contains(handle.lowercased()) else { return nil }
        return URL(string: "https://www.instagram.com/\(handle)/")
    }
    /// Sprint 4: an address may hold a map link pasted into the listing form. A link is not a place name, so it is
    /// left out, and the area is shown when nothing else is left. The link itself is used for directions (`mapLink`).
    var place: String {
        let text = L.t(placeAR, placeEN).withoutLinks
        // A blank address is saved as the area's name, sometimes in the other language: show the area once.
        return text.isEmpty || text == areaAR || text == areaEN ? area : text
    }
    /// Sprint 4: a Google Maps or Apple Maps link saved with the address, for directions to the exact spot the
    /// organizer gave (an approved listing's pin is only the middle of its area). Nil when there is none.
    /// The address is checked first, then a meetup's meeting point.
    var mapLink: URL? {
        for text in [placeEN, placeAR, meetPointEN ?? "", meetPointAR ?? ""] {
            for word in text.linkWords {
                if let url = URL.mapLink(from: word) { return url }
            }
        }
        return nil
    }
    /// Sprint 4: the map buttons open Google Maps: its app when it is installed, otherwise the website.
    /// The organizer's own Google Maps link is used as it is. For an Apple Maps link, the pin or address
    /// inside it is opened in Google Maps instead; otherwise the listing's own coordinates are used.
    func googleMapsURL(directions: Bool) -> URL? {
        if let link = mapLink, link.isGoogleMapsLink { return link }
        let place = mapLink?.appleMapsPlace ?? String(format: "%.6f,%.6f", latitude, longitude)
        return URL.googleMaps(place, directions: directions)
    }
    var about: String { L.t(aboutAR, aboutEN) }
    var time: String { L.t(timeAR, timeEN) }
    var ages: String { L.t(agesAR, agesEN) }
    var group: String? { groupAR.map { L.t($0, groupEN ?? $0) } }
    /// Sprint 4: a map link pasted as the meeting point is left out of the text too (directions use it).
    var meetPoint: String? {
        guard let meetPointAR else { return nil }
        let text = L.t(meetPointAR, meetPointEN ?? meetPointAR).withoutLinks
        return text.isEmpty ? nil : text
    }
    var offer: String? { offerAR.map { L.t($0, offerEN ?? $0) } }
    /// Text such as "Ticketed" or "$$" for items without an exact price.
    var priceNote: String? { priceNoteAR.map { L.t($0, priceNoteEN ?? $0) } }
    // Like the other localised fields, an empty list falls back to the other language.
    var includes: [String] {
        let preferred = L.isArabic ? includesAR : includesEN
        return preferred.isEmpty ? (L.isArabic ? includesEN : includesAR) : preferred
    }
    var requirements: [String] {
        let preferred = L.isArabic ? requirementsAR : requirementsEN
        return preferred.isEmpty ? (L.isArabic ? requirementsEN : requirementsAR) : preferred
    }
    var level: String? { levelAR.map { L.t($0, levelEN ?? $0) } }
    var priceText: String { Fmt.price(price, note: priceNote) }
    /// Sprint 4: where to park, for the places in the guide that have it written down. Nil for the rest.
    var parkingNote: String? {
        switch id {
        case "muharraq-nights":
            return L.t("مجانية بين الجسرين، وحافلة مجانية كل 15 دقيقة. موقف خاص وصف سيارات بحجز مسبق، من 6.600 د.ب.",
                       "Free between the two bridges, with a free bus every 15 minutes. Private parking and valet by booking ahead, from BD 6.600.")
        case "farmers-market":
            return L.t("متوفرة لكنها تزدحم، لذا يُفضّل الذهاب مبكراً.", "Available but it gets busy, so go early.")
        case "bahrain-fort":
            return L.t("في الموقع، بجانب المتحف.", "On site, next to the museum.")
        case "museum-visit":
            return L.t("في المتحف.", "At the museum.")
        case "escape-rooms", "primark":
            return L.t("مواقف المجمع. صف السيارات عند البوابة D: 5 د.ب لأول ساعتين، و3.5 لكل ساعة بعدها.",
                       "Mall parking. Valet at Gate D: BD 5 for the first two hours, then 3.5 for each extra hour.")
        default:
            // The concerts: Fadl & Mohammed Shaker, and André Rieu (not other titles with "ريو").
            let names = (titleAR + " " + titleEN).lowercased()
            if names.contains("شاكر") || names.contains("shaker") || names.contains("أندريه") || names.contains("rieu") {
                return L.t("عامة بجانب حلبة البحرين، وحافلة إلى المدخل. يُختار الموقف المميز عند شراء التذكرة.",
                           "Public parking next to the Bahrain International Circuit, with a bus to the entrance. Premium parking is chosen when you buy the ticket.")
            }
            return nil
        }
    }

    /// Where private parking is booked ahead, the official site's page for it. Nil for the rest.
    var parkingURL: URL? {
        switch id {
        case "muharraq-nights":
            return URL(string: "https://reserve.amakin.bh")
        default:
            // The concerts at Al Dana: premium parking is booked on the amphitheatre's site.
            let names = (titleAR + " " + titleEN).lowercased()
            if names.contains("شاكر") || names.contains("shaker") || names.contains("أندريه") || names.contains("rieu") {
                return URL(string: "https://www.beyonaldana.com.bh/directions-parking")
            }
            return nil
        }
    }

    var seatsLeft: Int { max(0, capacity - joined) }
    /// Items with a capacity of 0 have no seat limit.
    var hasSeatLimit: Bool { capacity > 0 }
    /// F2: shown when the women-only filter is on. Girls' meetups count too.
    var isForWomen: Bool { womenOnly || groupEN == MeetupGroup.girls.en }
    /// F2: shown in Seniors' Corner. Seniors' meetups count too.
    var isForSeniors: Bool { seniorFriendly || groupEN == MeetupGroup.seniors.en }
    var isFull: Bool { hasSeatLimit && seatsLeft == 0 }
    /// Sprint 4: the visitor can add a private parking spot while booking.
    var hasPrivateParking: Bool { parkingPrice > 0 && bookable }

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

    /// The last day has passed. Items read from Firestore are renewed (`renewIfEnded`), so only paid ads can end.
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
            return seatsLeft <= 5 ? (L.t("المقاعد المتبقية: \(seatsLeft)", "Only \(L.plural(seatsLeft, "seat", "seats")) left"), false)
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
        if today >= Calendar.current.startOfDay(for: start) && today <= endDay { return (L.t("يُقام الآن", "Happening now"), true) }
        if today < start { return (L.t("يبدأ \(Fmt.day(start))", "Starts \(Fmt.day(start))"), false) }
        return nil // Sprint 4: no "Ended" badge. Listings renew themselves, and paid ads hide after their last day.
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
        // Final polish: the cover of a Base64-photo listing is saved once, in imageURLs only,
        // so a 3-photo item stays well under Firestore's document limit.
        if imageURL == nil { imageURL = imageURLs.first }
        photoName = d["photoName"] as? String
        includesAR = d["includesAR"] as? [String] ?? []
        includesEN = d["includesEN"] as? [String] ?? []
        requirementsAR = d["requirementsAR"] as? [String] ?? []
        requirementsEN = d["requirementsEN"] as? [String] ?? []
        levelAR = d["levelAR"] as? String
        levelEN = d["levelEN"] as? String
        certificate = d["certificate"] as? Bool ?? false
        photoNames = d["photoNames"] as? [String] ?? []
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
        parkingPrice = (d["parkingPrice"] as? NSNumber)?.doubleValue ?? 0
        awaitingPayment = d["awaitingPayment"] as? Bool ?? false
        hidden = d["hidden"] as? Bool ?? false
        ownerId = d["ownerId"] as? String
        requestId = d["requestId"] as? String
        createdAt = (d["createdAt"] as? Timestamp)?.dateValue() ?? Date()
        organizerAR = d["organizerAR"] as? String
        organizerEN = d["organizerEN"] as? String
        instagram = d["instagram"] as? String
        // Sprint 4: a demo item uploaded before organizers existed gets its organizer from the demo data.
        if organizerAR == nil, let demo = SeedData.organizers[id] {
            organizerAR = demo.ar
            organizerEN = demo.en
            instagram = demo.instagram
        }
        renewIfEnded()
    }

    /// Sprint 4: activities never show as ended. When the last day of a listing has passed, the app keeps it
    /// running until 31 December of next year, so it shows and can be booked again (bookings don't check dates).
    /// The dates saved in Firestore don't change. Paid ads keep their paid days and disappear after the last one.
    private mutating func renewIfEnded() {
        guard adPlacement == nil, hasEnded else { return }
        let calendar = Calendar.current
        end = calendar.date(from: DateComponents(year: calendar.component(.year, from: Date()) + 1, month: 12, day: 31))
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
        if parkingPrice > 0 { d["parkingPrice"] = parkingPrice }
        if awaitingPayment { d["awaitingPayment"] = true }
        if hidden { d["hidden"] = true }
        if let ownerId { d["ownerId"] = ownerId }
        if let requestId { d["requestId"] = requestId }
        if let organizerAR { d["organizerAR"] = organizerAR; d["organizerEN"] = organizerEN ?? organizerAR }
        if let instagram { d["instagram"] = instagram }
        // Final polish: a data: cover equal to the first gallery photo is not saved twice.
        if let imageURL, imageURL != imageURLs.first || !imageURL.hasPrefix("data:") { d["imageURL"] = imageURL }
        if !imageURLs.isEmpty { d["imageURLs"] = imageURLs }
        if let photoName { d["photoName"] = photoName }
        if let priceNoteAR { d["priceNoteAR"] = priceNoteAR; d["priceNoteEN"] = priceNoteEN ?? priceNoteAR }
        if let offerAR { d["offerAR"] = offerAR; d["offerEN"] = offerEN ?? offerAR }
        if let groupAR { d["groupAR"] = groupAR; d["groupEN"] = groupEN ?? groupAR }
        if let meetPointAR { d["meetPointAR"] = meetPointAR; d["meetPointEN"] = meetPointEN ?? meetPointAR }
        if !includesAR.isEmpty { d["includesAR"] = includesAR }
        if !includesEN.isEmpty { d["includesEN"] = includesEN }
        if !requirementsAR.isEmpty { d["requirementsAR"] = requirementsAR }
        if !requirementsEN.isEmpty { d["requirementsEN"] = requirementsEN }
        if let levelAR { d["levelAR"] = levelAR; d["levelEN"] = levelEN ?? levelAR }
        if certificate { d["certificate"] = true }
        if !photoNames.isEmpty { d["photoNames"] = photoNames }
        return d
    }
}

nonisolated private extension String {
    /// Where a web link starts inside this word, or nil. "(https://…", "«www.…»" and "الموقع:https://…" all count;
    /// "Maps." at the end of a sentence does not.
    var linkStart: String.Index? {
        let starts = ["https://", "http://", "www.", "maps.app.goo.gl", "goo.gl/", "maps.google.", "maps.apple"]
        return starts.compactMap { range(of: $0, options: .caseInsensitive)?.lowerBound }.min()
    }

    /// The web links in the text, each from where it starts: "(https://maps.app.goo.gl/…)" gives "https://maps.app.goo.gl/…)".
    var linkWords: [String] {
        split(whereSeparator: \.isWhitespace).map(String.init).compactMap { word in
            word.linkStart.map { String(word[$0...]) }
        }
    }

    /// The text without its web links. What a link leaves behind goes too: commas and dashes at the ends,
    /// doubled dashes, empty brackets, and a lone label such as "Location:" or a pin emoji.
    /// Text without a link comes back as it is.
    var withoutLinks: String {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        let words = trimmed.split(whereSeparator: \.isWhitespace).map(String.init)
        guard words.contains(where: { $0.linkStart != nil }) else { return trimmed }
        let separators = CharacterSet(charactersIn: ",،;:-–—|/·•")
        let brackets = CharacterSet(charactersIn: "()[]{}«»“”‘’\"'<>")
        var kept: [String] = []
        for word in words {
            let rest = word.linkStart.map { String(word[..<$0]) } ?? word // "(https://…" keeps "("
            if rest.isEmpty || rest.unicodeScalars.allSatisfy(brackets.contains) { continue }
            let isSeparator = rest.unicodeScalars.allSatisfy(separators.contains)
            if isSeparator, let last = kept.last, last.unicodeScalars.allSatisfy(separators.contains) { continue }
            kept.append(rest)
        }
        let text = kept.joined(separator: " ").trimmingCharacters(in: separators.union(.whitespacesAndNewlines))
        guard text.contains(where: { $0.isLetter || $0.isNumber }) else { return "" }
        let labels: Set<String> = ["location", "map", "maps", "address", "الموقع", "موقع", "الخريطة", "العنوان", "اللوكيشن", "لوكيشن"]
        return labels.contains(text.lowercased()) ? "" : text
    }
}

private extension URL {
    /// A Google Maps or Apple Maps link made from one link of an address, or nil for any other link:
    /// the app never opens other links that users typed.
    nonisolated static func mapLink(from word: String) -> URL? {
        var text = word.trimmingCharacters(in: CharacterSet(charactersIn: ".,،;:()[]{}«»“”‘’\"'<>؛؟!"))
        if !text.lowercased().hasPrefix("http") { text = "https://" + text }
        // Raw letters (such as Arabic) are encoded here, but escapes already in the link (%20) are kept:
        // `encodingInvalidCharacters` alone would encode their "%" a second time (%2520).
        var allowed = CharacterSet.urlQueryAllowed.union(.urlPathAllowed).union(.urlFragmentAllowed).union(.urlHostAllowed)
        allowed.insert(charactersIn: "%#")
        let encoded = text.addingPercentEncoding(withAllowedCharacters: allowed) ?? text
        guard var parts = URLComponents(string: encoded) ?? URLComponents(string: text, encodingInvalidCharacters: true),
              let host = parts.host?.lowercased() else { return nil }
        // "/maps/../url" or "/maps/%2e%2e/url" would open another Google page, so "." and ".." are refused.
        let segments = parts.path.lowercased().split(separator: "/")
        guard !segments.contains(where: { $0 == "." || $0 == ".." }) else { return nil }
        let isMap: Bool
        switch host {
        case "maps.apple.com", "maps.apple", "maps.app.goo.gl":
            isMap = true
        case "maps.google.com", "maps.google.com.bh":
            isMap = segments.first != "url" // "/url?q=…" sends people on to other sites
        case "goo.gl", "google.com", "www.google.com", "google.com.bh", "www.google.com.bh":
            isMap = segments.first == "maps"
        default:
            isMap = false
        }
        guard isMap else { return nil }
        parts.scheme = "https"
        return parts.url
    }

    /// Sprint 4: true for the Google Maps hosts that `mapLink(from:)` accepts.
    nonisolated var isGoogleMapsLink: Bool {
        let hosts: Set<String> = ["maps.app.goo.gl", "goo.gl", "maps.google.com", "maps.google.com.bh",
                                  "google.com", "www.google.com", "google.com.bh", "www.google.com.bh"]
        return hosts.contains(host()?.lowercased() ?? "")
    }

    /// Sprint 4: the pin ("ll" / "coordinate") or the address inside an Apple Maps link, so the same
    /// place opens in Google Maps. Short links (maps.apple/p/…) carry neither and give nil.
    nonisolated var appleMapsPlace: String? {
        guard let host = host()?.lowercased(), host == "maps.apple.com" || host == "maps.apple",
              let items = URLComponents(url: self, resolvingAgainstBaseURL: false)?.queryItems else { return nil }
        for name in ["ll", "coordinate", "daddr", "address", "q", "name"] {
            let value = items.first { $0.name == name }?.value?
                .replacingOccurrences(of: "+", with: " ")
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            if !value.isEmpty { return value }
        }
        return nil
    }

    /// Sprint 4: a link in the format Google documents ("Maps URLs"): a pin for a search, or the route
    /// for directions. Everything but letters and digits is percent-encoded (commas as %2C, as Google asks).
    nonisolated static func googleMaps(_ place: String, directions: Bool) -> URL? {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        guard let value = place.addingPercentEncoding(withAllowedCharacters: allowed), !value.isEmpty else { return nil }
        return URL(string: directions
            ? "https://www.google.com/maps/dir/?api=1&destination=\(value)"
            : "https://www.google.com/maps/search/?api=1&query=\(value)")
    }
}
