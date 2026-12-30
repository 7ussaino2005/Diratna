// Diratna – All Firestore reads and writes

import Foundation
import FirebaseFirestore

/// All reads and writes to Cloud Firestore go through here.
///
/// Collections:
/// - `users/{uid}` (private) and `users/{uid}/hobbies/{id}`
/// - `usernames/{username}` (keeps usernames unique and allows login by username)
/// - `items/{id}` and `items/{id}/reviews/{uid}`
/// - `bookings/{id}`
/// - `requests/{id}`
@MainActor
final class FirestoreService {
    static let shared = FirestoreService()
    private init() {}

    private var db: Firestore { Firestore.firestore() }

    /// Problems we detect ourselves, with a friendly message.
    nonisolated enum StoreError: LocalizedError {
        case notEnoughSeats, alreadyReviewed, rewardNotAvailable, notEnoughPoints

        var errorDescription: String? {
            switch self {
            case .notEnoughSeats: L.t("لا توجد مقاعد كافية", "There aren't enough seats left")
            case .alreadyReviewed: L.t("سبق أن كتبت رأيك في هذا المكان", "You already reviewed this")
            case .rewardNotAvailable: L.t("هذه المكافأة غير متوفرة لديك", "You don't have this reward")
            case .notEnoughPoints: L.t("نقاطك لا تكفي", "You don't have enough points")
            }
        }
    }

    // MARK: Users

    /// Loads one user profile, or nil if it does not exist.
    func fetchUser(uid: String) async throws -> AppUser? {
        let snap = try await db.collection("users").document(uid).getDocument()
        guard let data = snap.data() else { return nil }
        return AppUser(id: uid, data: data)
    }

    /// Saves a new profile and reserves its username in one step, so both succeed or both fail.
    func createUser(_ user: AppUser) async throws {
        let batch = db.batch()
        batch.setData(user.data, forDocument: db.collection("users").document(user.id))
        batch.setData(["uid": user.id, "email": user.email],
                      forDocument: db.collection("usernames").document(user.username))
        try await batch.commit()
    }

    /// Removes fields from the profile, for example the profile photo.
    func clearUserFields(uid: String, _ names: [String]) async throws {
        var changes: [String: Any] = [:]
        for name in names { changes[name] = FieldValue.delete() }
        try await db.collection("users").document(uid).updateData(changes)
    }

    /// Updates only the given profile fields, so points and role are never overwritten.
    func updateUser(uid: String, fields: [String: Any]) async throws {
        try await db.collection("users").document(uid).updateData(fields)
    }

    /// Sprint 4: deletes the signed-in user's own data in one batch: the hobby log, the username and
    /// the profile. Bookings, reviews and listing requests stay. firestore.rules allow it for the owner only.
    func deleteProfile(uid: String, username: String) async throws {
        let userRef = db.collection("users").document(uid)
        let hobbies = try await userRef.collection("hobbies").getDocuments()
        let batch = db.batch()
        for entry in hobbies.documents { batch.deleteDocument(entry.reference) }
        if !username.isEmpty { batch.deleteDocument(db.collection("usernames").document(username)) }
        batch.deleteDocument(userRef)
        try await batch.commit()
    }

    // MARK: Organizer verification (Sprint 4)

    /// Admin: approves an organizer, or rejects them with a reason. firestore.rules check the admin,
    /// the server time and that only these fields change.
    func setOrganizerReview(uid: String, approved: Bool, reason: String, adminId: String) async throws {
        var fields: [String: Any] = ["orgStatus": approved ? "approved" : "rejected",
                                     "orgAt": FieldValue.serverTimestamp(),
                                     "orgBy": adminId,
                                     "orgReason": FieldValue.delete()]
        if !approved { fields["orgReason"] = reason }
        try await updateUser(uid: uid, fields: fields)
    }

