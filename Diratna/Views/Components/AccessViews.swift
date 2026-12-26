// Diratna – F10 · What a restricted or banned account sees

import SwiftUI

extension AccountStatus {
    /// Green, gold or red: the same colours as the request status pills.
    var color: Color {
        switch self {
        case .active: Theme.successText
        case .restricted: Theme.goldText
        case .banned: Theme.dangerText
        }
    }
}

/// A small coloured label with the account status.
struct AccessPill: View {
    let status: AccountStatus

    var body: some View {
        Text(status.title)
            .font(.app(11, .bold))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(status.color.opacity(0.14), in: Capsule())
            .foregroundStyle(status.color)
    }
}

/// The reason, the start and the end of a restriction or ban, one under the other.
struct AccessFacts: View {
    let access: AccountAccess
    /// Username of the admin who set it. Only the admin panel shows it.
    var setBy: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !access.reasonText.isEmpty { fact(L.t("السبب", "Reason"), access.reasonText) }
            if let date = access.changedAt { fact(L.t("من", "Since"), Fmt.fullDay(date)) }
            if access.status == .restricted {
                fact(L.t("ينتهي", "Ends"), access.until.map { L.line(Fmt.fullDay($0), Fmt.time($0)) } ?? L.t("لين يرفعه الأدمن", "When an admin lifts it"))
            }
            if let setBy { fact(L.t("بواسطة", "Set by"), L.code("@" + setBy)) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func fact(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(title).font(.app(11, .semibold)).foregroundStyle(Theme.muted)
            Text(value).font(.app(14)).foregroundStyle(Theme.ink)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One short line next to a button that is switched off for a restricted account.
struct RestrictedNotice: View {
    let text: String

    var body: some View {
        Label(text, systemImage: AccountStatus.restricted.icon)
            .font(.app(12, .semibold))
            .foregroundStyle(Theme.goldText)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// On the profile of a restricted account: what is switched off, why and until when.
struct RestrictedCard: View {
    let access: AccountAccess

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L.t("حسابك مقيّد", "Your account is restricted"), systemImage: AccountStatus.restricted.icon)
                .font(.app(16, .bold)).foregroundStyle(Theme.goldText)
            Text(L.t("تقدر تتصفح وتحفظ، بس هالأشياء موقوفة:", "You can still browse and save, but these are switched off:"))
                .font(.app(13)).foregroundStyle(Theme.muted)
            VStack(alignment: .leading, spacing: 4) {
                ForEach(AccountStatus.restricted.blocked, id: \.self) { line in
                    Label(line, systemImage: "xmark.circle").font(.app(13))
                }
            }
            Divider()
            AccessFacts(access: access)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.gold.opacity(0.7), lineWidth: 1.5))
    }
}

/// The only screen a banned account sees: the reason, how to reach us, and Log out.
struct BannedView: View {
    @Environment(SessionViewModel.self) private var session

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                Image(systemName: AccountStatus.banned.icon)
                    .font(.system(size: 44, weight: .semibold))
                    .foregroundStyle(Theme.dangerText)
                    .frame(width: 96, height: 96)
                    .background(Theme.danger.opacity(0.12), in: Circle())
                    .accessibilityHidden(true)
                Text(L.t("حسابك محظور", "Your account is banned")).font(.app(24, .bold))
                Text(L.t("ما تقدر تستخدم ديرتنا بهالحساب حالياً. إذا تشوف إن هذا غلط، تواصل معنا.",
                         "You can't use Diratna with this account right now. If you think this is a mistake, contact us."))
                    .font(.app(15)).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                if let access = session.user?.access {
                    AccessFacts(access: access)
                        .padding(16)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                }
                NavigationLink { InfoPageView(kind: .contact) } label: {
                    Label(L.t("تواصل معنا", "Contact us"), systemImage: "envelope")
                }
                .buttonStyle(PrimaryButtonStyle())
                Button(role: .destructive) { session.logout() } label: {
                    Label(L.t("تسجيل الخروج", "Log out"), systemImage: "rectangle.portrait.and.arrow.right")
                        .font(.app(15, .semibold))
                        .foregroundStyle(Theme.dangerText)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: 20))
                }
                .buttonStyle(.plain)
            }
            .padding(24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
        }
        .background(Theme.bg)
    }
}
