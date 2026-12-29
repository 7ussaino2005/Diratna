// Diratna – Final polish · Admin: confidential reports about activities

import SwiftUI

/// Admin: every report, filtered by status. Opening one shows the report, the activity, who sent it
/// (only admins can see that) and the decision, with the penalty policy from the terms of use.
struct AdminReportsView: View {
    @State private var viewModel = AdminReportsViewModel()

    var body: some View {
        List {
            Section {
                Picker(L.t("عرض", "Show"), selection: $viewModel.filter) {
                    Text(L.t("كل البلاغات (\(viewModel.count(nil)))", "All reports (\(viewModel.count(nil)))"))
                        .tag(ActivityReport.Status?.none)
                    ForEach(ActivityReport.Status.allCases) { status in
                        Text("\(status.title) (\(viewModel.count(status)))").tag(Optional(status))
                    }
                }
            } footer: {
                Text(L.t("البلاغات سرّية: لا يراها إلا المشرفون، ولا يُكشف المُبلِّغ للمنظّم.",
                         "Reports are confidential: only admins see them, and the reporter is never shown to the organizer."))
            }

            Section {
                if viewModel.shown.isEmpty && !viewModel.isLoading {
                    if let problem = viewModel.errorMessage {
                        Text(problem).foregroundStyle(Theme.dangerText)
                    } else {
                        Text(viewModel.filter == .pending ? L.t("لا توجد بلاغات بانتظار المراجعة", "No reports are waiting for review")
                                                          : L.t("لا توجد بلاغات هنا", "No reports here"))
                            .foregroundStyle(Theme.muted)
                    }
                }
                ForEach(viewModel.shown) { report in
                    NavigationLink(value: ReportRoute(id: report.id)) {
                        ReportRow(report: report)
                    }
                }
            }
        }
        // A link by value: after a decision the report leaves the "Pending" list, and its page
        // stays open (with "Decision saved") instead of closing by itself.
        .navigationDestination(for: ReportRoute.self) { route in
            AdminReportDetailView(viewModel: viewModel, reportID: route.id)
        }
        .font(.app(15))
        .navigationTitle(L.t("البلاغات", "Reports"))
        .overlay { if viewModel.isLoading && viewModel.reports.isEmpty { ProgressView() } }
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }
}

/// One report in the list: reason, activity, date and status.
private struct ReportRow: View {
    let report: ActivityReport

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: report.reason.icon)
                .font(.app(16, .semibold))
                .foregroundStyle(report.status.colors.text)
                .frame(width: 42, height: 42)
                .background(report.status.colors.fill.opacity(0.15), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(report.activityTitle).font(.app(15, .semibold)).lineLimit(1)
                Text(report.reason.title).font(.app(12)).foregroundStyle(Theme.muted)
                Text(Fmt.relative(report.createdAt)).font(.app(11)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 6)
            ReportStatusPill(status: report.status)
        }
        .padding(.vertical, 2)
    }
}

/// The report's status as a small coloured label.
struct ReportStatusPill: View {
    let status: ActivityReport.Status

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: status.icon).accessibilityHidden(true)
            Text(status.title)
        }
        .font(.app(12, .semibold))
        .foregroundStyle(status.colors.text)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(status.colors.fill.opacity(0.15), in: Capsule())
        .fixedSize()
    }
}

// MARK: - One report

/// Admin: the report, the activity and its state, the reporter (admins only), earlier penalties,
/// and the decision. Saving applies the penalty to the listing at once.
struct AdminReportDetailView: View {
    let viewModel: AdminReportsViewModel
    let reportID: String

    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @State private var reporter: AppUser?
    @State private var reporterLoaded = false
    @State private var reporterFailed = false
    /// The listing as it is saved, hidden or suspended ones included.
    @State private var listing: Item?
    @State private var listingLoaded = false
    @State private var listingFailed = false
    @State private var decision: ActivityReport.Status?
    @State private var penalty: ActivityReport.Penalty = .warning
    /// The choices are set from the report once, so coming back to this page keeps what the admin picked.
    @State private var didSetChoices = false
    @State private var confirm = false
    @State private var saving = false
    @State private var saved = false