    /// Final polish: the admin gives an account another type (explorer, provider or host).
    /// firestore.rules hold the same limits: never the admin's own account, never an admin's
    /// account, and never to admin. Becoming an organizer starts a fresh verification (pending);
    /// becoming an explorer clears the old one. Keep equal to `setsRole()` in firestore.rules.
    func setRole(uid: String, to role: UserType, adminId: String) async throws {
        var fields: [String: Any] = ["role": role.rawValue,
                                     "orgAt": FieldValue.serverTimestamp(),
                                     "orgBy": adminId,
                                     "orgReason": FieldValue.delete()]
        fields["orgStatus"] = role.isOrganizer ? "pending" : FieldValue.delete()
        try await updateUser(uid: uid, fields: fields)
    }

    /// Organizer: saves the activity details and sends them to the admin for review again.
    func resubmitOrganizer(uid: String, details: [String: Any]) async throws {
        try await updateUser(uid: uid, fields: ["details": details, "orgStatus": "pending",
                                                "orgReason": FieldValue.delete(), "orgAt": FieldValue.serverTimestamp()])
    }

    /// Is this username already used by someone?
    func isUsernameTaken(_ username: String) async throws -> Bool {
        try await db.collection("usernames").document(username).getDocument().exists
    }

    /// Lets users log in with their username instead of their email.
    func email(forUsername username: String) async throws -> String? {
        let snap = try await db.collection("usernames").document(username).getDocument()
        return snap.data()?["email"] as? String
    }

    /// Adds or removes an item id in the user's saved list.
    func setSaved(uid: String, itemId: String, saved: Bool) async throws {
        try await updateUser(uid: uid, fields: [
            "saved": saved ? FieldValue.arrayUnion([itemId]) : FieldValue.arrayRemove([itemId])
        ])
    }

    /// Swaps points for a reward. A transaction makes sure the balance is still enough.
    func redeem(_ reward: Reward, uid: String) async throws {
        let userRef = db.collection("users").document(uid)
        let cost = reward.cost, rewardId = reward.id
        try await transaction { transaction in
            let user = try transaction.getDocument(userRef)
            guard (user.data()?["points"] as? Int ?? 0) >= cost else { throw StoreError.notEnoughPoints }
            transaction.updateData(["points": FieldValue.increment(Int64(-cost)),
                                    "rewards.\(rewardId)": FieldValue.increment(Int64(1))], forDocument: userRef)
        }
    }

    // MARK: Accounts and access (admin, F10)

    /// Loads every profile, sorted by name. The rules allow this for admins only.
    func fetchUsers() async throws -> [AppUser] {
        let snap = try await db.collection("users").getDocuments()
        return snap.documents.compactMap { AppUser(id: $0.documentID, data: $0.data()) }
            .sorted { $0.fullName.localizedCaseInsensitiveCompare($1.fullName) == .orderedAscending }
    }

    /// Restricts, bans or restores an account. The time is written by the server and the admin's
    /// id is saved with it, because firestore.rules check both. Fields that no longer apply
    /// (the reason of a lifted restriction, an old end date) are removed.
    func setAccess(uid: String, _ access: AccountAccess, adminId: String) async throws {
        let limited = access.status != .active
        var fields: [String: Any] = ["status": access.status.rawValue,
                                     "statusAt": FieldValue.serverTimestamp(),
                                     "statusBy": adminId,
                                     "statusReasons": FieldValue.delete(),
                                     "statusNote": FieldValue.delete(),
                                     "statusUntil": FieldValue.delete()]
        if limited, !access.reasons.isEmpty { fields["statusReasons"] = access.reasons.map(\.rawValue) }
        if limited, !access.note.isEmpty { fields["statusNote"] = access.note }
        if access.status == .restricted, let until = access.until { fields["statusUntil"] = Timestamp(date: until) }
        try await db.collection("users").document(uid).updateData(fields)
    }

    /// A live copy of one profile: `onChange` runs every time the document changes, for example
    /// when an admin restricts the account. Cancel the returned task to stop listening.
    func watchUser(uid: String, onChange: @escaping (AppUser) -> Void) -> Task<Void, Never> {
        let ref = db.collection("users").document(uid)
        return Task {
            do {
                for try await snap in ref.snapshots {
                    if let data = snap.data(), let user = AppUser(id: uid, data: data) { onChange(user) }
                }
            } catch {
                // The stream ends when the person signs out. The profile on screen stays as it is.
            }
        }
    }

