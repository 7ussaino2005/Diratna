// Diratna – Final polish · The saved outing plans on Profile

import Foundation
import Observation

/// Profile › Saved plans: the plans this account saved on this phone, newest first.
@MainActor
@Observable
final class SavedPlansViewModel {
    private(set) var plans: [SavedPlan] = []
    var errorMessage: String?

    private let service = SavedPlanService.shared

    func load(uid: String?) {
        guard let uid else {
            plans = []
            return
        }
        plans = service.plans(for: uid)
    }

    func delete(_ plan: SavedPlan, uid: String?) {
        guard let uid else { return }
        do {
            try service.delete(id: plan.id, for: uid)
            plans.removeAll { $0.id == plan.id }
            errorMessage = nil
        } catch {
            errorMessage = L.t("تعذّر حذف الخطة. حاول مرة أخرى.", "The plan couldn't be deleted. Please try again.")
        }
    }
}
