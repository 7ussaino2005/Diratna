// Diratna – Sprint 4 · Change password, complaints & suggestions, editable terms, privacy and contact

import SwiftUI

// MARK: - Change password

/// Changes the password inside the app: the current one, the new one and a confirmation.
/// The new password follows the same rules as sign-up (SignupForm.rules).
struct ChangePasswordView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var current = ""
    @State private var newPassword = ""
    @State private var confirm = ""
    @State private var saving = false
    @State private var problem: String?
    @State private var done = false
    private let rules = SignupForm().rules

    private var meetsRules: Bool { rules.allSatisfy { $0.check(newPassword) } }

    /// The first thing that stops the form from being saved, or nil.
    private var formProblem: String? {
        if current.isEmpty { return L.t("اكتب كلمة المرور الحالية", "Enter your current password") }
        if !meetsRules { return L.t("كلمة المرور الجديدة لا تستوفي الشروط", "The new password doesn't meet the rules") }
        if newPassword == current { return L.t("يجب أن تختلف عن الحالية", "It must be different from the current one") }
        if confirm != newPassword { return L.t("كلمتا المرور غير متطابقتين", "The passwords don't match") }
        return nil
    }

    var body: some View {
        Form {
            if AuthService.shared.usesPassword {
                Section {
                    SecureField(L.t("كلمة المرور الحالية", "Current password"), text: $current)
                        .textContentType(.password)
                } header: {
                    Text(L.t("الحالية", "Current"))
                }
                Section {
                    SecureField(L.t("كلمة المرور الجديدة", "New password"), text: $newPassword)
                        .textContentType(.newPassword)
                    SecureField(L.t("تأكيد كلمة المرور الجديدة", "Confirm the new password"), text: $confirm)
                        .textContentType(.newPassword)
                    ForEach(rules) { rule in
                        let ok = rule.check(newPassword)
                        Label(rule.title, systemImage: ok ? "checkmark.circle.fill" : "circle")
                            .font(.app(13))
                            .foregroundStyle(ok ? Theme.successText : Theme.muted)
                    }
                } header: {
                    Text(L.t("الجديدة", "New"))
                } footer: {
                    if let problem {
                        Text(problem).foregroundStyle(Theme.dangerText)
                    } else if !newPassword.isEmpty || !confirm.isEmpty, let formProblem {
                        Text(formProblem)
                    }
                }
                Section {
                    Button {
                        Task { await save() }
                    } label: {
                        if saving { ProgressView().frame(maxWidth: .infinity) }
                        else { Text(L.t("احفظ كلمة المرور", "Save the password")).frame(maxWidth: .infinity) }
                    }
                    .disabled(formProblem != nil || saving)
                }
            } else {
                Section {
                    Text(L.t("تسجّل الدخول بحساب Apple أو Google، لذا تُغيَّر كلمة المرور من خلال ذلك الحساب.",
                             "You log in with Apple or Google, so the password is changed in that account."))
                        .foregroundStyle(Theme.muted)
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("تغيير كلمة المرور", "Change password"))
        .navigationBarTitleDisplayMode(.inline)
        .alert(L.t("تم تغيير كلمة المرور", "Password changed"), isPresented: $done) {
            Button(L.t("حسناً", "OK")) { dismiss() }
        }
    }

    private func save() async {
        saving = true
        problem = nil
        do {
            try await AuthService.shared.changePassword(current: current, new: newPassword)
            current = ""; newPassword = ""; confirm = ""
            done = true
        } catch {
            problem = AuthService.message(for: error)
        }
        saving = false
    }
}

// MARK: - Delete account

/// Deletes the account after the password is typed again. Paid bookings are not refunded.
struct DeleteAccountView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var password = ""
    @State private var confirming = false

    private var usesPassword: Bool { AuthService.shared.usesPassword }

    var body: some View {
        Form {
            Section {
                Label(L.t("حذف الحساب نهائي ولا يمكن استرجاعه.", "Deleting your account is final."), systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.dangerText)
                Text(L.t("تُحذف بيانات حسابك ونقاطك ومكافآتك وسجل هواياتك.",
                         "Your account data, points, rewards and hobby log are deleted."))
                Text(L.t("لا تُسترد مبالغ الحجوزات المدفوعة.", "Paid bookings are not refunded."))
                    .fontWeight(.semibold)
            }
            if usesPassword {
                Section {
                    SecureField(L.t("كلمة المرور", "Password"), text: $password)
                        .textContentType(.password)
                } header: {
                    Text(L.t("اكتب كلمة المرور للتأكيد", "Type your password to confirm"))
                }
            } else {
                Section {
                    Text(L.t("تسجّل الدخول بحساب Apple أو Google، لذا لا حاجة إلى كلمة مرور. إذا سجّلت الدخول منذ مدة، فسنطلب منك تسجيل الدخول مرة أخرى.",
                             "You log in with Apple or Google, so no password is needed. If you logged in a while ago, we'll ask you to log in again."))
                        .foregroundStyle(Theme.muted)
                }
            }
            Section {
                Button(role: .destructive) { confirming = true } label: {
                    if session.isBusy { ProgressView().frame(maxWidth: .infinity) }
                    else { Text(L.t("احذف حسابي", "Delete my account")).frame(maxWidth: .infinity) }
                }
                .disabled((usesPassword && password.isEmpty) || session.isBusy)
            } footer: {
                if let error = session.errorMessage { Text(error).foregroundStyle(Theme.dangerText) }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("حذف الحساب", "Delete account"))
        .navigationBarTitleDisplayMode(.inline)
        .alert(L.t("هل أنت متأكد من حذف حسابك؟", "Delete your account?"), isPresented: $confirming) {
            Button(L.t("حذف", "Delete"), role: .destructive) {
                Task { _ = await session.deleteAccount(password: password) }
            }
            Button(L.t("إلغاء", "Cancel"), role: .cancel) {}
        } message: {
            Text(L.t("لا يمكن التراجع عن هذا الإجراء.", "You can't undo this."))
        }
        .onAppear { session.errorMessage = nil }
    }
}

// MARK: - Complaints & suggestions (user)

/// Explorers, providers and hosts send a complaint or a suggestion, and read the admin's reply here.
struct FeedbackView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var kind: FeedbackMessage.Kind = .complaint
    @State private var text = ""
    @State private var mine: [FeedbackMessage] = []
    @State private var filter: FeedbackMessage.Status? = nil
    @State private var sending = false
    @State private var problem: String?
    @State private var sent = false
    @FocusState private var writing: Bool

    private let maxLength = 1000
    private let minLength = 10

    private var trimmed: String { text.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var tooLong: Bool { trimmed.count > maxLength }
    private var canSend: Bool { trimmed.count >= minLength && !tooLong && !sending }
    private var shown: [FeedbackMessage] { filter == nil ? mine : mine.filter { $0.status == filter } }

    var body: some View {
        Form {
            Section {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(FeedbackMessage.Kind.allCases) { kindCard($0) }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } header: {
                Text(L.t("النوع", "Type"))
            }

            Section {
                TextField(kind == .complaint
                            ? L.t("مثلاً: لم يظهر حجزي في تذاكري، أو واجهتني مشكلة في التطبيق…",
                                  "For example: my booking didn't show in my tickets, or something in the app went wrong…")
                            : L.t("مثلاً: أتمنى إضافة أنشطة في منطقتي، أو ميزة تسهّل الحجز…",
                                  "For example: I wish there were activities in my area, or a feature that makes booking easier…"),
                          text: $text, axis: .vertical)
                    .lineLimit(5...10)
                    .focused($writing)
            } header: {
                Text(L.t("التفاصيل", "Details"))
            } footer: {
                HStack(alignment: .firstTextBaseline) {
                    Text(hint)
                        .foregroundStyle(tooLong ? Theme.dangerText : Theme.muted)
                    Spacer(minLength: 8)
                    Text("\(trimmed.count)/\(maxLength)")
                        .monospacedDigit()
                        .foregroundStyle(tooLong ? Theme.dangerText : Theme.muted)
                        .accessibilityLabel(L.t("\(trimmed.count) من \(maxLength) حرف",
                                                "\(trimmed.count) of \(maxLength) characters"))
                }
            }

            Section {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "bubble.left.and.text.bubble.right.fill")
                        .font(.app(17))
                        .foregroundStyle(Theme.tealText)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L.t("يرد عليك المشرف هنا", "The admin replies here")).font(.app(14, .semibold))
                        Text(L.t("تصل رسالتك إلى إدارة ديرتنا مباشرة، ويظهر الرد وحالة الرسالة في أسفل هذه الصفحة.",
                                 "Your message goes straight to the Diratna administration. The reply and its status appear below on this page."))
                            .font(.app(13))
                            .foregroundStyle(Theme.muted)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            if let problem {
                Section {
                    Text(problem).font(.app(14)).foregroundStyle(Theme.dangerText)
                }
            }

            Section {
                Button {
                    writing = false
                    Task { await send() }
                } label: {
                    if sending {
                        ProgressView().frame(maxWidth: .infinity)
                    } else {
                        Text(kind == .complaint ? L.t("إرسال الشكوى", "Send complaint") : L.t("إرسال الاقتراح", "Send suggestion"))
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(GoldButtonStyle())
                .disabled(!canSend)
                .opacity(canSend || sending ? 1 : 0.55)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } footer: {
                TermsNote(L.t("الرسائل تخضع لشروط الاستخدام.", "Messages follow the terms of use."), topic: .complaints)
            }

            Section(L.t("بلاغاتي ومقترحاتي", "My reports & suggestions")) {
                if mine.isEmpty {
                    EmptyStateView(icon: "flag",
                                   title: L.t("لا بلاغات بعد", "No reports yet"),
                                   message: L.t("بلاغاتك ومقترحاتك وردود الإدارة تظهر هنا.",
                                                "Your reports, suggestions and the admin's replies appear here."))
                } else {
                    if mine.count > 1 { statusFilter }
                    ForEach(shown) { message in
                        NavigationLink {
                            FeedbackDetailView(message: message)
                        } label: {
                            FeedbackRow(message: message, showSender: false, preview: true)
                        }
                    }
                    if shown.isEmpty {
                        Text(L.t("لا شيء بهذه الحالة", "Nothing with this status")).foregroundStyle(Theme.muted)
                    }
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .font(.app(15))
        .navigationTitle(L.t("الشكاوى والمقترحات", "Complaints & suggestions"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
        .alert(L.t("وصلت رسالتك إلى المشرف", "Your message reached the admin"), isPresented: $sent) {
            Button(L.t("حسناً", "OK")) {}
        }
        // VoiceOver hears why a send failed, as on "Report this activity".
        .onChange(of: problem) { _, problem in
            if let problem { AccessibilityNotification.Announcement(problem).post() }
        }
    }

    /// One selectable type: icon + name in a bordered card; teal when chosen — the same
    /// look as the reason cards on "Report this activity".
    private func kindCard(_ value: FeedbackMessage.Kind) -> some View {
        let on = kind == value
        return Button {
            kind = value
        } label: {
            HStack(spacing: 8) {
                Image(systemName: value.icon)
                    .font(.app(15))
                    .foregroundStyle(on ? .white : Theme.tealText)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Text(value.title)
                    .font(.app(13, on ? .semibold : .regular))
                    .foregroundStyle(on ? .white : Theme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(on ? Theme.teal : Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(on ? Theme.teal : Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private var hint: String {
        if tooLong {
            return L.t("النص أطول من المسموح.", "The text is too long.")
        }
        if trimmed.count < minLength {
            return L.t("اكتب \(minLength) أحرف على الأقل.", "Write at least \(minLength) characters.")
        }
        return kind == .complaint
            ? L.t("اذكر ما حدث ومتى، ليسهل على المشرف التحقق.", "Say what happened and when, so the admin can check it.")
            : L.t("كلما كان اقتراحك أوضح، سهُل تنفيذه.", "The clearer your idea, the easier it is to build.")
    }

    /// All / Received / Under review / Resolved / Dismissed, with counts.
    private var statusFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(nil)
                ForEach([FeedbackMessage.Status.new, .review, .done, .dismissed], id: \.self) { filterChip($0) }
            }
            .padding(.vertical, 2)
        }
    }

    private func filterChip(_ value: FeedbackMessage.Status?) -> some View {
        let on = filter == value
        let count = value == nil ? mine.count : mine.filter { $0.status == value }.count
        return Button {
            filter = value
        } label: {
            Text("\(value?.title ?? L.t("الكل", "All")) \(count)")
                .font(.app(12, on ? .semibold : .regular))
                .monospacedDigit()
                .padding(.horizontal, 10).padding(.vertical, 5)
                .background(on ? Theme.teal : Theme.tealLight, in: Capsule())
                .foregroundStyle(on ? .white : Theme.tealText)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private func load() async {
        guard let uid = session.user?.id else { return }
        mine = (try? await ExtrasService.shared.myMessages(uid: uid)) ?? mine
    }

    private func send() async {
        guard let user = session.user else { return }
        sending = true
        problem = nil
        let message = FeedbackMessage(id: UUID().uuidString, userId: user.id, name: user.fullName,
                                      role: user.type.rawValue, kind: kind, message: trimmed)
        do {
            try await ExtrasService.shared.send(message)
            text = ""
            sent = true
            await load()
        } catch {
            problem = error.localizedDescription
        }
        sending = false
    }
}

/// One message as a card: the activity's photo and name when it is about one, the reason,
/// the status badge, the date and the admin's reply.
struct FeedbackRow: View {
    @Environment(CatalogViewModel.self) private var catalog
    let message: FeedbackMessage
    var showSender = true
    /// True in lists: long texts are cut to two lines. The detail screens show everything.
    var preview = false
    /// Off where the activity is already shown right above the card.
    var showThumb = true

    private var parts: (reason: String?, details: String) { message.reasonAndDetails }
    private var linkedItem: Item? { message.activityId.flatMap { catalog.item(id: $0) } }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if showThumb, let item = linkedItem {
                ItemThumb(item: item, corner: 10)
                    .frame(width: 48, height: 48)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline) {
                    if let title = message.activityTitle, !title.isEmpty {
                        // The marks keep a title in the other language (or ending in a bracket) in its own order.
                        Text("\u{2068}\(title)\u{2069}")
                            .font(.app(15, .semibold))
                            .lineLimit(1)
                    } else {
                        Label(message.kind.title, systemImage: message.kind.icon)
                            .font(.app(13, .semibold))
                            .foregroundStyle(message.kind == .complaint ? Theme.dangerText : Theme.tealText)
                    }
                    Spacer(minLength: 8)
                    Text(message.status.title)
                        .font(.app(11, .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(badgeColors.back.opacity(0.15), in: Capsule())
                        .foregroundStyle(badgeColors.text)
                }
                if let reason = parts.reason {
                    Text(reason)
                        .font(.app(11, .semibold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Theme.tealLight, in: Capsule())
                        .foregroundStyle(Theme.tealText)
                        .lineLimit(1)
                }
                if showSender {
                    Text(L.line(message.name, message.fromOrganizer ? L.t("منظم", "Organizer") : L.t("مستكشف", "Explorer"),
                                Fmt.relative(message.createdAt)))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                } else {
                    Text(Fmt.relative(message.createdAt)).font(.app(12)).foregroundStyle(Theme.muted)
                }
                if !parts.details.isEmpty {
                    Text(parts.details).font(.app(14)).lineLimit(preview ? 2 : nil)
                }
                if !message.reply.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L.t("رد المشرف", "Admin reply")).font(.app(12, .bold)).foregroundStyle(Theme.tealText)
                        Text(message.reply).font(.app(14)).lineLimit(preview ? 2 : nil)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
        .padding(.vertical, 4)
    }

    /// Capsule colours per status: grey = received, orange-gold = under review, green = resolved, red = dismissed.
    private var badgeColors: (back: Color, text: Color) {
        switch message.status {
        case .new: (Theme.muted, Theme.muted)
        case .review: (Theme.gold, Theme.goldText)
        case .done: (Theme.success, Theme.successText)
        case .dismissed: (Theme.danger, Theme.dangerText)
        }
    }
}

/// One of the user's own messages: the activity it is about, the reason and details,
/// a status timeline and the admin's reply.
struct FeedbackDetailView: View {
    @Environment(CatalogViewModel.self) private var catalog
    let message: FeedbackMessage

    var body: some View {
        List {
            if let id = message.activityId, let item = catalog.item(id: id) {
                Section(L.t("النشاط", "Activity")) {
                    NavigationLink {
                        ItemDetailView(itemID: item.id)
                    } label: {
                        HStack(spacing: 12) {
                            ItemThumb(item: item, corner: 10)
                                .frame(width: 48, height: 48)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title).font(.app(15, .semibold)).lineLimit(2)
                                Text(L.line(item.category.title, item.area)).font(.app(12)).foregroundStyle(Theme.muted)
                            }
                        }
                    }
                }
            }
            Section(message.kind == .complaint ? L.t("بلاغك", "Your report") : L.t("رسالتك", "Your message")) {
                FeedbackRow(message: message, showSender: false, showThumb: false)
            }
            Section(L.t("الحالة", "Status")) {
                StatusTimeline(message: message)
            }
        }
        .font(.app(15))
        .navigationTitle(message.kind.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Received → Under review → Resolved (or Dismissed), with the dates the app knows.
struct StatusTimeline: View {
    let message: FeedbackMessage

    private struct Step: Identifiable {
        let id: Int
        let title: String
        let date: Date?
        let reached: Bool
        let danger: Bool
    }

    private var steps: [Step] {
        let last: Step = message.status == .dismissed
            ? Step(id: 2, title: FeedbackMessage.Status.dismissed.title, date: message.repliedAt, reached: true, danger: true)
            : Step(id: 2, title: FeedbackMessage.Status.done.title,
                   date: message.status == .done ? message.repliedAt : nil,
                   reached: message.status == .done, danger: false)
        return [
            Step(id: 0, title: FeedbackMessage.Status.new.title, date: message.createdAt, reached: true, danger: false),
            Step(id: 1, title: FeedbackMessage.Status.review.title, date: nil, reached: message.status != .new, danger: false),
            last,
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(steps) { step in
                HStack(alignment: .top, spacing: 10) {
                    VStack(spacing: 0) {
                        Image(systemName: step.reached ? (step.danger ? "xmark.circle.fill" : "checkmark.circle.fill") : "circle")
                            .font(.app(17))
                            .foregroundStyle(step.reached ? (step.danger ? Theme.dangerText : Theme.successText) : Theme.muted)
                        if step.id < steps.count - 1 {
                            Rectangle()
                                .fill(steps[step.id + 1].reached ? Theme.success.opacity(0.5) : Theme.line)
                                .frame(width: 2)
                                .frame(minHeight: 22, maxHeight: .infinity) // follows larger text sizes
                        }
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(step.title)
                            .font(.app(14, step.reached ? .semibold : .regular))
                            .foregroundStyle(step.reached ? Theme.ink : Theme.muted)
                        if let date = step.date {
                            Text(Fmt.relative(date)).font(.app(12)).foregroundStyle(Theme.muted)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Complaints & suggestions (admin)

/// Admin: every message, filtered by status and by who sent it, with a reply form.
struct AdminFeedbackView: View {
    /// Who sent the message.
    enum Sender: String, CaseIterable, Identifiable {
        case all, explorers, organizers
        var id: String { rawValue }
        var title: String {
            switch self {
            case .all: L.t("الكل", "All")
            case .explorers: L.t("المستكشفين", "Explorers")
            case .organizers: L.t("المنظمين", "Organizers")
            }
        }
    }

    @State private var messages: [FeedbackMessage] = []
    @State private var status: FeedbackMessage.Status? = nil
    @State private var sender: Sender = .all
    @State private var problem: String?

    private var bySender: [FeedbackMessage] {
        switch sender {
        case .all: messages
        case .explorers: messages.filter { !$0.fromOrganizer }
        case .organizers: messages.filter(\.fromOrganizer)
        }
    }

    var body: some View {
        List {
            Section {
                Picker(L.t("من", "From"), selection: $sender) {
                    ForEach(Sender.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                Picker(L.t("الحالة", "Status"), selection: $status) {
                    Text(L.t("الكل", "All") + " · \(bySender.count)").tag(nil as FeedbackMessage.Status?)
                    ForEach([FeedbackMessage.Status.new, .review, .done, .dismissed], id: \.self) { value in
                        Text("\(value.title) · \(bySender.filter { $0.status == value }.count)").tag(Optional(value))
                    }
                }
            }
            .listRowBackground(Color.clear)

            Section {
                let shown = bySender.filter { status == nil || $0.status == status }
                if shown.isEmpty {
                    Text(problem ?? L.t("لا يوجد شيء هنا", "Nothing here")).foregroundStyle(Theme.muted)
                }
                ForEach(shown) { message in
                    NavigationLink {
                        AdminFeedbackReplyView(message: message) { await load() }
                    } label: {
                        FeedbackRow(message: message, preview: true)
                    }
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("الشكاوى والمقترحات", "Complaints & suggestions"))
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        do {
            messages = try await ExtrasService.shared.allMessages()
            problem = nil
        } catch {
            problem = error.localizedDescription
        }
    }
}

/// Admin: one message and the reply form. The reply is shown to the sender.
struct AdminFeedbackReplyView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var message: FeedbackMessage
    let onSaved: () async -> Void
    @State private var reply: String
    @State private var saving = false
    @State private var problem: String?
    @State private var confirmDismiss = false
    @State private var dismissing = false
    /// Final polish: the penalty waiting for its confirmation tap, and what was applied.
    @State private var penalty: Penalty?
    @State private var penaltyBusy = false
    @State private var penaltyDone: String?

    /// The terms-of-use ladder: first a warning, second a suspension, third or serious removal.
    enum Penalty { case suspend, remove }

    init(message: FeedbackMessage, onSaved: @escaping () async -> Void) {
        _message = State(initialValue: message)
        self.onSaved = onSaved
        // Set once, so a reply being typed stays when the admin opens the activity and comes back.
        _reply = State(initialValue: message.reply)
    }

    var body: some View {
        Form {
            Section {
                FeedbackRow(message: message)
            }
            if let activityId = message.activityId { activitySection(activityId) }
            Section {
                TextField(L.t("مثال: شكراً، تحققنا من الأمر وتم حل المشكلة", "e.g. Thanks, we checked and it is fixed"),
                          text: $reply, axis: .vertical)
                    .lineLimit(3...8)
                Button {
                    Task { await save() }
                } label: {
                    if saving { ProgressView().frame(maxWidth: .infinity) }
                    else { Text(L.t("أرسل الرد", "Send the reply")).frame(maxWidth: .infinity) }
                }
                .disabled(reply.trimmingCharacters(in: .whitespacesAndNewlines).count < 2 || reply.count > 1000 || saving)
            } header: {
                Text(message.reply.isEmpty ? L.t("رد على الرسالة", "Reply") : L.t("عدّل ردك", "Edit your reply"))
            } footer: {
                if let problem { Text(problem).foregroundStyle(Theme.dangerText) }
                else { Text(L.t("يظهر الرد للمرسل في «الشكاوى والمقترحات».", "The sender sees the reply in “Complaints & suggestions”.")) }
            }
            if message.kind == .complaint && message.status != .dismissed {
                Section {
                    Button(role: .destructive) {
                        confirmDismiss = true
                    } label: {
                        if dismissing { ProgressView().frame(maxWidth: .infinity) }
                        else { Text(L.t("رفض الشكوى", "Dismiss the complaint")).frame(maxWidth: .infinity) }
                    }
                    .disabled(saving || dismissing)
                } footer: {
                    Text(L.t("يغلق الشكوى بدون إجراء، ويرى المرسل أنها رُفضت. إن كتبت رداً فوق فسيصله معها.",
                             "Closes the complaint without action; the sender sees it was dismissed. A reply written above goes with it."))
                }
            }
            if message.kind == .complaint, let activityId = message.activityId,
               catalog.item(id: activityId) != nil {
                penaltiesSection(activityId)
            }
        }
        .font(.app(15))
        .navigationTitle(message.kind.title)
        .navigationBarTitleDisplayMode(.inline)
        // Opening a new message tells the sender it is being looked at.
        .task {
            guard message.status == .new else { return }
            do {
                try await ExtrasService.shared.markUnderReview(message.id)
                message.status = .review
                await onSaved()
            } catch {
                // Older database rules may refuse this write: the message simply stays "new".
            }
        }
        .confirmationDialog(L.t("رفض هذه الشكوى؟", "Dismiss this complaint?"),
                            isPresented: $confirmDismiss, titleVisibility: .visible) {
            Button(L.t("رفض الشكوى", "Dismiss"), role: .destructive) { Task { await dismissComplaint() } }
            Button(L.t("إلغاء", "Cancel"), role: .cancel) {}
        } message: {
            Text(L.t("يرى المرسل أن شكواه رُفضت بدون إجراء.", "The sender sees the complaint was closed without action."))
        }
    }

    /// Final polish: penalties from the terms-of-use ladder, applied to the reported activity.
    private func penaltiesSection(_ activityId: String) -> some View {
        Section {
            Button { applyWarning() } label: {
                Label(L.t("تحذير للمنظّم", "Warn the organizer"), systemImage: "exclamationmark.triangle")
            }
            .disabled(penaltyBusy || saving)
            Button { penalty = .suspend } label: {
                Label(L.t("إيقاف الإعلان مؤقتاً", "Suspend the listing"), systemImage: "eye.slash")
            }
            .disabled(penaltyBusy || saving)
            Button(role: .destructive) { penalty = .remove } label: {
                Label(L.t("إزالة الإعلان من التطبيق", "Remove the listing"), systemImage: "trash")
            }
            .disabled(penaltyBusy || saving)
            if penaltyBusy { ProgressView() }
            if let penaltyDone {
                Label(penaltyDone, systemImage: "checkmark.circle.fill")
                    .font(.app(12)).foregroundStyle(Theme.successText)
            }
        } header: {
            Text(L.t("عقوبات", "Penalties"))
        } footer: {
            Text(L.t("حسب سلم الشروط: الأولى تحذير، الثانية إيقاف مؤقت للإعلان، والثالثة أو الخطيرة إزالة.",
                     "Per the terms ladder: first a warning, second a temporary suspension, third or serious removal."))
        }
        .confirmationDialog(penalty == .remove ? L.t("إزالة الإعلان من التطبيق؟", "Remove the listing from the app?")
                                               : L.t("إيقاف الإعلان مؤقتاً؟", "Suspend the listing?"),
                            isPresented: Binding(get: { penalty != nil }, set: { if !$0 { penalty = nil } }),
                            titleVisibility: .visible) {
            // Captured while the dialog is up: dismissal clears `penalty` before the action runs.
            let isRemove = penalty == .remove
            Button(isRemove ? L.t("إزالة", "Remove") : L.t("إيقاف مؤقت", "Suspend"), role: .destructive) {
                Task { await applyHide(activityId, remove: isRemove) }
            }
            Button(L.t("إلغاء", "Cancel"), role: .cancel) {}
        } message: {
            Text(penalty == .remove
                 ? L.t("يختفي الإعلان من التطبيق كله، ويبقى كذلك حتى يعيده مشرف من «المعروض في التطبيق».",
                       "The listing disappears from the whole app and stays out until an admin shows it again from “Listings in the app”.")
                 : L.t("يخفي الإعلان عن الزوار مؤقتاً. يمكن إظهاره لاحقاً من «المعروض في التطبيق».",
                       "Hides the listing from visitors for now. It can be shown again later from “Listings in the app”."))
        }
    }

    /// Puts the standard first-warning text in the reply box for the admin to edit and send.
    private func applyWarning() {
        let warning = L.t("تحذير أول حسب شروط الاستخدام: تحققنا من البلاغ، ويرجى تصحيح الإعلان، وإلا يوقف مؤقتاً عند تكرار المخالفة.",
                          "First warning under the terms of use: we checked this report. Please correct the listing, or it will be suspended if this happens again.")
        reply = reply.isEmpty ? warning : reply + "\n" + warning
        penaltyDone = L.t("أضيف نص التحذير إلى الرد. عدّله ثم أرسله.",
                          "The warning text was added to the reply. Edit it, then send it.")
    }

    /// Hides the reported listing (suspension and removal both keep the data, so a wrong tap can be undone).
    private func applyHide(_ activityId: String, remove: Bool) async {
        penaltyBusy = true
        problem = nil
        do {
            try await FirestoreService.shared.updateItem(id: activityId, fields: ["hidden": true])
            penaltyDone = remove ? L.t("أزيل الإعلان من التطبيق.", "The listing was removed from the app.")
                                 : L.t("أوقف الإعلان مؤقتاً.", "The listing is suspended.")
            if reply.isEmpty {
                reply = remove ? L.t("بعد التحقق من البلاغ أزلنا الإعلان من التطبيق حسب شروط الاستخدام.",
                                     "After checking this report we removed the listing from the app under the terms of use.")
                               : L.t("بعد التحقق من البلاغ أوقفنا الإعلان مؤقتاً حسب شروط الاستخدام.",
                                     "After checking this report we suspended the listing under the terms of use.")
            }
        } catch {
            problem = error.localizedDescription
        }
        penaltyBusy = false
    }

    /// Final polish: the activity a complaint is about. It opens from here while it is shown in the app.
    private func activitySection(_ activityId: String) -> some View {
        Section(L.t("النشاط", "Activity")) {
            if let item = catalog.item(id: activityId) {
                NavigationLink {
                    ItemDetailView(itemID: item.id)
                } label: {
                    HStack(spacing: 12) {
                        ItemThumb(item: item, corner: 10)
                            .frame(width: 48, height: 48)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title).font(.app(15, .semibold)).lineLimit(2)
                            Text(L.line(item.category.title, item.area)).font(.app(12)).foregroundStyle(Theme.muted)
                        }
                    }
                }
                .accessibilityHint(L.t("يفتح صفحة النشاط", "Opens the activity's page"))
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    Text(message.activityTitle ?? "").font(.app(15, .semibold))
                    Text(L.t("هذا النشاط غير معروض في التطبيق الآن.", "This activity isn't shown in the app now."))
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func save() async {
        guard let uid = session.user?.id else { return }
        saving = true
        do {
            try await ExtrasService.shared.reply(to: message.id,
                                                 text: reply.trimmingCharacters(in: .whitespacesAndNewlines), by: uid)
            await onSaved()
            dismiss()
        } catch {
            problem = error.localizedDescription
        }
        saving = false
    }

    private func dismissComplaint() async {
        guard let uid = session.user?.id else { return }
        dismissing = true
        do {
            try await ExtrasService.shared.dismiss(message.id, by: uid,
                                                   reply: String(reply.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1000)))
            await onSaved()
            dismiss()
        } catch {
            // Until the updated database rules are published, the live rules only accept "done" —
            // but only a refused write gets that hint; other errors stay a plain try-again.
            problem = FirestoreService.isPermissionDenied(error)
                ? L.t("تعذّر رفض الشكوى — تحتاج هذه الحالة نشر قواعد قاعدة البيانات المحدّثة.",
                      "The complaint couldn't be dismissed — this status needs the updated database rules to be published.")
                : L.t("تعذّر رفض الشكوى. حاول مرة أخرى.", "The complaint couldn't be dismissed. Try again.")
        }
        dismissing = false
    }
}

// MARK: - Terms of use (admin can edit)

/// The terms of use. Everyone reads them; the admin can edit them in Arabic and English.
struct TermsPageView: View {
    /// When the page opens from an action (booking, sign-up…), that action's section is shown first.
    var focus: TermsTopic? = nil

    @Environment(SessionViewModel.self) private var session
    @State private var saved: (ar: String, en: String)?
    @State private var editing = false

    private var text: String {
        if let saved { return L.t(saved.ar, saved.en) }
        return L.t(AppTexts.termsAR, AppTexts.termsEN)
    }

    /// Sprint 4: the warning about fake activities is shown on top to Activity Providers, Community Hosts,
    /// the admin, people who are signing up, and anyone who opens the terms from a listing.
    private var showsFakeListingWarning: Bool { focus == .listings || session.user?.type != .explorer }

    var body: some View {
        let terms = TermsDocument.parts(of: text)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                TermsHeader(count: terms.count, minutes: TermsDocument.readingMinutes(text))
                if let focus {
                    sectionLabel(L.t("ما يخص هذه الخطوة", "Relevant to this step"))
                    TermsTopicCard(topic: focus, highlighted: true)
                }
                if showsFakeListingWarning { FakeListingWarning() }
                sectionLabel(L.t("البنود", "The terms"))
                ForEach(terms) { TermRow(term: $0) }
                TermsFooter()
            }
            .padding()
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("شروط الاستخدام", "Terms of use"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if session.user?.isAdmin == true {
                ToolbarItem(placement: .primaryAction) {
                    Button(L.t("تعديل", "Edit")) { editing = true }
                }
            }
        }
        .sheet(isPresented: $editing) {
            NavigationStack {
                TermsEditorView(ar: saved?.ar ?? AppTexts.termsAR, en: saved?.en ?? AppTexts.termsEN,
                                hasSaved: saved != nil) { await load() }
            }
            .appLayoutDirection()
        }
        .task { await load() }
    }

    private func load() async {
        saved = try? await ExtrasService.shared.fetchTerms()
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text).font(.app(13, .semibold)).foregroundStyle(Theme.muted)
            .padding(.top, 6).padding(.horizontal, 4)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Admin: edits the terms in both languages, or goes back to the original text.
struct TermsEditorView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State var ar: String
    @State var en: String
    let hasSaved: Bool
    let onSaved: () async -> Void
    @State private var saving = false
    @State private var problem: String?

    private var isValid: Bool {
        ar.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20
            && en.trimmingCharacters(in: .whitespacesAndNewlines).count >= 20
            && ar.count <= 8000 && en.count <= 8000
    }

    var body: some View {
        Form {
            Section(L.t("العربية", "Arabic")) {
                TextEditor(text: $ar).frame(minHeight: 220).environment(\.layoutDirection, .rightToLeft)
            }
            Section("English") {
                TextEditor(text: $en).frame(minHeight: 220).environment(\.layoutDirection, .leftToRight)
            }
            Section {
                if hasSaved {
                    Button(L.t("استعادة الشروط الأصلية", "Restore the original terms"), role: .destructive) {
                        Task { await reset() }
                    }
                }
            } footer: {
                if let problem { Text(problem).foregroundStyle(Theme.dangerText) }
                else {
                    Text(L.t("يظهر هذا النص لجميع المستخدمين. ابدأ كل بند برقمه وعنوانه، مثل «3. الحجوزات:»، وابدأ البند الفرعي بـ «- »، وضع الكلمات المهمة بين ** و ** لتظهر بخط عريض.",
                             "This text is shown to every user. Start each term with its number and title, such as “3. Bookings:”, start a sub-clause with “- ”, and put important words between ** and ** to show them in bold."))
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("عدّل الشروط", "Edit the terms"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(L.t("إلغاء", "Cancel")) { dismiss() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(L.t("حفظ", "Save")) { Task { await save() } }
                    .disabled(!isValid || saving)
            }
        }
    }

    private func save() async {
        guard let uid = session.user?.id else { return }
        saving = true
        do {
            try await ExtrasService.shared.saveTerms(ar: ar.trimmingCharacters(in: .whitespacesAndNewlines),
                                                     en: en.trimmingCharacters(in: .whitespacesAndNewlines), by: uid)
            await onSaved()
            dismiss()
        } catch {
            problem = error.localizedDescription
        }
        saving = false
    }

    private func reset() async {
        saving = true
        do {
            try await ExtrasService.shared.resetTerms()
            await onSaved()
            dismiss()
        } catch {
            problem = error.localizedDescription
        }
        saving = false
    }
}

// MARK: - Privacy policy

/// The privacy policy: a header, numbered sections with sub-clauses, and a way to ask about it.
struct PrivacyPolicyView: View {
    var body: some View {
        let text = L.t(AppTexts.privacyAR, AppTexts.privacyEN)
        let parts = TermsDocument.parts(of: text)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                TermsHeader(icon: "lock.shield.fill",
                            title: L.t("سياسة الخصوصية لتطبيق ديرتنا", "Diratna privacy policy"),
                            subtitle: L.t("نحرص على حماية بياناتكم، وتوضح هذه السياسة البيانات التي نجمعها، وكيفية استخدامها وحفظها.",
                                          "We are committed to protecting your data. This policy explains what we collect, and how we use and store it."),
                            count: parts.count, minutes: TermsDocument.readingMinutes(text))
                ForEach(parts) { TermRow(term: $0) }
                TermsFooter(question: L.t("هل لديكم استفسار حول الخصوصية؟", "Have a question about privacy?"))
            }
            .padding()
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("سياسة الخصوصية", "Privacy policy"))
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// The privacy policy in a sheet with a Done button (used on the sign-up page).
struct PrivacySheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PrivacyPolicyView()
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button(L.t("تم", "Done")) { dismiss() } }
                }
        }
        .presentationDetents([.large])
        .appLayoutDirection()
    }
}

// MARK: - Contact us & support

/// The team's contact details (given by the team on 29 Dec 2026).
enum SupportContact {
    static let email = "Support@Diratna.com"
    /// WhatsApp number with the country code, digits only.
    static let whatsApp = "97336617111"
    static let whatsAppShown = "+973 3661 7111"
    /// The local number with no spaces or "+", so it reads the right way inside Arabic text.
    static let whatsAppLocal = "36617111"
}

/// How to reach the team, and a shortcut to complaints & suggestions.
struct ContactSupportView: View {
    @Environment(SessionViewModel.self) private var session

    var body: some View {
        List {
            Section {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.t("ساعات العمل", "Working hours")).font(.app(13)).foregroundStyle(Theme.muted)
                        Text(L.t("من الأحد إلى الخميس، من 8 صباحاً حتى 4 عصراً", "Sunday to Thursday, 8 AM to 4 PM"))
                    }
                } icon: { Image(systemName: "clock") }
                if let url = URL(string: "mailto:\(SupportContact.email)") {
                    Link(destination: url) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L.t("البريد الإلكتروني", "Email")).font(.app(13)).foregroundStyle(Theme.muted)
                                Text(SupportContact.email).environment(\.layoutDirection, .leftToRight)
                            }
                        } icon: { Image(systemName: "envelope") }
                    }
                }
                if let url = URL(string: "https://wa.me/\(SupportContact.whatsApp)") {
                    Link(destination: url) {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L.t("واتساب", "WhatsApp")).font(.app(13)).foregroundStyle(Theme.muted)
                                Text(L.code(SupportContact.whatsAppShown))
                            }
                        } icon: { Image(systemName: "phone.bubble") }
                    }
                }
            } header: {
                Text(L.t("الدعم الفني", "Support"))
            }

            Section {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "clock.badge.checkmark.fill")
                        .font(.app(17))
                        .foregroundStyle(Theme.tealText)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L.t("نرد خلال يوم عمل", "We reply within one working day")).font(.app(14, .semibold))
                        Text(L.t("راسلنا بالبريد أو واتساب، أو أرسل شكوى من داخل التطبيق فتصل إلى المشرف مباشرة.",
                                 "Email or WhatsApp us, or send a complaint in the app and it goes straight to the admin."))
                            .font(.app(13))
                            .foregroundStyle(Theme.muted)
                    }
                }
                .accessibilityElement(children: .combine)
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "storefront.fill")
                        .font(.app(17))
                        .foregroundStyle(Theme.tealText)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L.t("لعرض نشاطكم على ديرتنا", "Show your activity on Diratna")).font(.app(14, .semibold))
                        Text(L.t("إضافة الإعلانات والتجمعات تتطلب حساب مزوّد أو مضيف؛ تواصلوا معنا على واتساب ونرقّي حسابكم.",
                                 "Adding listings and meetups needs a provider or host account; WhatsApp us and we'll upgrade yours."))
                            .font(.app(13))
                            .foregroundStyle(Theme.muted)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            // This page is also reachable before signing in (from the terms sheet), and
            // sending needs an account, so the in-app complaints door asks for one.
            if session.user != nil {
                // No footer: the card above already says the message goes straight to the admin.
                Section {
                    NavigationLink { FeedbackView() } label: {
                        Label(L.t("الشكاوى والمقترحات", "Complaints & suggestions"), systemImage: "bubble.left.and.text.bubble.right")
                    }
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("تواصل معنا", "Contact us"))
    }
}

// MARK: - Texts

/// Long texts used by the pages above.
enum AppTexts {
    static var termsAR: String {
        """
        1. نطاق الشروط والموافقة عليها:
        - تنظّم هذه الشروط استخدام تطبيق ديرتنا وجميع خدماته، وتسري على جميع المستخدمين: المستكشفين، ومقدمي الأنشطة، ومنظمي التجمعات.
        - **يُعدّ استخدام التطبيق موافقةً صريحة على هذه الشروط**، لذا نرجو قراءتها بعناية.

        2. الحساب ومسؤولية المستخدم:
        - يلتزم المستخدم بتقديم **معلومات صحيحة ودقيقة** عند التسجيل، وباستخدام بريد إلكتروني يملكه.
        - **كلمة المرور شخصية وسرية**، ويتحمّل المستخدم مسؤولية جميع ما يتم من خلال حسابه.

        3. الحجوزات:
        - تحدد الجهة المنظمة مواعيد الفعاليات وأسعارها، ونرجو التحقق منها قبل تأكيد الحجز.
        - يلتزم المستخدم بمراجعة اليوم والوقت وعدد الأشخاص قبل تأكيد الحجز.

        4. الدفع وسياسة الاسترداد:
        - **جميع الحجوزات نهائية**، ولا يمكن إلغاؤها بعد التأكيد.
        - **لا تُسترد المبالغ المدفوعة في حال عدم الحضور.**
        - في حال إلغاء الفعالية من قِبل الجهة المنظمة، **يُعاد المبلغ كاملاً** إلى المستخدم.
        - الدفع في هذا الإصدار **تجريبي**، ولا يُخصم أي مبلغ فعلي، وجميع الأسعار بالدينار البحريني.

        5. النقاط والمكافآت:
        - يحصل المستخدم على **50 نقطة** عن كل حجز، و**20 نقطة** عن أول تقييم لكل تجربة، و**5 نقاط** عن إضافة نشاط إلى سجل الهوايات، بحد أقصى ثلاث مرات في اليوم.
        - **تُستخدم النقاط في قسم المكافآت** للحصول على خصومات تظهر فيه تكلفة كل منها، وتُستخدم المكافأة مرة واحدة في حجز واحد.
        - لا يجوز استخدام أكثر من خصم واحد في الحجز الواحد.
        - النقاط والمكافآت صالحة داخل التطبيق فقط، **ولا يمكن استبدالها بمبالغ نقدية**.
        - **يحق لديرتنا إزالة النقاط والمكافآت** التي يُحصل عليها بإساءة الاستخدام، مثل الحجوزات أو التقييمات الوهمية.

        6. التقييمات والمحتوى:
        - نرحّب بآرائكم، ونرجو أن تكون **صادقة ومحترمة** وأن تعبّر عن تجربة حقيقية.
        - **يُمنع نشر أي إساءة أو إعلانات أو معلومات شخصية عن الآخرين.**
        - يلتزم المستخدم بألّا يرفع إلا الصور التي يملكها أو يحق له استخدامها، **ولا يجوز رفع صور الآخرين دون موافقتهم**.
        - يظهر الاسم الأول للمستخدم مع تقييمه.

        7. التزامات مقدمي الأنشطة ومنظمي التجمعات:
        - **تتحقق إدارة ديرتنا من بيانات الحساب قبل السماح بإرسال أي إعلان.**
        - يجب أن تكون جميع المعلومات والصور **صحيحة ومملوكة لصاحب الإعلان**، أو أن يكون مأذوناً له باستخدامها.
        - تراجع الإدارة كل إعلان، ويحق لها رفضه مع بيان السبب.
        - تحدد الإدارة رسوم النشر؛ **يُنشر الإعلان المجاني فور اعتماده، والمدفوع بعد قبول صاحبه للرسوم ودفعها.**

        8. الأنشطة والإعلانات الوهمية:
        - **يُحظر حظراً تاماً** إرسال أي نشاط أو فعالية أو تجمع وهمي، أو أي إعلان يتضمن معلومات أو صوراً غير صحيحة أو مضللة.
        - **كل من يخالف ذلك يعرّض نفسه للمساءلة القانونية** وفقاً للأنظمة والقوانين المعمول بها في مملكة البحرين.
        - يترتب على المخالفة **إيقاف الحساب فوراً وإزالة الإعلانات المخالفة**، مع احتفاظ ديرتنا بحقها في **إبلاغ الجهات المختصة**.

        9. الشكاوى عن الأنشطة:
        - يمكن لأي مستخدم **تقديم شكوى عن أي نشاط من صفحته**، مع شرح المشكلة باختصار.
        - **الشكاوى سرية:** لا يطّلع عليها إلا إدارة ديرتنا، **ولا يُكشف اسم صاحب الشكوى للمنظّم ولا لأي مستخدم آخر**.
        - تراجع الإدارة كل شكوى وتتخذ بشأنها الإجراء المناسب وفقاً لهذه الشروط، **وترد على صاحبها في «الشكاوى والمقترحات»** في ملفه الشخصي.
        - **تُعدّ الشكوى الكاذبة أو الكيدية أو المسيئة مخالفةً لهذه الشروط**، وقد يترتب عليها اتخاذ إجراء بحق حساب صاحبها.

        10. المخالفات والعقوبات:
        - تشمل المخالفات: المعلومات أو الأسعار أو المواقع غير الصحيحة أو المضللة، والأنشطة أو الإعلانات الوهمية، والأنشطة غير الآمنة، والمحتوى غير اللائق، والاحتيال أو طلب الدفع خارج التطبيق، والإساءة إلى الآخرين، والحجوزات أو التقييمات الوهمية، والشكاوى الكاذبة أو المسيئة.
        - تُطبَّق العقوبات بشكل متدرّج: **المخالفة الأولى: إنذار**، **والثانية: إيقاف الإعلان مؤقتاً**، **والثالثة أو الجسيمة: حذف الإعلان مع إمكانية إيقاف الحساب**.
        - تُعدّ مخالفةً جسيمة كلُّ حالة احتيال، وكلُّ نشاط يعرّض سلامة الأشخاص للخطر.
        - يحق لإدارة ديرتنا **تقييد أي حساب أو إيقافه** عند مخالفة هذه الشروط.
        - نحرص على **إبلاغ صاحب الحساب بسبب الإجراء** المتخذ بحقه.

        11. الخصوصية وحماية البيانات:
        - تُحفظ بيانات الحساب والحجوزات في **Firebase**، والصور المرفوعة في **Cloudinary**.
        - **بيانات مقدمي الأنشطة ومنظمي التجمعات، ومنها السجل التجاري، لا يطّلع عليها إلا صاحبها وإدارة التطبيق.** ويُستثنى من ذلك حساب إنستغرام، فيظهر في صفحة الإعلان إذا اختار صاحبه إظهاره.
        - **لا نبيع بياناتكم** ولا نشاركها مع أي جهة إعلانية، وتوضح سياسة الخصوصية التفاصيل كاملة.

        12. تعديل الشروط والتواصل:
        - يحق لديرتنا تعديل هذه الشروط عند الحاجة، ويُنشر النص المحدّث داخل التطبيق.
        - **يُعدّ استمرار استخدام التطبيق بعد التعديل موافقةً على الشروط المحدّثة.**
        - يسعدنا استقبال استفساراتكم عبر البريد الإلكتروني \(SupportContact.email) أو واتساب \(SupportContact.whatsAppLocal).
        """
    }

    static var termsEN: String {
        """
        1. Scope and acceptance:
        - These terms govern the use of the Diratna app and all its services, and apply to all users: Explorers, Activity Providers and Community Hosts.
        - **Using the app constitutes express acceptance of these terms**, so we kindly ask you to read them carefully.

        2. Account and user responsibility:
        - Users must provide **accurate and correct information** when registering, and use an email address they own.
        - **Passwords are personal and confidential**, and users are responsible for all activity carried out through their accounts.

        3. Bookings:
        - Event times and prices are set by the organizer; we kindly ask you to check them before confirming a booking.
        - Users should review the day, time and number of people before confirming a booking.

        4. Payment and refund policy:
        - **All bookings are final** and cannot be cancelled after confirmation.
        - **Amounts paid are not refunded in case of non-attendance.**
        - If the organizer cancels the event, **the full amount is refunded** to the user.
        - Payment in this version is a **demo**, no actual amount is charged, and all prices are in Bahraini dinars.

        5. Points and rewards:
        - Users earn **50 points** for each booking, **20 points** for the first review of each experience, and **5 points** for adding an activity to their hobby log, up to three times a day.
        - **Points are used in the Rewards section** for discounts, each shown with its cost in points. A reward is used once, in one booking.
        - Only one discount may be used per booking.
        - Points and rewards are valid only within the app **and cannot be exchanged for cash**.
        - **Diratna may remove points and rewards** earned through abuse, such as fake bookings or fake reviews.

        6. Reviews and content:
        - We welcome your feedback and ask that it be **honest and respectful** and reflect a genuine experience.
        - **Insults, advertising and personal information about others are not permitted.**
        - Users may upload only photos they own or are entitled to use, **and may not upload photos of others without their consent**.
        - The user's first name appears with their review.

        7. Obligations of Activity Providers and Community Hosts:
        - **Diratna verifies account details before any listing can be submitted.**
        - All information and photos must be **accurate and owned by the advertiser**, or used with permission.
        - Diratna reviews every listing and may reject it with a stated reason.
        - Diratna sets the publishing fee: **a free listing is published once approved, and a paid listing after its owner accepts and pays the fee.**

        8. Fake activities and misleading listings:
        - **Submitting any fake activity, event or meetup is strictly prohibited**, as is any listing with false or misleading information or photos.
        - **Anyone who does so exposes themselves to legal liability** under the laws and regulations of the Kingdom of Bahrain.
        - Any violation also results in **immediate suspension of the account and removal of the violating listings**, and Diratna reserves the right to **report the matter to the competent authorities**.

        9. Complaints about an activity:
        - Any user can **send a complaint about any activity from its page**, briefly explaining the problem.
        - **Complaints are confidential:** only the Diratna administration reads them, **and the sender's name is never shown to the organizer or to other users**.
        - The administration reviews every complaint, takes the appropriate action under these terms, **and replies to the sender in “Complaints & suggestions”** in their profile.
        - **A false, malicious or abusive complaint is itself a violation of these terms**, and may lead to measures against the sender's account.

        10. Violations and penalties:
        - Violations include: false or misleading information, prices or locations; fake activities or listings; unsafe activities; inappropriate content; scams or requests to pay outside the app; abuse of others; fake bookings or reviews; and false or abusive complaints.
        - Penalties are applied step by step: **first violation: a warning**; **second: a temporary suspension of the listing**; **third or serious: removal of the listing, and the account may be suspended**.
        - Any fraud, and any activity that puts people's safety at risk, counts as a serious violation.
        - Diratna may **restrict or suspend any account** that breaches these terms.
        - We will **inform the account owner of the reason** for any measure taken.

        11. Privacy and data protection:
        - Account and booking data are stored in **Firebase**, and uploaded photos in **Cloudinary**.
        - **The details of Activity Providers and Community Hosts, including the commercial registration, are visible only to their owner and the app's administration.** The one exception is the Instagram account, which appears on a listing page when its owner chooses to show it.
        - **We do not sell your data** or share it with any advertiser; the privacy policy explains this in full.

        12. Changes to the terms and contact:
        - Diratna may amend these terms when needed, and the updated text is published in the app.
        - **Continued use of the app after an amendment constitutes acceptance of the updated terms.**
        - We are happy to receive your enquiries by email at \(SupportContact.email) or on WhatsApp at \(SupportContact.whatsAppShown).
        """
    }

    /// Sprint 4: the warning for Activity Providers and Community Hosts, stated plainly. Its "- " lines are
    /// shown as points.
    static var fakeListingWarning: String {
        L.t("""
            **إرسال أي نشاط أو فعالية أو تجمع وهمي يعرّض صاحبه للمساءلة القانونية** وفقاً للأنظمة والقوانين المعمول بها في مملكة البحرين.
            ويشمل ذلك أي إعلان يتضمن معلومات أو صوراً غير صحيحة أو مضللة، ويترتب على المخالفة ما يلي:
            - **إيقاف الحساب فوراً** وإزالة الإعلانات المخالفة.
            - **إبلاغ الجهات المختصة** واتخاذ الإجراءات القانونية اللازمة.
            """,
            """
            **Submitting any fake activity, event or meetup exposes the sender to legal liability** under the laws and regulations of the Kingdom of Bahrain.
            This includes any listing with false or misleading information or photos. Any violation results in:
            - **Immediate suspension of the account** and removal of the violating listings.
            - **Reporting the matter to the competent authorities** and taking the necessary legal action.
            """)
    }

    /// The privacy policy, written like the terms: "N. Title:" and "- " sub-clauses.
    static var privacyAR: String {
        """
        1. مقدمة:
        - نحرص في ديرتنا على **حماية خصوصيتكم وبياناتكم الشخصية**، وتوضح هذه السياسة البيانات التي نجمعها، وكيفية استخدامها وحفظها.

        2. البيانات التي نجمعها:
        - **من جميع المستخدمين:** الاسم، واسم المستخدم، والبريد الإلكتروني، والمنطقة، والاهتمامات، ومن تخرجون برفقته عادةً، والصورة الشخصية، والحجوزات، والمحفوظات، والنقاط، والتقييمات، وسجل الهوايات، والشكاوى المرسلة.
        - **من مقدمي الأنشطة ومنظمي التجمعات:** الاسم التجاري أو اسم المجتمع، والمنطقة، ورقم الهاتف، وحساب إنستغرام، ورقم السجل التجاري أو نبذة عن الخبرة.

        3. كيفية استخدام البيانات:
        - نستخدم البيانات **لتشغيل خدمات التطبيق فقط**، مثل إدارة الحساب، وإتمام الحجوزات، واحتساب النقاط، ومراجعة الإعلانات والشكاوى.

        4. حفظ البيانات:
        - تُحفظ بيانات الحساب والحجوزات في **Firebase**، والصور المرفوعة في **Cloudinary**.
        - تعمل تذكيرات التجمعات وخلاصة التقييمات والاقتراحات **داخل جهازكم**، ولا تُرسل إلى أي جهة خارجية.

        5. الاطلاع على البيانات:
        - **بيانات مقدمي الأنشطة ومنظمي التجمعات، ومنها السجل التجاري، لا يطّلع عليها إلا صاحبها وإدارة التطبيق.** ويُستثنى من ذلك حساب إنستغرام، فيظهر في صفحة الإعلان إذا اختار صاحبه إظهاره.
        - يظهر **الاسم الأول فقط** مع التقييمات، **ولا يُعرض البريد الإلكتروني** للمستخدمين الآخرين داخل التطبيق.
        - **الشكاوى عن الأنشطة سرية:** لا يطّلع عليها إلا إدارة التطبيق، ولا يُكشف اسم صاحب الشكوى للمنظّم ولا لأي مستخدم آخر.

        6. مشاركة البيانات:
        - **لا نبيع بياناتكم**، ولا نشاركها مع أي جهة إعلانية.

        7. حقوقكم وحذف البيانات:
        - يمكنكم تحديث بياناتكم في أي وقت من ملفكم الشخصي.
        - يمكنكم **حذف حسابكم** في أي وقت من قسم «الحساب والأمان»، **ويُحذف معه ملفكم الشخصي واسم المستخدم وسجل الهوايات وبيانات الدخول**.
        - تبقى الحجوزات والتقييمات وطلبات الإعلانات والشكاوى السابقة محفوظة لأغراض تشغيل التطبيق، وكذلك الصور المرفوعة على **Cloudinary**، ويمكنكم طلب حذفها بالتواصل معنا.

        8. التواصل:
        - يسعدنا استقبال استفساراتكم المتعلقة بالخصوصية عبر البريد الإلكتروني \(SupportContact.email) أو واتساب \(SupportContact.whatsAppLocal).
        """
    }

    static var privacyEN: String {
        """
        1. Introduction:
        - At Diratna, we are committed to **protecting your privacy and personal data**. This policy explains what data we collect, and how we use and store it.

        2. Data we collect:
        - **From all users:** name, username, email address, area, interests, who you usually go out with, profile photo, bookings, saved items, points, reviews, hobby log and the complaints you send.
        - **From Activity Providers and Community Hosts:** business or community name, area, phone number, Instagram account, and commercial registration number or a short note on experience.

        3. How we use the data:
        - We use the data **only to operate the app's services**, such as managing accounts, completing bookings, calculating points and reviewing listings and complaints.

        4. Data storage:
        - Account and booking data are stored in **Firebase**, and uploaded photos in **Cloudinary**.
        - Meetup reminders, Review highlights and suggestions work **on your device** and are not sent to any third party.

        5. Access to data:
        - **The details of Activity Providers and Community Hosts, including the commercial registration, are visible only to their owner and the app's administration.** The one exception is the Instagram account, which appears on a listing page when its owner chooses to show it.
        - **Only your first name** appears with your reviews, **and your email address is not shown** to other users in the app.
        - **Complaints about activities are confidential:** only the app's administration reads them, and the sender's name is never shown to the organizer or to other users.

        6. Data sharing:
        - **We do not sell your data** or share it with any advertiser.

        7. Your rights and data deletion:
        - You may update your details at any time from your profile.
        - You may **delete your account** at any time from “Account & security”. **This deletes your profile, username, hobby log and login.**
        - Past bookings, reviews, listing requests and complaints are kept for the app's records, as are photos uploaded to **Cloudinary**. You can ask us to delete them by contacting us.

        8. Contact:
        - We are happy to receive your privacy enquiries by email at \(SupportContact.email) or on WhatsApp at \(SupportContact.whatsAppShown).
        """
    }
}