    // MARK: Hobby log

    /// Loads the user's hobby entries, newest first.
    func fetchHobbies(uid: String) async throws -> [HobbyEntry] {
        let snap = try await db.collection("users").document(uid).collection("hobbies")
            .order(by: "date", descending: true).getDocuments()
        return snap.documents.compactMap { HobbyEntry(id: $0.documentID, data: $0.data()) }
    }

    /// Adds one hobby entry. When the entry earned points, the profile's points and its daily
    /// counter (`hobbyDay`, `hobbyCount`) change in the same batch; firestore.rules (`earnsFromHobby`)
    /// accept the points only together with the new entry and only three times a day.
    /// `countToday` is how many entries earned points today, this one included. An entry without
    /// points is written alone and needs no counter.
    func addHobby(_ entry: HobbyEntry, uid: String, countToday: Int? = nil) async throws {
        let userRef = db.collection("users").document(uid)
        let entryRef = userRef.collection("hobbies").document(entry.id)
        guard entry.points > 0, let countToday else {
            try await entryRef.setData(entry.data)
            return
        }
        let batch = db.batch()
        batch.setData(entry.data, forDocument: entryRef)
        batch.updateData(["points": FieldValue.increment(Int64(entry.points)), "lastHobbyId": entry.id,
                          "hobbyDay": HobbyEntry.dayKey(entry.createdAt), "hobbyCount": countToday],
                         forDocument: userRef)
        try await batch.commit()
    }

    /// Deletes one hobby entry.
    func deleteHobby(id: String, uid: String) async throws {
        try await db.collection("users").document(uid).collection("hobbies").document(id).delete()
    }

    /// Makes `entry` the favourite experience and clears the previous favourite, in one batch.
    /// Pass `entry` with `isFavourite` already set (true to choose it, false to remove it).
    func setFavourite(_ entry: HobbyEntry, previousId: String?, uid: String) async throws {
        let hobbies = db.collection("users").document(uid).collection("hobbies")
        let batch = db.batch()
        if let previousId, previousId != entry.id {
            batch.updateData(["isFavourite": false, "favouriteNote": ""], forDocument: hobbies.document(previousId))
        }
        batch.setData(entry.data, forDocument: hobbies.document(entry.id))
        try await batch.commit()
    }

    // MARK: Items

    /// Loads every published item.
    func fetchItems() async throws -> [Item] {
        let snap = try await db.collection("items").getDocuments()
        // Sprint 4: a listing waiting for its organizer to pay is not shown to anyone yet,
        // and a listing the admin hid is not shown to visitors.
        return snap.documents.compactMap { Item(id: $0.documentID, data: $0.data()) }.filter { !$0.awaitingPayment && !$0.hidden }
    }

    /// F9: one listing as it is saved, hidden ones included (`fetchItems` leaves those out).
    func fetchItem(id: String) async throws -> Item? {
        let snap = try await db.collection("items").document(id).getDocument()
        guard let data = snap.data() else { return nil }
        return Item(id: snap.documentID, data: data)
    }

    /// Sprint 4 (demo, admins): every full meetup gets `extra` free seats (its capacity becomes the people who
    /// joined plus `extra`), so people can join it again. Hidden and unpaid listings are left out.
    /// Returns how many meetups changed. firestore.rules let admins update items.
    func addSeatsToFullMeetups(extra: Int) async throws -> Int {
        let snap = try await db.collection("items").getDocuments()
        let full = snap.documents.compactMap { Item(id: $0.documentID, data: $0.data()) }
            .filter { $0.category == .gatherings && $0.isFull && !$0.hidden && !$0.awaitingPayment }
        guard !full.isEmpty else { return 0 }
        let batch = db.batch()
        for item in full {
            batch.updateData(["capacity": item.joined + extra], forDocument: db.collection("items").document(item.id))
        }
        try await batch.commit()
        return full.count
    }

    /// Admin ("Listings" tab): every live listing, hidden ones included, newest first.
    func fetchAllItems() async throws -> [Item] {
        let snap = try await db.collection("items").getDocuments()
        return snap.documents.compactMap { Item(id: $0.documentID, data: $0.data()) }
            .filter { !$0.awaitingPayment }
            .sorted { $0.createdAt > $1.createdAt }
    }

