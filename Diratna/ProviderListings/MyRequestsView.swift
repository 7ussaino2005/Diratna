// Diratna – F9 · The provider's own requests

import SwiftUI

/// Every request the user sent, with its status and the reason if it was rejected.
struct MyRequestsView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var requests: [ListingRequest] = []
    @State private var errorMessage: String?
    @State private var isLoading = true

    var body: some View {
        List(requests) { request in
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label(request.kind.title, systemImage: request.kind.icon)
                        .font(.caption.bold()).foregroundStyle(Color.dTeal)
                    Spacer()
                    Text(request.status.title).font(.caption.bold()).foregroundStyle(color(request.status))
                }
                Text(request.title).font(.headline)
                Text(Area.title(for: request.area)).font(.subheadline).foregroundStyle(.secondary)
                if request.status == .rejected, let reason = request.reason {
                    Text(L.t("السبب: \(reason)", "Reason: \(reason)")).font(.footnote).foregroundStyle(Theme.dangerText)
                }
            }
        }
        .overlay {
            if isLoading {
                ProgressView()
            } else if let errorMessage {
                ContentUnavailableView(errorMessage, systemImage: "wifi.exclamationmark")
            } else if requests.isEmpty {
                ContentUnavailableView(L.t("ما أرسلت طلبات للحين", "No requests yet"), systemImage: "doc.text")
            }
        }
        .navigationTitle(L.t("طلباتي", "My Requests"))
        .task { await load() }
        .refreshable { await load() }
    }

    private func color(_ status: ListingRequest.Status) -> Color {
        switch status {
        case .pending: Theme.goldText
        case .approved: Theme.successText
        case .rejected: Theme.dangerText
        }
    }

    private func load() async {
        guard let uid = session.user?.id else { return }
        do {
            requests = try await FirestoreService.shared.fetchRequests(ownerId: uid)
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
