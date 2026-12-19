import SwiftUI

// FEATURE 10 – Admin approval (shop side)

struct ApprovalMyRequestsView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var viewModel = AdminApprovalViewModel()

    var body: some View {
        List(viewModel.requests) { request in
            ApprovalRequestRow(request: request)
            if request.status == .rejected {
                Button(L.t("عدّلت، أرسل مرة ثانية", "I've fixed it, resubmit")) {
                    Task { await viewModel.resubmit(request) }
                }
                .font(.app(13, .semibold))
            }
        }
        .overlay {
            if viewModel.requests.isEmpty && !viewModel.isLoading {
                EmptyStateView(icon: "doc.text", title: L.t("ما أرسلت طلبات للحين", "No requests yet"))
            }
        }
        .navigationTitle(L.t("طلباتي", "My requests"))
        .task { await viewModel.load(ownerId: session.user?.id) }
        .refreshable { await viewModel.load(ownerId: session.user?.id) }
    }
}