    /// Admin: changes some fields of a listing, for example its name, place, price or `hidden`.
    func updateItem(id: String, fields: [String: Any]) async throws {
        try await db.collection("items").document(id).updateData(fields)
    }

    /// Uploads the demo data (admins only). Ratings are calculated from the demo reviews,
    /// so the numbers always match the reviews people can read.
    /// Loading it again updates the texts and photos, but keeps real seats, reviews and decisions.
    func seedDemoData() async throws {
        let oldItems = Set(try await db.collection("items").getDocuments().documents.map(\.documentID))
        let oldRequests = Set(try await db.collection("requests").getDocuments().documents.map(\.documentID))
        let batch = db.batch()
        for demoItem in SeedData.items {
            if oldItems.contains(demoItem.id) {
                var changes = demoItem.data
                // capacity stays too: "Open seats in full meetups" raises it live, and a
                // re-upload must not shrink it back under the already-joined count.
                for field in ["joined", "rating", "reviewCount", "createdAt", "capacity"] { changes[field] = nil }
                // A field removed from the demo data (like an old end date) is removed in Firestore too.
                if demoItem.start == nil { changes["start"] = FieldValue.delete() }
                if demoItem.end == nil { changes["end"] = FieldValue.delete() }
                if demoItem.priceNoteAR == nil { changes["priceNoteAR"] = FieldValue.delete(); changes["priceNoteEN"] = FieldValue.delete() }
                batch.updateData(changes, forDocument: db.collection("items").document(demoItem.id))
                continue
            }
            var item = demoItem
            let reviews = SeedData.reviews[item.id] ?? []
            item.reviewCount = reviews.count
            item.rating = reviews.isEmpty ? 0 : Double(reviews.map(\.rating).reduce(0, +)) / Double(reviews.count)
            let itemRef = db.collection("items").document(item.id)
            batch.setData(item.data, forDocument: itemRef)
            for review in reviews {
                batch.setData(review.data, forDocument: itemRef.collection("reviews").document("seed-" + review.id))
            }
        }
        // Demo requests that an admin already approved are items now, so they get their photo too.
        for request in SeedData.requests where oldItems.contains(request.itemID) {
            if let photo = request.photoName {
                batch.updateData(["photoName": photo], forDocument: db.collection("items").document(request.itemID))
            }
        }
        for request in SeedData.requests where !oldRequests.contains(request.id) {
            batch.setData(request.data, forDocument: db.collection("requests").document(request.id))
        }
        try await batch.commit()
    }

    // MARK: Reviews

    /// Loads the reviews of an item, newest first.
    func fetchReviews(itemId: String) async throws -> [Review] {
        let snap = try await db.collection("items").document(itemId).collection("reviews")
            .order(by: "createdAt", descending: true).getDocuments()
        return snap.documents.compactMap { Review(id: $0.documentID, data: $0.data()) }
    }

    /// Adds a review, updates the item's average and gives the user points, all in one transaction.
    /// The review id is the user id, so each user can review an item only once.
    func addReview(_ review: Review, itemId: String) async throws {
        let itemRef = db.collection("items").document(itemId)
        let reviewRef = itemRef.collection("reviews").document(review.userId)
        let userRef = db.collection("users").document(review.userId)
        let data = review.data, stars = Double(review.rating), points = Int64(Reward.reviewPoints)
        try await transaction { transaction in
            if try transaction.getDocument(reviewRef).exists { throw StoreError.alreadyReviewed }
            let item = try transaction.getDocument(itemRef).data() ?? [:]
            let count = item["reviewCount"] as? Int ?? 0
            let rating = (item["rating"] as? NSNumber)?.doubleValue ?? 0
            let newRating = (rating * Double(count) + stars) / Double(count + 1)
            transaction.setData(data, forDocument: reviewRef)
            transaction.updateData(["rating": newRating, "reviewCount": count + 1], forDocument: itemRef)
            // firestore.rules use lastReviewItemId to check that the points match a real review.
            transaction.updateData(["points": FieldValue.increment(points), "lastReviewItemId": itemId], forDocument: userRef)
        }
    }