    private var report: ActivityReport? { viewModel.report(id: reportID) }
    /// The listing was read and is gone, so it can't be suspended or removed now.
    private var listingMissing: Bool { listingLoaded && !listingFailed && listing == nil }
    /// With the listing gone only a warning is offered, plus the penalty saved before,
    /// so the page shows the record as it is.
    private var penaltyChoices: [ActivityReport.Penalty] {
        guard listingMissing else { return [.warning, .suspension, .removal] }
        let saved = report?.penalty ?? .none
        return saved == .suspension || saved == .removal ? [.warning, saved] : [.warning]
    }
    /// The same decision as the saved one. Saving it again would only move its date,
    /// restart a suspension or hide a listing the admin brought back.
    private var unchanged: Bool {
        guard let report, report.status != .pending else { return false }
        return decision == report.status && (decision != .actionTaken || penalty == report.penalty)
    }

    var body: some View {
        Group {
            if let report {
                content(report)
            } else {
                ContentUnavailableView(L.t("لم يُعثر على البلاغ", "Report not found"), systemImage: "flag.slash")
            }
        }
        .navigationTitle(L.t("بلاغ", "Report"))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: reportID) { await load() }
    }

    private func content(_ report: ActivityReport) -> some View {
        Form {
            reportSection(report)
            activitySection(report)
            reporterSection(report)
            historySection(report)
            decisionSection(report)
        }
        .font(.app(15))
        .confirmationDialog(confirmTitle, isPresented: $confirm, titleVisibility: .visible) {
            Button(L.t("نعم، احفظ القرار", "Yes, save the decision"), role: penalty == .removal ? .destructive : nil) {
                Task { await save(report) }
            }
            Button(L.t("إلغاء", "Cancel"), role: .cancel) {}
        } message: {
            Text(penalty.explanation)
        }
        .alert(L.t("حُفظ القرار", "Decision saved"), isPresented: $saved) {
            Button(L.t("حسناً", "OK")) {}
        }
    }

    // MARK: Sections

    private func reportSection(_ report: ActivityReport) -> some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: report.reason.icon)
                    .font(.app(18, .semibold))
                    .foregroundStyle(report.status.colors.text)
                    .frame(width: 46, height: 46)
                    .background(report.status.colors.fill.opacity(0.15), in: Circle())
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text(report.reason.title).font(.app(17, .bold))
                    Text(L.line(Fmt.fullDay(report.createdAt), Fmt.time(report.createdAt)))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 6)
                ReportStatusPill(status: report.status)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(L.t("ما كتبه المُبلِّغ", "What the reporter wrote")).font(.app(12, .semibold)).foregroundStyle(Theme.muted)
                Text(report.details.isEmpty ? L.t("لم يكتب تفاصيل.", "No details written.") : report.details)
                    .font(.app(15))
                    .foregroundStyle(report.details.isEmpty ? Theme.muted : Theme.ink)
                    .textSelection(.enabled)
            }
            .padding(.vertical, 2)
            LabeledContent(L.t("رقم البلاغ", "Report ID")) {
                Text(report.id).font(.system(size: 12, design: .monospaced)).lineLimit(1).truncationMode(.middle)
                    .textSelection(.enabled)
            }
            if report.isSample {
                Text(L.t("بلاغ تجريبي من البيانات التجريبية.", "A sample report from the demo data."))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
        }
    }

    private func activitySection(_ report: ActivityReport) -> some View {
        Section(L.t("النشاط", "Activity")) {
            if let listing {
                HStack(spacing: 12) {
                    ItemThumb(item: listing, corner: 10).frame(width: 52, height: 52).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(listing.title).font(.app(15, .semibold)).lineLimit(2)
                        Text(L.line(listing.category.title, listing.area)).font(.app(12)).foregroundStyle(Theme.muted)
                    }
                }
                .accessibilityElement(children: .combine)
                if let organizer = listing.organizer {
                    LabeledContent(L.t("المنظّم", "Organizer"), value: organizer)
                }
                LabeledContent(L.t("حالة الإعلان", "Listing status")) {
                    let state = listingState(listing)
                    Text(state.text).fontWeight(.semibold).foregroundStyle(state.color)
                }
                if catalog.item(id: listing.id) != nil {
                    NavigationLink(L.t("فتح صفحة النشاط", "Open the activity page")) {
                        ItemDetailView(itemID: listing.id)
                    }
                }
            } else if listingFailed {
                Text(L.t("تعذّر تحميل الإعلان. تحقّق من الاتصال.", "Couldn't load the listing. Check your connection."))
                    .foregroundStyle(Theme.dangerText)
                Button(L.t("حاول مرة أخرى", "Try again")) { Task { await loadListing(report) } }
                    .frame(minHeight: 44)
            } else if listingLoaded {
                Text(L.line(report.activityTitle, L.t("الإعلان غير موجود الآن", "The listing no longer exists")))
                    .foregroundStyle(Theme.muted)
            } else {
                ProgressView().frame(maxWidth: .infinity)
            }
        }
    }

    private func reporterSection(_ report: ActivityReport) -> some View {
        Section {
            if let reporter {
                HStack(spacing: 12) {
                    ProfileAvatar(user: reporter, size: 40).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(reporter.fullName).font(.app(15, .semibold))
                        Text(L.line(reporter.type.title, reporter.email)).font(.app(12)).foregroundStyle(Theme.muted)
                            .lineLimit(1).truncationMode(.middle)
                    }
                }
                .accessibilityElement(children: .combine)
            } else if reporterFailed {
                Text(L.t("تعذّر تحميل الحساب. تحقّق من الاتصال.", "Couldn't load the account. Check your connection."))
                    .foregroundStyle(Theme.dangerText)
                Button(L.t("حاول مرة أخرى", "Try again")) { Task { await loadReporter(report) } }
                    .frame(minHeight: 44)
            } else if reporterLoaded {
                Text(report.isSample ? L.t("حساب تجريبي (بيانات تجريبية)", "A sample account (demo data)")
                                     : L.t("الحساب غير موجود، ربما حُذف.", "Account not found. It may have been deleted."))
                    .foregroundStyle(Theme.muted)
            } else {
                ProgressView().frame(maxWidth: .infinity)
            }
        } header: {
            Text(L.t("المُبلِّغ (للمشرفين فقط)", "Reporter (admins only)"))
        } footer: {
            Text(L.t("لا يُعرض اسم المُبلِّغ للمنظّم ولا لأي مستخدم آخر.",
                     "The reporter's name is never shown to the organizer or to other users."))
        }
    }

    private func historySection(_ report: ActivityReport) -> some View {
        let earlier = viewModel.earlierPenalties(for: report)
        let recommended = viewModel.recommendedPenalty(for: report)
        return Section {
            if earlier.isEmpty {
                Text(report.providerId.isEmpty ? L.t("لا مخالفات سابقة على هذا الإعلان.", "No earlier violations on this listing.")
                                               : L.t("لا مخالفات سابقة على هذا المنظّم.", "No earlier violations by this organizer."))
                    .foregroundStyle(Theme.muted)
            }
            ForEach(earlier) { old in
                HStack(spacing: 10) {
                    Image(systemName: old.penalty.icon).foregroundStyle(Theme.dangerText).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(old.penalty.title).font(.app(14, .semibold))
                        Text(L.line(old.activityTitle, Fmt.day(old.reviewedAt ?? old.createdAt)))
                            .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            LabeledContent(L.t("المقترح حسب السياسة", "Policy suggests")) {
                Text(recommended.title).fontWeight(.semibold).foregroundStyle(Theme.tealText)
            }
        } header: {
            Text(L.t("المخالفات السابقة", "Earlier violations"))
        } footer: {
            Text(L.t("المخالفة الأولى إنذار، والثانية إيقاف مؤقت، والثالثة أو الجسيمة حذف الإعلان مع إمكانية إيقاف الحساب.",
                     "1st violation: a warning. 2nd: a temporary suspension. 3rd or serious: the listing is removed and the account may be suspended.")
                 + (report.reason.isSerious ? L.t(" قد يُعدّ هذا النوع من البلاغات جسيماً.", " This kind of report can count as serious.") : ""))
        }
    }

    private func decisionSection(_ report: ActivityReport) -> some View {
        Group {
            Section {
                Picker(L.t("القرار", "Decision"), selection: $decision) {
                    ForEach([ActivityReport.Status.reviewed, .actionTaken, .dismissed]) { status in
                        Text(decisionTitle(status)).tag(Optional(status))
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text(L.t("القرار", "Decision"))
            } footer: {
                if let by = report.reviewedAt {
                    let decided = report.status == .actionTaken && report.penalty != .none
                        ? "\(report.status.title) (\(report.penalty.title))" : report.status.title
                    Text(L.t("آخر قرار: \(decided)، \(Fmt.day(by)).", "Last decision: \(decided), \(Fmt.day(by))."))
                }
            }

            if decision == .actionTaken {
                Section {
                    Picker(L.t("الإجراء", "Penalty"), selection: $penalty) {
                        ForEach(penaltyChoices) { option in
                            HStack(spacing: 8) {
                                Image(systemName: option.icon).foregroundStyle(Theme.dangerText)
                                Text(option.title)
                                if option == viewModel.recommendedPenalty(for: report) {
                                    Text(L.t("مقترح", "Suggested")).font(.app(11, .semibold))
                                        .padding(.horizontal, 7).padding(.vertical, 2)
                                        .background(Theme.teal.opacity(0.15), in: Capsule())
                                        .foregroundStyle(Theme.tealText)
                                }
                            }
                            .tag(option)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text(L.t("الإجراء", "Penalty"))
                } footer: {
                    Text((listingMissing ? L.t("الإعلان غير موجود الآن، فلا يمكن إيقافه أو حذفه. ", "The listing no longer exists, so it can't be suspended or removed. ") : "")
                         + penalty.explanation + " "
                         + L.t("لإيقاف حساب المنظّم، افتح «الحسابات والصلاحيات».", "To suspend the organizer's account, open Accounts & access."))
                }
            }

            Section {
                Button {
                    if decision == .actionTaken && penalty != .warning { confirm = true }
                    else { Task { await save(report) } }
                } label: {
                    if saving { ProgressView().frame(maxWidth: .infinity) }
                    else { Text(L.t("حفظ القرار", "Save decision")).font(.app(16, .semibold)).frame(maxWidth: .infinity) }
                }
                .frame(minHeight: 44)
                .disabled(decision == nil || saving || unchanged)
            } footer: {
                if let problem = viewModel.errorMessage {
                    Text(problem).foregroundStyle(Theme.dangerText)
                } else {
                    Text(L.t("لإلغاء إيقاف أو حذف، افتح الإعلان في «المعروض في التطبيق».",
                             "To undo a suspension or removal, open the listing in Listings in the app."))
                }
            }
        }
    }

    // MARK: Helpers

    private func decisionTitle(_ status: ActivityReport.Status) -> String {
        switch status {
        case .reviewed: L.t("لا توجد مخالفة (تمت المراجعة)", "No violation (reviewed)")
        case .actionTaken: L.t("مخالفة: اتخاذ إجراء", "Violation: take action")
        case .dismissed: L.t("رفض البلاغ", "Dismiss the report")
        case .pending: status.title
        }
    }

    private var confirmTitle: String {
        penalty == .removal ? L.t("حذف هذا الإعلان من التطبيق؟", "Remove this listing from the app?")
                            : L.t("إيقاف هذا الإعلان مؤقتاً؟", "Suspend this listing for now?")
    }

    private func listingState(_ item: Item) -> (text: String, color: Color) {
        if item.hidden { return (L.t("مخفي عن الزوار", "Hidden from visitors"), Theme.muted) }
        if item.isSuspended, let until = item.suspendedUntil {
            return (L.t("موقوف حتى \(Fmt.day(until))", "Suspended until \(Fmt.day(until))"), Theme.goldText)
        }
        return (L.t("ظاهر للزوار", "Shown to visitors"), Theme.successText)
    }

    private func load() async {
        guard let report else { return }
        if !didSetChoices {
            didSetChoices = true
            decision = report.status == .pending ? nil : report.status
            penalty = report.penalty != .none ? report.penalty : viewModel.recommendedPenalty(for: report)
        }
        await loadListing(report)
        await loadReporter(report)
    }

    /// Reads the listing as it is saved. A read error is shown apart from a listing that is gone.
    private func loadListing(_ report: ActivityReport) async {
        do {
            listing = try await viewModel.listing(for: report)
            listingFailed = false
        } catch {
            listingFailed = true
        }
        listingLoaded = true
        // Nothing left to suspend or remove. A penalty saved before stays as it is.
        if !penaltyChoices.contains(penalty) { penalty = .warning }
    }

    /// Reads the reporter's account (admins only). A read error is shown apart from a deleted account.
    private func loadReporter(_ report: ActivityReport) async {
        do {
            reporter = try await viewModel.reporter(of: report)
            reporterFailed = false
        } catch {
            reporterFailed = true
        }
        reporterLoaded = true
    }

    private func save(_ report: ActivityReport) async {
        guard let decision else { return }
        saving = true
        defer { saving = false }
        if await viewModel.decide(report, status: decision, penalty: penalty, by: session.user) {
            await loadListing(report)
            await catalog.load() // a suspended or removed listing leaves this phone's lists at once
            saved = true
        }
    }
}

/// Opens one report from the list (see `AdminReportsView`).
private struct ReportRoute: Hashable {
    let id: String
}
