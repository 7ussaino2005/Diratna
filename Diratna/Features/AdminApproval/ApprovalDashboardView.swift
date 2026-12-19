import SwiftUI

// FEATURE 10 – Admin approval

/// Admins review shop / event / ad requests. Rejecting always requires a reason.
struct ApprovalDashboardView: View {
    @State private var viewModel = AdminApprovalViewModel()
    @State private var filter: ApprovalRequest.Status? = .pending

    private var shown: [ApprovalRequest] {
        guard let filter else { return viewModel.requests }
        return viewModel.requests.filter { $0.status == filter }
    }

    var body: some View {
        List {
            Section {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    statTile(L.t("طلبات جديدة", "New"), viewModel.count(.pending), .orange)
                    statTile(L.t("مقبولة", "Approved"), viewModel.count(.approved), Theme.success)
                    statTile(L.t("مرفوضة", "Rejected"), viewModel.count(.rejected), Theme.danger)
                    statTile(L.t("الكل", "Total"), viewModel.requests.count, Theme.teal)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section {
                Picker(L.t("الحالة", "Status"), selection: $filter) {
                    Text(L.t("جديدة", "New")).tag(ApprovalRequest.Status?.some(.pending))
                    Text(L.t("مقبولة", "Approved")).tag(ApprovalRequest.Status?.some(.approved))
                    Text(L.t("مرفوضة", "Rejected")).tag(ApprovalRequest.Status?.some(.rejected))
                    Text(L.t("الكل", "All")).tag(ApprovalRequest.Status?.none)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            }
            Section {
                ForEach(shown) { request in
                    NavigationLink {
                        ApprovalRequestDetailView(viewModel: viewModel, requestID: request.id)
                    } label: {
                        ApprovalRequestRow(request: request)
                    }
                }
            }
        }
        .overlay {
            if shown.isEmpty && !viewModel.isLoading {
                EmptyStateView(icon: "checkmark.seal", title: L.t("ما في طلبات هني", "No requests here"))
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("لوحة الأدمن", "Admin panel"))
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }

    private func statTile(_ title: String, _ value: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(value)").font(.app(26, .bold)).foregroundStyle(color)
            Text(title).font(.app(12)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
    }
}
