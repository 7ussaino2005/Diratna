// Diratna – F11 · Admin insights screen (Sprint 4)

import SwiftUI

/// Shows the admin what needs attention first: late requests, then the totals, types and rejection reasons.
struct AdminInsightsView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var viewModel = RequestsViewModel()

    var body: some View {
        if session.user?.isAdmin == true {
            page
        } else {
            // firestore.rules already stop everyone else. This only shows a clear message.
            EmptyStateView(icon: "lock", title: L.t("للمشرفين فقط", "Admins only"))
        }
    }

    private var page: some View {
        let insights = AdminInsights(requests: viewModel.requests)
        return List {
            if insights.total > 0 {
                totals(insights)
                lateRequests(insights)
                kinds(insights)
                reasons(insights)
            }
        }
        .overlay {
            if viewModel.requests.isEmpty {
                if viewModel.isLoading {
                    ProgressView()
                } else if let error = viewModel.errorMessage {
                    EmptyStateView(icon: "wifi.exclamationmark", title: L.t("تعذّر تحميل الطلبات", "Couldn't load requests"), message: error)
                } else {
                    EmptyStateView(icon: "chart.bar", title: L.t("لا توجد طلبات بعد", "No requests yet"))
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("إحصائيات الطلبات", "Request insights"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: insights.shareText).disabled(insights.total == 0)
            }
        }
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }

    // MARK: Sections

    private func totals(_ insights: AdminInsights) -> some View {
        Section(L.t("الملخص", "Summary")) {
            LabeledContent(L.t("نسبة القبول", "Approval rate"), value: insights.approvalRate.map { "\($0)%" } ?? "–")
            LabeledContent(L.t("بانتظار القرار", "Waiting for a decision"), value: "\(insights.waiting.count)")
            LabeledContent(L.t("قيمة الإعلانات المقبولة (تجريبي)", "Approved ads value (demo)"), value: Fmt.price(insights.adValue))
        }
    }

    /// The oldest first, so nobody is forgotten. Tapping one opens the normal review page.
    private func lateRequests(_ insights: AdminInsights) -> some View {
        Section {
            if insights.late.isEmpty {
                Label(L.t("لا توجد طلبات متأخرة", "No late requests"), systemImage: "checkmark.circle")
                    .foregroundStyle(Theme.successText)
            }
            ForEach(insights.late) { request in
                let days = AdminInsights.daysWaiting(request)
                NavigationLink {
                    AdminRequestDetailView(viewModel: viewModel, requestID: request.id)
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(request.title).font(.app(15, .semibold))
                        Text(L.line(request.kind.title, L.t("أيام الانتظار: \(days)", "waiting \(L.plural(days, "day", "days"))")))
                            .font(.app(12)).foregroundStyle(Theme.dangerText)
                    }
                }
            }
        } header: {
            Text(L.t("متأخرة", "Late"))
        } footer: {
            Text(L.t("تنتظر \(AdminInsights.lateAfterDays) أيام أو أكثر", "Waiting \(AdminInsights.lateAfterDays) days or more"))
        }
    }

    private func kinds(_ insights: AdminInsights) -> some View {
        Section(L.t("حسب النوع", "By type")) {
            ForEach(insights.kinds) { row in
                InsightBar(title: row.kind.title, count: row.total, largest: insights.kinds.first?.total ?? 1, color: Theme.teal,
                           detail: L.line(L.t("مقبولة \(row.approved)", "\(row.approved) approved"),
                                          L.t("مرفوضة \(row.rejected)", "\(row.rejected) rejected"),
                                          L.t("تنتظر \(row.pending)", "\(row.pending) waiting")))
            }
        }
    }

    @ViewBuilder private func reasons(_ insights: AdminInsights) -> some View {
        if !insights.reasons.isEmpty {
            Section(L.t("أسباب الرفض", "Rejection reasons")) {
                ForEach(insights.reasons) { row in
                    InsightBar(title: row.title, count: row.count, largest: insights.reasons.first?.count ?? 1, color: Theme.danger)
                }
            }
        }
    }
}

/// A title, a number and a bar compared with the largest number in the section.
private struct InsightBar: View {
    let title: String
    let count: Int
    let largest: Int
    let color: Color
    var detail: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent(title, value: "\(count)")
            ProgressView(value: Double(count), total: Double(max(largest, 1)))
                .tint(color)
                .accessibilityHidden(true)
            if let detail { Text(detail).font(.app(12)).foregroundStyle(Theme.muted) }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// The row that opens the screen. Put it in a Section of the admin panel list.
struct AdminInsightsLink: View {
    var body: some View {
        NavigationLink { AdminInsightsView() } label: {
            Label(L.t("إحصائيات الطلبات", "Request insights"), systemImage: "chart.bar.fill")
        }
    }
}
