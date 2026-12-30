// Diratna – Sprint 4 · Admin tools opened from the admin panel: organizer verification,
// listing income with its payment log, and fixing or hiding the listings shown in the app.

import SwiftUI

// MARK: - Organizer verification

/// Organizers and the check of their activity details.
struct AdminOrganizersView: View {
    @State private var accounts = AccountsViewModel()
    @State private var status: OrganizerReview.Status = .pending

    private var organizers: [AppUser] { accounts.accounts.filter { $0.type.isOrganizer } }

    var body: some View {
        List {
            Section {
                Picker(L.t("الحالة", "Status"), selection: $status) {
                    ForEach([OrganizerReview.Status.pending, .approved, .rejected], id: \.self) { s in
                        Text("\(s.title) \(organizers.filter { $0.organizerReview.status == s }.count)").tag(s)
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            }
            Section {
                let shown = organizers.filter { $0.organizerReview.status == status }
                if shown.isEmpty && !accounts.isLoading {
                    Text(accounts.errorMessage ?? emptyText).foregroundStyle(Theme.muted)
                }
                ForEach(shown) { account in
                    NavigationLink {
                        OrganizerReviewDetailView(account: account) { await accounts.load() }
                    } label: {
                        HStack(spacing: 12) {
                            ProfileAvatar(user: account, size: 44)
                                .overlay(Circle().stroke(Theme.line, lineWidth: 1))
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(account.details.name.isEmpty ? account.fullName : account.details.name)
                                    .font(.app(15, .semibold)).lineLimit(1)
                                Text(account.details.name.isEmpty ? account.type.title : L.line(account.type.title, account.fullName))
                                    .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
                            }
                        }
                    }
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("توثيق المنظّمين", "Organizer verification"))
        .task { await accounts.load() }
        .refreshable { await accounts.load() }
    }

    /// What the list says when no organizer has the chosen status.
    private var emptyText: String {
        switch status {
        case .pending: L.t("لا يوجد منظّمون بانتظار المراجعة", "No organizers are waiting for review")
        case .approved: L.t("لا يوجد منظّمون موثّقون بعد", "No verified organizers yet")
        case .rejected: L.t("لا يوجد منظّمون مرفوضون", "No rejected organizers")
        }
    }
}

/// One organizer's details for the admin's check: who they are, what is missing, the details
/// themselves, and Reject or Verify at the bottom (rejecting needs a reason, which the organizer reads).
private struct OrganizerReviewDetailView: View {
    let account: AppUser
    let onDone: () async -> Void

    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var showReject = false
    @State private var confirmApprove = false
    @State private var working = false
    @State private var problem: String?

    private var details: AccountDetails { account.details }
    private var review: OrganizerReview { account.organizerReview }
    private var displayName: String { details.name.isEmpty ? account.fullName : details.name }
    /// The name inside a sentence, in its own direction (it may be English inside Arabic).
    private var isolatedName: String { "\u{2068}\(displayName)\u{2069}" }

    /// The title of `focus` as the admin reads it (the sign-up form asks it as a question).
    private var focusLabel: String {
        account.type == .host ? L.t("الفئة المستهدفة", "Audience") : L.t("التصنيف", "Category")
    }

    /// The details this account type must give that are still empty. Instagram is optional.
    private var missingDetails: [String] {
        var missing: [String] = []
        if details.chosenFocus(for: account.type) == nil { missing.append(focusLabel) }
        if details.name.isEmpty, let title = AccountDetails.nameTitle(for: account.type) { missing.append(title) }
        if details.area.isEmpty { missing.append(L.t("المنطقة", "Area")) }
        if details.needsRegistration(for: account.type), details.registration.isEmpty {
            missing.append(L.t("رقم السجل التجاري", "CR number"))
        }
        if details.mobile.isEmpty { missing.append(L.t("رقم الجوال", "Mobile")) }
        if details.needsBio(for: account.type), details.bio.isEmpty { missing.append(L.t("النبذة", "About")) }
        return missing
    }

    var body: some View {
        List {
            Section { header }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))

            if !missingDetails.isEmpty {
                Section { missingNotice }
                    .listRowBackground(
                        ZStack {
                            Theme.card
                            Theme.gold.opacity(0.14)
                        }
                    )
            }

            if review.status == .rejected, !review.reason.isEmpty {
                Section(L.t("السبب المرسل إلى المنظّم", "Reason sent to the organizer")) {
                    Label {
                        Text(review.reason).foregroundStyle(Theme.ink)
                    } icon: {
                        Image(systemName: "exclamationmark.bubble.fill").foregroundStyle(Theme.dangerText)
                    }
                }
            }

            Section(L.t("النشاط", "Activity")) {
                detailRow(focusLabel, icon: account.type == .host ? "person.3" : "square.grid.2x2",
                          value: details.chosenFocus(for: account.type) ?? "", required: true)
                if details.name.isEmpty, let title = AccountDetails.nameTitle(for: account.type) {
                    detailRow(title, icon: "tag", value: "", required: true)
                }
                detailRow(L.t("المنطقة", "Area"), icon: "mappin.and.ellipse",
                          value: details.area.isEmpty ? "" : Area.title(for: details.area), required: true)
                if details.needsRegistration(for: account.type) {
                    detailRow(L.t("رقم السجل التجاري", "CR number"), icon: "doc.text",
                              value: code(details.registration), required: true)
                }
            }

            Section(L.t("التواصل", "Contact")) {
                detailRow(L.t("رقم الجوال", "Mobile"), icon: "phone", value: code(details.mobile), required: true)
                detailRow(L.t("البريد الإلكتروني", "Email"), icon: "envelope", value: code(account.email))
                instagramRow
            }

            if details.needsBio(for: account.type) || !details.bio.isEmpty {
                Section(L.t("نبذة", "About")) {
                    if details.bio.isEmpty {
                        missingText(required: true)
                    } else {
                        Text(details.bio).font(.app(15)).foregroundStyle(Theme.ink)
                            .lineSpacing(3).textSelection(.enabled)
                    }
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("بيانات المنظّم", "Organizer details"))
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) {
            if account.id != session.user?.id { actionBar }
        }
        .alert(L.t("توثيق \(isolatedName)؟", "Verify \(isolatedName)?"), isPresented: $confirmApprove) {
            Button(L.t("توثيق", "Verify")) { Task { await decide(approved: true, reason: "") } }
            Button(L.t("إلغاء", "Cancel"), role: .cancel) {}
        } message: {
            Text(missingDetails.isEmpty
                 ? L.t("تُعتمد بيانات نشاطه، ويمكنه بعدها إضافة الإعلانات.",
                       "Their activity details are approved, and they can start adding listings.")
                 : L.t("بعض البيانات المطلوبة غير مُدخلة. هل تريد توثيقه مع ذلك؟",
                       "Some required details are missing. Verify anyway?"))
        }
        .sheet(isPresented: $showReject) {
            OrganizerRejectSheet(name: displayName, removing: review.status == .approved) { reason in
                Task { await decide(approved: false, reason: reason) }
            }
            .appLayoutDirection()
        }
    }

    // MARK: Parts

    /// Photo, name, account type, and the status with its time.
    private var header: some View {
        VStack(spacing: 10) {
            ProfileAvatar(user: account, size: 76)
                .overlay(Circle().stroke(Theme.line, lineWidth: 1))
                .accessibilityHidden(true)
            VStack(spacing: 4) {
                Text(displayName)
                    .font(.app(20, .bold)).foregroundStyle(Theme.ink)
                Text(details.name.isEmpty ? account.type.title : L.line(account.type.title, account.fullName))
                    .font(.app(13)).foregroundStyle(Theme.muted)
            }
            .multilineTextAlignment(.center)
            HStack(spacing: 8) {
                OrganizerStatusPill(status: review.status)
                if let at = review.at {
                    Text(timeText(at)).font(.app(12)).foregroundStyle(Theme.muted)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    /// The required details that are still empty, and what the admin can do about it.
    private var missingNotice: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle.fill").accessibilityHidden(true)
                Text(L.t("بيانات ناقصة", "Missing details"))
            }
            .font(.app(14, .bold)).foregroundStyle(Theme.goldText)
            Text(missingDetails.joined(separator: L.t("، ", ", ")))
                .font(.app(14)).foregroundStyle(Theme.ink)
            Text(L.t("ارفض مع ذكر السبب ليُكملها، ثم تعود إليك للمراجعة.",
                     "Reject with a reason so they can add them. The details then come back to you."))
                .font(.app(12)).foregroundStyle(Theme.muted)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    /// Reject (or remove the verification) and Verify, side by side above the tab bar,
    /// like the buttons of a listing request.
    private var actionBar: some View {
        VStack(spacing: 8) {
            if let problem {
                Text(problem).font(.app(12)).foregroundStyle(Theme.dangerText)
                    .multilineTextAlignment(.center)
            }
            HStack(spacing: 12) {
                if review.status != .rejected {
                    Button { showReject = true } label: {
                        if review.status == .approved {
                            Label(L.t("سحب التوثيق", "Remove verification"), systemImage: "xmark.seal")
                        } else {
                            Label(L.t("رفض", "Reject"), systemImage: "xmark")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.danger))
                }
                if review.status != .approved {
                    Button { confirmApprove = true } label: {
                        if working {
                            ProgressView().tint(.white)
                        } else {
                            Label(L.t("توثيق", "Verify"), systemImage: "checkmark.seal.fill")
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.success))
                }
            }
            .disabled(working)
        }
        .padding()
        .background(.bar)
    }

    /// One detail: its icon, a small title and the value. An empty value says it is missing.
    private func detailRow(_ title: String, icon: String, value: String, required: Bool = false) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.app(16, .medium)).foregroundStyle(Theme.tealText)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(12)).foregroundStyle(Theme.muted)
                if value.isEmpty {
                    missingText(required: required)
                } else {
                    Text(value).font(.app(15, .medium)).foregroundStyle(Theme.ink).textSelection(.enabled)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 3)
        .accessibilityElement(children: .combine)
    }

    /// "Missing" for a required detail, "Not added" for an optional one.
    private func missingText(required: Bool) -> some View {
        Text(required ? L.t("غير مُدخل", "Missing") : L.t("لم يُضف", "Not added"))
            .font(.app(15, .medium))
            .foregroundStyle(required ? Theme.goldText : Theme.muted)
    }

    /// The Instagram account. It opens in Instagram when it is a valid account name.
    @ViewBuilder private var instagramRow: some View {
        let handle = RequestFormViewModel.cleanInstagram(details.instagram)
        let row = HStack(spacing: 14) {
            InstagramLogo(size: 24)
                .saturation(handle.isEmpty ? 0 : 1)
                .opacity(handle.isEmpty ? 0.45 : 1)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(L.t("إنستغرام", "Instagram")).font(.app(12)).foregroundStyle(Theme.muted)
                if handle.isEmpty {
                    missingText(required: false)
                } else {
                    Text(L.code("@" + handle)).font(.app(15, .medium)).foregroundStyle(Theme.ink)
                }
            }
            Spacer(minLength: 0)
            if !handle.isEmpty {
                Image(systemName: "arrow.up.forward")
                    .font(.app(13, .semibold)).foregroundStyle(Theme.tealText)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 3)

        if !handle.isEmpty, let url = URL(string: "https://www.instagram.com/\(handle)/") {
            Link(destination: url) { row }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(L.t("إنستغرام: \(handle)", "Instagram: \(handle)"))
                .accessibilityHint(L.t("يفتح الحساب في إنستغرام", "Opens it in Instagram"))
                .accessibilityAddTraits(.isLink)
        } else {
            row.accessibilityElement(children: .combine)
        }
    }

    /// Numbers and codes stay left to right inside Arabic text.
    private func code(_ text: String) -> String { text.isEmpty ? "" : L.code(text) }

    /// "Sent 2 days ago", "Verified 2 days ago" or "Rejected 2 days ago".
    private func timeText(_ date: Date) -> String {
        let when = Fmt.relative(date)
        switch review.status {
        case .pending: return L.t("أُرسلت \(when)", "Sent \(when)")
        case .approved: return L.t("وُثّق \(when)", "Verified \(when)")
        case .rejected: return L.t("رُفض \(when)", "Rejected \(when)")
        }
    }

    private func decide(approved: Bool, reason: String) async {
        guard let admin = session.user, admin.isAdmin else { return }
        working = true
        defer { working = false }
        do {
            try await FirestoreService.shared.setOrganizerReview(uid: account.id, approved: approved, reason: reason, adminId: admin.id)
            await onDone()
            dismiss()
        } catch {
            problem = FirestoreService.isPermissionDenied(error)
                ? L.t("قاعدة البيانات رفضت الطلب. انشر ملف firestore.rules الجديد.", "The database refused this. Publish the new firestore.rules.")
                : error.localizedDescription
        }
    }
}

/// The organizer's status as a small coloured label: under review, verified or rejected.
private struct OrganizerStatusPill: View {
    let status: OrganizerReview.Status

    private var style: (text: Color, fill: Color, icon: String) {
        switch status {
        case .pending: (text: Theme.goldText, fill: Theme.gold, icon: "hourglass")
        case .approved: (text: Theme.successText, fill: Theme.success, icon: "checkmark.seal.fill")
        case .rejected: (text: Theme.dangerText, fill: Theme.danger, icon: "xmark.seal.fill")
        }
    }

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: style.icon).accessibilityHidden(true)
            Text(status.title)
        }
            .font(.app(12, .semibold))
            .foregroundStyle(style.text)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(style.fill.opacity(0.15), in: Capsule())
    }
}

