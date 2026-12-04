import SwiftUI

struct XPRewardsView: View {
    @State private var xp = 350

    var body: some View {
        VStack(spacing: 20) {
            Text("XP Rewards")
                .font(.title2)
                .bold()

            VStack {
                Text("Your balance")
                Text("⭐ \(xp) XP")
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

            HStack {
                Text("10% off any booking")
                Spacer()
                Button("Redeem") {
                    xp -= 200
                }
                .disabled(xp < 200)
            }

            Spacer()
        }
        .padding()
        .tint(.teal)
    }
}

#Preview {
    XPRewardsView()
}
