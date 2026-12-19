import SwiftUI

// FEATURE 10 – Admin approval: shared UI

/// Shared row for shop and admin lists.
struct ApprovalRequestRow: View {
    let request: ApprovalRequest

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(request.kind.title, systemImage: request.kind.icon)
                    .font(.app(11, .semibold)).foregroundStyle(Theme.teal)
                Spacer()
                ApprovalStatusPill(status: request.status)
            }
            Text(request.title).font(.app(15, .semibold))
            Text("\(request.ownerName) · \(request.area) · \(Fmt.relative(request.createdAt))")
                .font(.app(12)).foregroundStyle(Theme.muted)
            if request.kind == .ad {
                Text(L.t("\(request.adPlacement ?? "") · \(request.adDays) أيام · \(Fmt.price(request.adCost))",
                         "\(request.adPlacement ?? "") · \(request.adDays) days · \(Fmt.price(request.adCost))"))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
            if request.status == .rejected, let reason = request.reason {
                Label(L.t("سبب الرفض: \(reason)", "Reason: \(reason)"), systemImage: "exclamationmark.bubble")
                    .font(.app(12))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Theme.danger)
            }
        }
        .padding(.vertical, 4)
    }
}

struct ApprovalStatusPill: View {
    let status: ApprovalRequest.Status
    private var color: Color {
        switch status {
        case .pending: .orange
        case .approved: Theme.success
        case .rejected: Theme.danger
        }
    }
    var body: some View {
        Text(status.title)
            .font(.app(11, .bold))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(color.opacity(0.14), in: Capsule())
            .foregroundStyle(color)
    }
}