    /// Sprint 4 (points history): the user's own reviews on the given places, with their dates.
    /// The review id is the user id, so each place is one read, all at the same time.
    /// A place without a review, or one that cannot be read, is left out.
    /// A read that fails (for example offline) throws, so its points are never shown as "earlier points".
    func ownReviews(uid: String, itemIds: [String]) async throws -> [(itemId: String, date: Date?)] {
        let refs = itemIds.map { ($0, db.collection("items").document($0).collection("reviews").document(uid)) }
        return try await withThrowingTaskGroup(of: (String, Bool, Date?).self) { group in
            for (itemId, ref) in refs {
                group.addTask {
                    let snap = try await ref.getDocument()
                    guard snap.exists else { return (itemId, false, nil) }
                    return (itemId, true, (snap.data()?["createdAt"] as? Timestamp)?.dateValue())
                }
            }
            var found: [(itemId: String, date: Date?)] = []
            for try await (itemId, exists, date) in group where exists { found.append((itemId, date)) }
            return found
        }
    }

    // MARK: Bookings

    /// Saves a booking, takes the seats, uses the reward and adds points, all in one transaction.
    /// Reading the seats inside the transaction stops two people from booking the last seat.
    func book(_ booking: Booking) async throws {
        let itemRef = db.collection("items").document(booking.itemId)
        let userRef = db.collection("users").document(booking.userId)
        let bookingRef = db.collection("bookings").document(booking.id)
        let rewardId = booking.rewardId, bookingId = booking.id, pointsSpent = booking.pointsSpent
        let data = booking.data, people = booking.people, points = Int64(Reward.bookingPoints)
        try await transaction { transaction in
            let item = try transaction.getDocument(itemRef).data() ?? [:]
            let user = try transaction.getDocument(userRef).data() ?? [:]
            let capacity = item["capacity"] as? Int ?? 0
            let joined = item["joined"] as? Int ?? 0
            if capacity > 0 {
                guard joined + people <= capacity else { throw StoreError.notEnoughSeats }
                transaction.updateData(["joined": joined + people], forDocument: itemRef)
            }
            // firestore.rules use lastBookingId to check that the points match a real booking.
            var userChanges: [String: Any] = ["points": FieldValue.increment(points - Int64(pointsSpent)),
                                              "lastBookingId": bookingId]
            if let rewardId {
                if pointsSpent > 0 {
                    // The reward is paid with points here, in the same transaction as the booking.
                    guard user["points"] as? Int ?? 0 >= pointsSpent else { throw StoreError.notEnoughPoints }
                } else {
                    // A reward redeemed earlier on the rewards screen: one owned unit is used up.
                    let owned = (user["rewards"] as? [String: Int])?[rewardId] ?? 0
                    guard owned > 0 else { throw StoreError.rewardNotAvailable }
                    userChanges["rewards.\(rewardId)"] = owned - 1
                }
            }
            transaction.setData(data, forDocument: bookingRef)
            transaction.updateData(userChanges, forDocument: userRef)
        }
    }

