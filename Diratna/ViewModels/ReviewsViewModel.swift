// Diratna – F4, F8 · Reviews logic

import Foundation
import Observation

/// Reviews of one item and their review summary (F4 and F8).
@MainActor
@Observable
final class ReviewsViewModel {
    var reviews: [Review] = []
    var summary: String?
    var errorMessage: String?
    var isSaving = false

    private let store = FirestoreService.shared

    /// True when the last load failed, so an empty list means "unknown", not "no reviews yet".
    var loadFailed = false

    /// Loads the reviews, then asks for a summary.
    func load(_ item: Item) async {
        do {
            reviews = try await store.fetchReviews(itemId: item.id)
            summary = await AISummaryService.summarize(reviews: reviews, itemTitle: item.title)
            loadFailed = false
        } catch {
            loadFailed = true
            summary = L.t("تعذّر تحميل التعليقات", "Couldn't load the reviews")
        }
    }

    /// Has this user already reviewed the item?
    func hasReview(by uid: String?) -> Bool { reviews.contains { $0.userId == uid } }

    /// Posts a review, then refreshes the item's rating and the user's points.
    func post(rating: Int, text: String, item: Item, session: SessionViewModel, catalog: CatalogViewModel) async -> Bool {
        guard let user = session.user else { return false }
        // F10: the account may have been restricted while the review sheet was open.
        guard user.canAct else { errorMessage = SessionViewModel.restrictedMessage; return false }
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        let review = Review(id: user.id, userId: user.id, userName: user.firstName, rating: rating,
                            text: text.trimmingCharacters(in: .whitespacesAndNewlines))
        do {
            try await store.addReview(review, itemId: item.id)
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
        await catalog.load()
        await session.refreshUser()
        await load(item)
        return true
    }
}