/// The reason for rejecting an organizer's details, or for removing their verification.
/// The organizer reads it on their profile and can fix the details.
private struct OrganizerRejectSheet: View {
    let name: String
    /// True when the organizer is verified: the admin removes the verification.
    var removing = false
    var onReject: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<String> = []
    @State private var note = ""

    static var reasons: [String] {
        [
            L.t("بعض البيانات المطلوبة غير مُدخلة", "Some required details are missing"),
            L.t("رقم السجل التجاري ناقص أو غير صحيح", "The CR number is missing or wrong"),
            L.t("رقم الجوال غير صحيح", "The mobile number is wrong"),
            L.t("النبذة لا توضّح النشاط", "The description doesn't explain the activity"),
            L.t("لم نتمكن من التحقق من الجهة", "We couldn't verify the organization"),
        ]
    }

    private var reason: String {
        let chips = Self.reasons.filter { selected.contains($0) }.joined(separator: L.t("، ", ", "))
        let text = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return String([chips, text].filter { !$0.isEmpty }.joined(separator: ": ").prefix(300))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section { Text(name).font(.app(14, .semibold)) }
                Section(L.t("السبب (يُرسل إلى المنظّم)", "Reason (sent to the organizer)")) {
                    ForEach(Self.reasons, id: \.self) { r in
                        Button {
                            if selected.contains(r) { selected.remove(r) } else { selected.insert(r) }
                        } label: {
                            HStack {
                                Text(r).foregroundStyle(Theme.ink)
                                Spacer()
                                if selected.contains(r) { Image(systemName: "checkmark").foregroundStyle(Theme.dangerText) }
                            }
                        }
                    }
                }
                Section(L.t("اكتب له ما يجب تعديله", "Tell them what to fix")) {
                    TextField(L.t("مثال: اكتب رقم السجل كاملاً", "e.g. write the full CR number"), text: $note, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .font(.app(15))
            .navigationTitle(removing ? L.t("سحب التوثيق", "Remove verification") : L.t("رفض البيانات", "Reject details"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(removing ? L.t("سحب", "Remove") : L.t("رفض", "Reject"), role: .destructive) {
                        onReject(reason)
                        dismiss()
                    }
                    .disabled(reason.count < 3) // a reason is required (firestore.rules: 3 to 300 characters)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color(uiColor: .systemGroupedBackground))
    }
}

// MARK: - Listing income (Sprint 4)

/// What organizers paid to publish their listings, for the admin and for audits: the total, the totals
/// by payment method and by type, and every payment with its reference. Each payment opens its details.
struct AdminIncomeView: View {
    /// The dashboard's requests, so this page and the dashboard show the same numbers.
    let viewModel: RequestsViewModel

    /// Paid listings, newest payment first.
    private var payments: [ListingRequest] {
        viewModel.requests.filter(\.isPaid).sorted { $0.paymentDate > $1.paymentDate }
    }
    private var total: Double { payments.reduce(0) { $0 + $1.amountPaid } }
    /// Accepted with a price, not paid yet.
    private var waiting: [ListingRequest] { viewModel.requests.filter { $0.status == .priced } }

    /// One line of totals: payments made with one method, or for one type of listing.
    private struct TotalLine: Identifiable {
        let id: String
        let title: String
        let count: Int
        let amount: Double
    }

    private var byMethod: [TotalLine] {
        Dictionary(grouping: payments) { $0.paymentMethod ?? "" }
            .map { method, list in
                TotalLine(id: method, title: PaymentMethodMark.title(for: method),
                          count: list.count, amount: list.reduce(0) { $0 + $1.amountPaid })
            }
            .sorted { $0.amount > $1.amount }
    }

    private var byKind: [TotalLine] {
        ListingRequest.Kind.allCases.compactMap { kind in
            let list = payments.filter { $0.kind == kind }
            guard !list.isEmpty else { return nil }
            return TotalLine(id: kind.rawValue, title: kind.title, count: list.count, amount: list.reduce(0) { $0 + $1.amountPaid })
        }
        .sorted { $0.amount > $1.amount }
    }

    var body: some View {
        List {
            Section { summary }
                .listRowBackground(Color.clear)

            // Final polish: who has not paid yet, not just how many, so the admin can follow up by name.
            if !waiting.isEmpty {
                Section(L.t("بانتظار الدفع", "Waiting for payment")) {
                    ForEach(waiting.sorted { $0.createdAt > $1.createdAt }) { request in
                        WaitingRow(request: request)
                    }
                }
            }

            if !payments.isEmpty {
                Section(L.t("حسب طريقة الدفع", "By payment method")) {
                    ForEach(byMethod) { line in
                        totalRow(line) { PaymentMethodMark(method: line.id) }
                    }
                }
                Section(L.t("حسب نوع الإعلان", "By listing type")) {
                    ForEach(byKind) { line in
                        totalRow(line) {
                            let kind = ListingRequest.Kind(rawValue: line.id) ?? .ad
                            Image(systemName: kind.icon)
                                .font(.app(15, .medium)).foregroundStyle(kind.textColor)
                                .frame(width: 48, height: 32)
                                .background(kind.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                        }
                    }
                }
            }

            Section {
                if payments.isEmpty && !viewModel.isLoading {
                    emptyState
                }
                ForEach(payments) { request in
                    NavigationLink { PaymentAuditView(request: request) } label: { PaymentRow(request: request) }
                }
            } header: {
                Text(L.t("سجل المدفوعات", "Payment log"))
            } footer: {
                if !payments.isEmpty {
                    Text(L.t("اضغط على أي دفعة لرؤية تفاصيلها كاملة للتدقيق. الدفع في التطبيق تجريبي ولا يُخصم أي مبلغ.",
                             "Tap a payment to see all its details for an audit. Payments in the app are demo payments: no money is taken."))
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("دخل الإعلانات", "Listing income"))
        .navigationBarTitleDisplayMode(.inline)
        .overlay { if viewModel.isLoading && viewModel.requests.isEmpty { ProgressView() } }
        .refreshable { await viewModel.load() }
    }

    /// The total collected, how many payments it comes from, and what is still waiting for payment.
    private var summary: some View {
        VStack(spacing: 6) {
            Text(L.t("إجمالي المحصّل", "Total collected")).font(.app(13)).foregroundStyle(Theme.muted)
            Text(Fmt.money(total))
                .font(.app(34, .bold)).foregroundStyle(Theme.ink).monospacedDigit()
            Text(paymentsCount).font(.app(13)).foregroundStyle(Theme.muted)
            if !waiting.isEmpty {
                let amount = Fmt.money(waiting.reduce(0) { $0 + $1.fee })
                HStack(spacing: 5) {
                    Image(systemName: "clock").accessibilityHidden(true)
                    Text(L.t("\(amount) بانتظار الدفع (\(waiting.count))", "\(amount) waiting for payment (\(waiting.count))"))
                }
                .font(.app(12, .semibold)).foregroundStyle(Theme.goldText)
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }

    /// "From 3 payments", with the Arabic number forms.
    private var paymentsCount: String {
        let count = payments.count
        guard count > 0 else { return L.t("لا توجد مدفوعات بعد", "No payments yet") }
        return L.t("من " + L.arabicCount(count, one: "دفعة واحدة", two: "دفعتين", few: "دفعات", many: "دفعة"),
                   "From " + L.plural(count, "payment", "payments"))
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "banknote")
                .font(.system(size: 30)).foregroundStyle(Theme.muted)
                .accessibilityHidden(true)
            Text(L.t("لا يوجد دخل بعد", "No income yet")).font(.app(16, .semibold))
            Text(L.t("عندما تقبل طلب إعلان وتحدّد له سعراً ويدفع المنظّم، تظهر الدفعة هنا مع رقمها المرجعي وطريقة الدفع.",
                     "When you accept a listing request with a price and the organizer pays, the payment shows here with its reference and payment method."))
                .font(.app(13)).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
    }

    private func totalRow<Icon: View>(_ line: TotalLine, @ViewBuilder icon: () -> Icon) -> some View {
        HStack(spacing: 12) {
            icon()
            VStack(alignment: .leading, spacing: 2) {
                Text(line.title).font(.app(15, .medium)).foregroundStyle(Theme.ink)
                Text(L.t(L.arabicCount(line.count, one: "دفعة واحدة", two: "دفعتان", few: "دفعات", many: "دفعة"),
                         L.plural(line.count, "payment", "payments")))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 8)
            Text(Fmt.money(line.amount)).font(.app(15, .semibold)).foregroundStyle(Theme.ink).monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

/// Final polish: a listing the admin priced that its organizer has not paid yet: who owes what, for following up.
private struct WaitingRow: View {
    let request: ListingRequest

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "clock")
                .font(.app(15, .medium)).foregroundStyle(Theme.goldText)
                .frame(width: 48, height: 32)
                .background(Theme.gold.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(request.title).font(.app(15, .semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                Text(L.line(request.ownerName, Fmt.day(request.createdAt)))
                    .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
                Text(L.t("لم يُدفع بعد", "Not paid yet"))
                    .font(.app(12, .semibold)).foregroundStyle(Theme.goldText)
            }
            Spacer(minLength: 8)
            Text(Fmt.money(request.fee))
                .font(.app(15, .bold)).foregroundStyle(Theme.goldText).monospacedDigit()
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

/// One payment in the log: method, listing, organizer, date, reference and amount.
private struct PaymentRow: View {
    let request: ListingRequest

    var body: some View {
        HStack(spacing: 12) {
            PaymentMethodMark(method: request.paymentMethod)
            VStack(alignment: .leading, spacing: 3) {
                Text(request.title).font(.app(15, .semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                Text(L.line(request.ownerName, Fmt.day(request.paymentDate)))
                    .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
                Text(L.code(request.paymentReference))
                    .font(.system(.caption, design: .monospaced, weight: .medium))
                    .foregroundStyle(Theme.tealText)
            }
            Spacer(minLength: 8)
            Text(Fmt.money(request.amountPaid))
                .font(.app(15, .bold)).foregroundStyle(Theme.successText).monospacedDigit()
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

/// Everything an audit needs about one payment: reference, amount, method, time, who paid, and for which listing.
private struct PaymentAuditView: View {
    let request: ListingRequest

    var body: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    PaymentMethodMark(method: request.paymentMethod, width: 72, height: 48)
                    Text(Fmt.money(request.amountPaid))
                        .font(.app(30, .bold)).foregroundStyle(Theme.ink).monospacedDigit()
                    HStack(spacing: 5) {
                        Image(systemName: "checkmark.circle.fill").accessibilityHidden(true)
                        Text(L.t("مدفوع", "Paid"))
                    }
                    .font(.app(13, .semibold)).foregroundStyle(Theme.successText)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .combine)
            }
            .listRowBackground(Color.clear)

            Section(L.t("الدفع", "Payment")) {
                row(L.t("الرقم المرجعي", "Reference"), L.code(request.paymentReference), mono: true)
                row(L.t("المبلغ المدفوع", "Amount paid"), Fmt.money(request.amountPaid))
                row(L.t("السعر الذي حدّده المشرف", "Price set by the admin"), Fmt.money(request.fee))
                row(L.t("طريقة الدفع", "Payment method"), PaymentMethodMark.title(for: request.paymentMethod ?? ""))
                row(L.t("وقت الدفع", "Paid on"), request.paidAt.map { Self.timestamp($0) } ?? L.t("غير مسجّل", "Not recorded"))
            }

            Section(L.t("الدافع", "Paid by")) {
                row(L.t("المنظّم", "Organizer"), request.ownerName)
                row(L.t("رقم الحساب", "Account ID"), L.code(request.ownerId), mono: true)
            }

            Section {
                row(L.t("العنوان", "Title"), request.title)
                row(L.t("النوع", "Type"), request.kind.title)
                row(L.t("يظهر في", "Shown under"), request.listedUnder)
                row(L.t("حالة الإعلان الآن", "Listing status now"), request.status.title)
                row(L.t("تاريخ الطلب", "Requested on"), Self.timestamp(request.createdAt))
                row(L.t("رقم الطلب", "Request ID"), L.code(request.id), mono: true)
            } header: {
                Text(L.t("الإعلان", "Listing"))
            } footer: {
                Text(L.t("دفع تجريبي: لم يُخصم أي مبلغ. اضغط مطوّلاً على أي رقم لنسخه.",
                         "Demo payment: no money was taken. Touch and hold a number to copy it."))
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("تفاصيل الدفع", "Payment details"))
        .navigationBarTitleDisplayMode(.inline)
    }

    /// "30 December 2026, 12:20 AM" in the app's language.
    private static func timestamp(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: L.isArabic ? "ar" : "en")
        f.dateFormat = "d MMMM yyyy، h:mm a"
        if !L.isArabic { f.dateFormat = "d MMMM yyyy, h:mm a" }
        return f.string(from: date)
    }

    /// A title above its value. Codes use a fixed-width font so each character is easy to check.
    private func row(_ title: String, _ value: String, mono: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.app(12)).foregroundStyle(Theme.muted)
            Text(value)
                .font(mono ? .system(.subheadline, design: .monospaced, weight: .medium) : .app(15, .medium))
                .foregroundStyle(Theme.ink)
                .textSelection(.enabled)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

/// A payment method as a small card-shaped badge, like on the booking screen. A payment made
/// before the method was saved shows a question mark.
struct PaymentMethodMark: View {
    let method: String?
    var width: CGFloat = 48
    var height: CGFloat = 32

    private var payment: BookingViewModel.Payment? { method.flatMap(BookingViewModel.Payment.init(rawValue:)) }

    /// "Apple Pay", "BenefitPay", "Card", or "Not recorded" for older payments.
    static func title(for method: String) -> String {
        BookingViewModel.Payment(rawValue: method)?.title ?? L.t("غير مسجّلة", "Not recorded")
    }

    var body: some View {
        RoundedRectangle(cornerRadius: height * 0.22, style: .continuous)
            .fill(payment == nil ? Theme.bg : .white)
            .overlay {
                if let payment {
                    if let logo = payment.logo {
                        Image(logo).resizable().scaledToFit()
                            .padding(.horizontal, width * 0.1).padding(.vertical, height * 0.125)
                    } else {
                        VisaMark().scaleEffect(width / 48)
                    }
                } else {
                    Image(systemName: "questionmark")
                        .font(.system(size: height * 0.45, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                }
            }
            .overlay { RoundedRectangle(cornerRadius: height * 0.22, style: .continuous).stroke(.black.opacity(0.12)) }
            .frame(width: width, height: height)
            .accessibilityHidden(true)
    }
}

// MARK: - Listings shown in the app

/// Everything shown in the app. The admin can fix a name, place or price, or hide a listing.
struct AdminListingsView: View {
    @State private var items: [Item] = []
    @State private var search = ""
    @State private var problem: String?
    @State private var loading = false

    private var shown: [Item] {
        let text = search.trimmingCharacters(in: .whitespaces).lowercased()
        guard !text.isEmpty else { return items }
        return items.filter { $0.titleAR.lowercased().contains(text) || $0.titleEN.lowercased().contains(text) }
    }

    var body: some View {
        List {
            Section {
                LabeledContent(L.t("المعروض", "Shown"), value: "\(items.filter { !$0.hidden }.count)")
                LabeledContent(L.t("المخفي", "Hidden"), value: "\(items.filter(\.hidden).count)")
            }
            Section {
                if shown.isEmpty && !loading {
                    Text(problem ?? L.t("لا يوجد شيء هنا", "Nothing here")).foregroundStyle(Theme.muted)
                }
                ForEach(shown) { item in
                    NavigationLink {
                        AdminEditItemView(item: item) { await load() }
                    } label: {
                        HStack(spacing: 12) {
                            ItemThumb(item: item, corner: 10).frame(width: 48, height: 48)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title).font(.app(15, .semibold)).lineLimit(1)
                                Text(L.line(item.category.title, item.priceText)).font(.app(12)).foregroundStyle(Theme.muted)
                            }
                            Spacer(minLength: 6)
                            if item.hidden {
                                Text(L.t("مخفي", "Hidden")).font(.app(11, .semibold))
                                    .padding(.horizontal, 8).padding(.vertical, 3)
                                    .background(Theme.muted.opacity(0.15), in: Capsule())
                                    .foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
            }
        }
        .font(.app(15))
        .searchable(text: $search, prompt: L.t("ابحث بالاسم", "Search by name"))
        .navigationTitle(L.t("المعروض", "Listings"))
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        loading = true
        defer { loading = false }
        do {
            items = try await FirestoreService.shared.fetchAllItems()
            problem = nil
        } catch {
            problem = error.localizedDescription
        }
    }
}

/// Edit one listing: name, place, price, or hide it from visitors.
private struct AdminEditItemView: View {
    let item: Item
    let onSaved: () async -> Void

    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var titleAR: String
    @State private var titleEN: String
    @State private var placeAR: String
    @State private var placeEN: String
    @State private var price: String
    @State private var hidden: Bool
    @State private var saving = false
    @State private var problem: String?

    init(item: Item, onSaved: @escaping () async -> Void) {
        self.item = item
        self.onSaved = onSaved
        _titleAR = State(initialValue: item.titleAR)
        _titleEN = State(initialValue: item.titleEN)
        _placeAR = State(initialValue: item.placeAR)
        _placeEN = State(initialValue: item.placeEN)
        _price = State(initialValue: item.price == 0 ? "" : String(format: item.price.truncatingRemainder(dividingBy: 1) == 0 ? "%.0f" : "%.2f", item.price))
        _hidden = State(initialValue: item.hidden)
    }

    private var priceValue: Double? {
        price.trimmingCharacters(in: .whitespaces).isEmpty ? 0 : Fmt.number(from: price)
    }

    private var isValid: Bool {
        !titleAR.trimmingCharacters(in: .whitespaces).isEmpty
            && !titleEN.trimmingCharacters(in: .whitespaces).isEmpty
            && (priceValue ?? -1) >= 0
    }

    var body: some View {
        Form {
            Section(L.t("الاسم", "Name")) {
                TextField(L.t("بالعربية", "In Arabic"), text: $titleAR)
                TextField(L.t("بالإنجليزية", "In English"), text: $titleEN)
            }
            Section(L.t("المكان", "Place")) {
                TextField(L.t("بالعربية", "In Arabic"), text: $placeAR)
                TextField(L.t("بالإنجليزية", "In English"), text: $placeEN)
            }
            Section(L.t("السعر بالدينار (فارغ = مجاني)", "Price in BD (empty = free)")) {
                TextField("0", text: $price).keyboardType(.decimalPad)
            }
            Section {
                Toggle(L.t("إخفاء عن الزوار", "Hide from visitors"), isOn: $hidden)
            } footer: {
                Text(L.t("الإعلان المخفي لا يظهر في التطبيق، وتبقى الحجوزات السابقة.", "A hidden listing isn't shown in the app; earlier bookings stay."))
            }
            Section {
                Button {
                    Task { await save() }
                } label: {
                    if saving { ProgressView().frame(maxWidth: .infinity) }
                    else { Text(L.t("حفظ", "Save")).frame(maxWidth: .infinity) }
                }
                .disabled(!isValid || saving)
            } footer: {
                if let problem { Text(problem).foregroundStyle(Theme.dangerText) }
                else if (priceValue ?? -1) < 0 { Text(L.t("يجب أن يكون السعر رقماً", "The price must be a number")) }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("تعديل الإعلان", "Edit listing"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func save() async {
        guard isValid, let value = priceValue else { return }
        saving = true
        defer { saving = false }
        let fields: [String: Any] = [
            "titleAR": titleAR.trimmingCharacters(in: .whitespaces),
            "titleEN": titleEN.trimmingCharacters(in: .whitespaces),
            "placeAR": placeAR.trimmingCharacters(in: .whitespaces),
            "placeEN": placeEN.trimmingCharacters(in: .whitespaces),
            "price": value,
            "hidden": hidden,
        ]
        do {
            try await FirestoreService.shared.updateItem(id: item.id, fields: fields)
            await onSaved()
            await catalog.load() // this phone's lists change at once; others when they reload (the rules stop bookings on hidden listings)
            dismiss()
        } catch {
            problem = error.localizedDescription
        }
    }
}