    /// Loads the user's bookings, newest first.
    func fetchBookings(uid: String) async throws -> [Booking] {
        let snap = try await db.collection("bookings").whereField("userId", isEqualTo: uid).getDocuments()
        return snap.documents.compactMap { Booking(id: $0.documentID, data: $0.data()) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    /// Final polish: every booking payment, newest first, for the admin payments screen.
    /// Needs the published rules to let admins read bookings; until then Firestore refuses it.
    func fetchAllBookings() async throws -> [Booking] {
        let snap = try await db.collection("bookings").getDocuments()
        return snap.documents.compactMap { Booking(id: $0.documentID, data: $0.data()) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    // MARK: Listing requests (shops & admin)

    /// Saves a new request, or replaces a rejected one after the shop fixed it.
    func submitRequest(_ request: ListingRequest) async throws {
        var data = request.data
        // Sprint 4 (F8): the time of the honest listing confirmation is written by the server,
        // so it cannot be faked (firestore.rules check it against the server clock).
        if request.confirmedAt != nil { data["confirmedAt"] = FieldValue.serverTimestamp() }
        try await db.collection("requests").document(request.id).setData(data)
    }

    /// Loads requests: one shop's own requests, or all of them for an admin.
    func fetchRequests(ownerId: String? = nil) async throws -> [ListingRequest] {
        var query: Query = db.collection("requests")
        if let ownerId { query = query.whereField("ownerId", isEqualTo: ownerId) }
        let snap = try await query.getDocuments()
        return snap.documents.compactMap { ListingRequest(id: $0.documentID, data: $0.data()) }
            .sorted { $0.createdAt > $1.createdAt }
    }

    /// Publishes the item and marks the request as approved in one step.
    /// Sprint 4: with a price above 0 the item is saved hidden and the request waits for the organizer to pay.
    /// With 0 (free) it goes live straight away, as before.
    func approve(requestId: String, publishing item: Item, fee: Double = 0) async throws {
        var item = item
        item.awaitingPayment = fee > 0
        let batch = db.batch()
        batch.setData(item.data, forDocument: db.collection("items").document(item.id))
        let status: ListingRequest.Status = fee > 0 ? .priced : .approved
        batch.updateData(["status": status.rawValue, "fee": fee,
                          "reason": FieldValue.delete(), "declinedFee": FieldValue.delete()],
                         forDocument: db.collection("requests").document(requestId))
        try await batch.commit()
    }

    /// Rejects a request and saves the reason for the shop.
    /// Sprint 4: also removes the hidden item of an earlier price the organizer did not accept.
    func reject(requestId: String, reason: String) async throws {
        let batch = db.batch()
        batch.deleteDocument(db.collection("items").document("req-" + requestId))
        batch.updateData(["status": ListingRequest.Status.rejected.rawValue, "reason": reason],
                         forDocument: db.collection("requests").document(requestId))
        try await batch.commit()
    }

    /// Sprint 4: the organizer pays the price (demo payment) and the listing goes live.
    /// The method and the amount are saved with the time, for the admin's income page and audits.
    func payAndPublish(_ request: ListingRequest, method: BookingViewModel.Payment) async throws {
        let batch = db.batch()
        batch.updateData(["awaitingPayment": false], forDocument: db.collection("items").document(request.itemID))
        batch.updateData(["status": ListingRequest.Status.approved.rawValue, "paidAt": FieldValue.serverTimestamp(),
                          "paymentMethod": method.rawValue, "paidAmount": request.fee],
                         forDocument: db.collection("requests").document(request.id))
        try await batch.commit()
    }

    /// Sprint 4: the price does not suit the organizer, so the request goes back to the admin.
    func declinePrice(_ request: ListingRequest) async throws {
        try await db.collection("requests").document(request.id)
            .updateData(["status": ListingRequest.Status.pending.rawValue, "declinedFee": request.fee])
    }

    // MARK: Helper

    /// True when Firestore refused a read or write because of the security rules.
    nonisolated static func isPermissionDenied(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == FirestoreErrorDomain && nsError.code == FirestoreErrorCode.permissionDenied.rawValue
    }

    /// The server can't be reached (no internet, or Firestore is down for a moment).
    nonisolated static func isUnavailable(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == NSURLErrorDomain
            || (nsError.domain == FirestoreErrorDomain && nsError.code == FirestoreErrorCode.unavailable.rawValue)
    }

    /// Runs a Firestore transaction and lets us use normal Swift `throw` inside it.
    private nonisolated func transaction(_ work: @escaping @Sendable (Transaction) throws -> Void) async throws {
        _ = try await Firestore.firestore().runTransaction { transaction, errorPointer in
            do {
                try work(transaction)
            } catch let error as StoreError {
                // "invalidArgument" tells Firestore not to retry: trying again won't help.
                errorPointer?.pointee = NSError(domain: FirestoreErrorDomain,
                                                code: FirestoreErrorCode.invalidArgument.rawValue,
                                                userInfo: [NSLocalizedDescriptionKey: error.errorDescription ?? ""])
            } catch {
                errorPointer?.pointee = error as NSError
            }
            return nil
        }
    }
}
