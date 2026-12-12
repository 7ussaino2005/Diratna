import SwiftUI

struct XPRewardsView: View {
    @State private var vm = RewardsViewModel()

    var body: some View {
        VStack(spacing: 20) {
            Text("XP Rewards")
                .font(.title2)
                .bold()

            VStack {
                Text("Your balance")
                Text("⭐ \(vm.xp) XP")
                    .font(.largeTitle)
                    .bold()
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.teal)
            .foregroundStyle(.white)
            .cornerRadius(15)

            Text("How to earn XP")
                .font(.headline)

            HStack {
                Text("Book +50 XP")
                Text("Review +20 XP")
                Text("Hobby +10 XP")
            }
            .font(.caption)

            Text("Rewards")
                .font(.headline)

            rewardRow(title: "10% off any booking", cost: 200)
            rewardRow(title: "Free museum entry", cost: 300)
            rewardRow(title: "BD 5 off workshops", cost: 500)

            Spacer()
        }
        .padding()
        .tint(.teal)
        .alert("Not Enough XP", isPresented: $vm.showInsufficientXP) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Earn more XP to redeem this reward.")
        }
        .alert("Reward Redeemed", isPresented: $vm.isRedeemed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Voucher code: \(vm.voucherCode)")
        }
    }

    private func rewardRow(title: String, cost: Int) -> some View {
        HStack {
            VStack(alignment: .leading) {
                Text(title)
                Text("\(cost) XP")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Redeem") {
                vm.redeem(cost: cost)
            }
        }
        .padding(10)
    }
}

#Preview {
    XPRewardsView()
}
