// Diratna – Final polish · Saved outing plans, kept on this phone for each account

import Foundation

/// Reads and writes the outing plans a person saved, as JSON in UserDefaults under their account id,
/// so each account on the phone sees only its own plans. They stay on this phone: the database rules
/// have no place for plans yet (that needs a new rule in firestore.rules).
final class SavedPlanService {
    static let shared = SavedPlanService()

    /// The most plans kept; past that, the oldest (at the end of the list) is dropped.
    static let maxPlans = 50

    private let defaults = UserDefaults.standard

    private func key(_ uid: String) -> String { "savedPlans." + uid }

    /// The person's saved plans, newest first; empty when nothing is stored or the stored data is unreadable.
    func plans(for uid: String) -> [SavedPlan] {
        guard let data = defaults.data(forKey: key(uid)) else { return [] }
        return (try? JSONDecoder().decode([SavedPlan].self, from: data)) ?? []
    }

    /// The stored plans, or a throw when stored data exists but cannot be read. `add` and `delete` start
    /// from this, never from an empty fallback, so unreadable plans are kept as they are instead of
    /// being written over (and lost) by the next save or delete.
    private func storedPlans(for uid: String) throws -> [SavedPlan] {
        guard let data = defaults.data(forKey: key(uid)) else { return [] }
        return try JSONDecoder().decode([SavedPlan].self, from: data)
    }

    /// Puts a plan at the top of the person's list.
    func add(_ plan: SavedPlan, for uid: String) throws {
        var list = try storedPlans(for: uid).filter { $0.id != plan.id }
        list.insert(plan, at: 0)
        try write(Array(list.prefix(Self.maxPlans)), for: uid)
    }

    /// Final polish: a stop was swapped, so the stored copy is replaced in place.
    func update(_ plan: SavedPlan, for uid: String) throws {
        var list = try storedPlans(for: uid)
        guard let index = list.firstIndex(where: { $0.id == plan.id }) else { return }
        list[index] = plan
        try write(list, for: uid)
    }

    func delete(id: String, for uid: String) throws {
        try write(storedPlans(for: uid).filter { $0.id != id }, for: uid)
    }

    private func write(_ plans: [SavedPlan], for uid: String) throws {
        defaults.set(try JSONEncoder().encode(plans), forKey: key(uid))
    }
}
