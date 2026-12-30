// Diratna – Final polish · Saved outing plans, kept on this phone for each account

import Foundation

/// Reads and writes the outing plans a person saved, as JSON in UserDefaults under their account id,
/// so each account on the phone sees only its own plans. They stay on this phone: the database rules
/// have no place for plans yet (that needs a new rule in firestore.rules).
final class SavedPlanService {
    static let shared = SavedPlanService()

    /// The most plans kept; the oldest goes first.
    static let maxPlans = 50

    private let defaults = UserDefaults.standard

    private func key(_ uid: String) -> String { "savedPlans." + uid }

    /// The person's saved plans, newest first.
    func plans(for uid: String) -> [SavedPlan] {
        guard let data = defaults.data(forKey: key(uid)),
              let plans = try? JSONDecoder().decode([SavedPlan].self, from: data) else { return [] }
        return plans
    }

    /// Puts a plan at the top of the person's list.
    func add(_ plan: SavedPlan, for uid: String) throws {
        var list = plans(for: uid).filter { $0.id != plan.id }
        list.insert(plan, at: 0)
        try write(Array(list.prefix(Self.maxPlans)), for: uid)
    }

    func delete(id: String, for uid: String) throws {
        try write(plans(for: uid).filter { $0.id != id }, for: uid)
    }

    private func write(_ plans: [SavedPlan], for uid: String) throws {
        defaults.set(try JSONEncoder().encode(plans), forKey: key(uid))
    }
}
