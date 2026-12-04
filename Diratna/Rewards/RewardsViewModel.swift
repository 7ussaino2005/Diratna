import SwiftUI

@Observable
class RewardsViewModel {
    var xp = 350
    var showInsufficientXP = false
    var isRedeemed = false

    func redeem(cost: Int) {
        if xp >= cost {
            xp -= cost
            isRedeemed = true
        } else {
            showInsufficientXP = true
        }
    }
}

