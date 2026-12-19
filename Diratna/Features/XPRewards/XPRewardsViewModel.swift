import Foundation
import Observation

// FEATURE 9 – XP rewards
/// State for the XP & rewards screen: balance, level, history and vouchers.
@MainActor
@Observable
final class XPRewardsViewModel {
    var history: [XPTransaction] = []
    var redemptions: [Redemption] = []
    var isLoading = false
    var redeeming: XPReward?
    var lastRedemption: Redemption?
    var errorMessage: String?
    var lifetime = 0

    private let service = XPService.shared

    func load(uid: String?) async {
        guard let uid else { return }
        isLoading = true
        async let historyTask = service.history(uid: uid)
        async let redemptionsTask = service.redemptions(uid: uid)
        async let lifetimeTask = service.lifetimePoints(uid: uid)
        history = await historyTask
        redemptions = await redemptionsTask
        lifetime = await lifetimeTask
        isLoading = false
    }

    /// Redeems a reward and updates the signed-in user's balance.
    func redeem(_ reward: XPReward, session: SessionViewModel) async {
        guard let uid = session.user?.id else { return }
        redeeming = reward
        defer { redeeming = nil }
        do {
            let redemption = try await service.redeem(reward, uid: uid)
            session.user?.points -= reward.cost
            redemptions.insert(redemption, at: 0)
            history.insert(XPTransaction(action: .redeem, points: -reward.cost, note: reward.title), at: 0)
            lastRedemption = redemption
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func canAfford(_ reward: XPReward, balance: Int) -> Bool { balance >= reward.cost }
}
