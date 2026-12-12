import SwiftUI

@Observable
class RewardsViewModel {
    var xp = 350
    var showInsufficientXP = false
    var isRedeemed = false
    var voucherCode = ""

    func redeem(cost: Int) {
        showInsufficientXP = false
        isRedeemed = false

        if xp >= cost {
            xp -= cost
            voucherCode = "DIR-\(Int.random(in: 1000...9999))"
            isRedeemed = true
        } else {
            showInsufficientXP = true
        }
    }
}
