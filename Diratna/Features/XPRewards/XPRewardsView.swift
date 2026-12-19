import SwiftUI

// FEATURE 9 – XP rewards
/// Balance, level progress, how to earn, rewards to redeem, vouchers and history.
struct XPRewardsView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var viewModel = XPRewardsViewModel()

    private var balance: Int { session.user?.points ?? 0 }
    private var lifetime: Int { max(viewModel.lifetime, balance) }

    var body: some View {
        List {
            Section {
                XPLevelCard(balance: balance, lifetime: lifetime)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section(L.t("كيف تجمع النقاط؟", "How to earn points")) {
                ForEach([XPAction.booking, .review, .welcome]) { action in
                    HStack {
                        Image(systemName: action.icon).foregroundStyle(Theme.teal).frame(width: 28)
                        Text(action.title)
                        Spacer()
                        Text("+\(action.points)").font(.app(15, .bold)).foregroundStyle(Theme.success)
                    }
                }
            }

            Section(L.t("المكافآت", "Rewards")) {
                ForEach(XPReward.catalog) { reward in
                    rewardRow(reward)
                }
            }

            if !viewModel.redemptions.isEmpty {
                Section(L.t("قسائمي", "My vouchers")) {
                    ForEach(viewModel.redemptions) { voucher in
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(voucher.title).font(.app(14, .semibold))
                                Text(Fmt.relative(voucher.createdAt)).font(.app(11)).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Text(voucher.code)
                                .font(.system(.callout, design: .monospaced).weight(.bold))
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(Theme.gold.opacity(0.18), in: RoundedRectangle(cornerRadius: 8))
                                .textSelection(.enabled)
                        }
                    }
                }
            }

            Section(L.t("السجل", "History")) {
                if viewModel.history.isEmpty {
                    Text(viewModel.isLoading ? L.t("قاعد يحمّل...", "Loading...") : L.t("ما في حركات للحين", "No activity yet"))
                        .foregroundStyle(Theme.muted)
                }
                ForEach(viewModel.history) { entry in
                    HStack(spacing: 12) {
                        Image(systemName: entry.action.icon)
                            .foregroundStyle(entry.points >= 0 ? Theme.success : Theme.danger)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.action.title).font(.app(14, .medium))
                            if !entry.note.isEmpty { Text(entry.note).font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1) }
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(entry.points >= 0 ? "+\(entry.points)" : "\(entry.points)")
                                .font(.app(14, .bold))
                                .foregroundStyle(entry.points >= 0 ? Theme.success : Theme.danger)
                            Text(Fmt.relative(entry.createdAt)).font(.app(10)).foregroundStyle(Theme.muted)
                        }
                    }
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("النقاط والمكافآت", "Points & rewards"))
        .task { await viewModel.load(uid: session.user?.id) }
        .refreshable { await viewModel.load(uid: session.user?.id) }
        .alert(L.t("تم الاستبدال 🎉", "Redeemed 🎉"),
               isPresented: Binding(get: { viewModel.lastRedemption != nil }, set: { if !$0 { viewModel.lastRedemption = nil } })) {
            Button(L.t("تمام", "OK")) {}
        } message: {
            Text(L.t("كود القسيمة: \(viewModel.lastRedemption?.code ?? "")", "Voucher code: \(viewModel.lastRedemption?.code ?? "")"))
        }
        .alert(L.t("ما صار", "Couldn't redeem"),
               isPresented: Binding(get: { viewModel.errorMessage != nil }, set: { if !$0 { viewModel.errorMessage = nil } })) {
            Button(L.t("تمام", "OK")) {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private func rewardRow(_ reward: XPReward) -> some View {
        let affordable = viewModel.canAfford(reward, balance: balance)
        return HStack(spacing: 12) {
            Image(systemName: reward.icon)
                .foregroundStyle(Theme.teal)
                .frame(width: 40, height: 40)
                .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 3) {
                Text(reward.title).font(.app(14, .semibold))
                Text(L.t("\(reward.cost) نقطة", "\(reward.cost) points")).font(.app(12)).foregroundStyle(Theme.muted)
                if !affordable {
                    ProgressView(value: Double(balance), total: Double(reward.cost)).tint(Theme.gold)
                }
            }
            Spacer()
            Button {
                Task { await viewModel.redeem(reward, session: session) }
            } label: {
                if viewModel.redeeming == reward {
                    ProgressView()
                } else {
                    Text(affordable ? L.t("استبدل", "Redeem") : L.t("مقفول", "Locked"))
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(affordable ? Theme.teal : .gray)
            .disabled(!affordable || viewModel.redeeming != nil)
        }
    }
}

/// Big card with balance and progress to the next level.
struct XPLevelCard: View {
    let balance: Int
    let lifetime: Int

    var body: some View {
        let level = XPLevel.current(for: lifetime)
        let next = XPLevel.next(after: level)
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(level.name, systemImage: level.icon)
                    .font(.app(14, .semibold))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.white.opacity(0.15), in: Capsule())
                Spacer()
                Text(L.t("المستوى \(level.id)", "Level \(level.id)")).font(.app(12)).opacity(0.8)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(L.t("رصيدك", "Your balance")).font(.app(12)).opacity(0.75)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(balance)").font(.app(40, .heavy)).contentTransition(.numericText())
                    Text(L.t("نقطة", "points")).font(.app(14, .semibold)).foregroundStyle(Theme.gold)
                }
            }
            ProgressView(value: XPLevel.progress(for: lifetime)).tint(Theme.gold)
            if let next {
                Text(L.t("باقي \(next.minXP - lifetime) نقطة وتوصل \(next.name)", "\(next.minXP - lifetime) points to \(next.name)"))
                    .font(.app(12)).opacity(0.85)
            } else {
                Text(L.t("وصلت أعلى مستوى!", "You've reached the top level!")).font(.app(12)).opacity(0.85)
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(Theme.headerGradient, in: RoundedRectangle(cornerRadius: 22))
        .accessibilityElement(children: .combine)
    }
}

/// Compact balance card used in the Home header.
struct XPBalanceCard: View {
    let balance: Int
    let lifetime: Int

    var body: some View {
        let level = XPLevel.current(for: lifetime)
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(L.t("رصيدك", "Your balance")).font(.app(12)).opacity(0.75)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(balance)").font(.app(30, .heavy)).contentTransition(.numericText())
                    Text(L.t("نقطة", "points")).font(.app(13, .semibold)).foregroundStyle(Theme.gold)
                }
            }
            Spacer()
            Label(level.name, systemImage: level.icon)
                .font(.app(13, .semibold))
                .foregroundStyle(Theme.gold)
                .padding(.horizontal, 12).padding(.vertical, 9)
                .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
        }
        .padding(16)
        .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 22))
        .foregroundStyle(.white)
    }
}
