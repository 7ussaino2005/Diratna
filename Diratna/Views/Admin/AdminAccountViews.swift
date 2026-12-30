// Diratna – F10 · Admin: accounts and access (restrict, ban, restore)

import SwiftUI

// MARK: - Accounts list

/// Every account, with search and a status filter. Tapping one opens its access page (F10).
struct AdminAccountsView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var viewModel = AccountsViewModel()

    /// The list could not be loaded at all, so there is nothing to count, filter or open.
    private var loadFailed: Bool { viewModel.errorMessage != nil && viewModel.accounts.isEmpty }

    var body: some View {
        List {
            if !loadFailed { content }
        }
        .overlay {
            if loadFailed {
                VStack(spacing: 4) {
                    EmptyStateView(icon: "wifi.exclamationmark", title: L.t("تعذّر تحميل الحسابات", "Couldn't load accounts"),
                                   message: viewModel.errorMessage)
                        .fixedSize(horizontal: false, vertical: true)
                    Button(L.t("حاول مرة أخرى", "Try again")) { Task { await viewModel.load() } }
                        .font(.app(15, .semibold))
                        .disabled(viewModel.isLoading)
                }
            }
        }
        .searchable(text: $viewModel.search, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: L.t("ابحث بالاسم أو البريد الإلكتروني", "Search by name or email"))
        .font(.app(15))
        .navigationTitle(L.t("الحسابات", "Accounts"))
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }

    /// The counters, the status filter and the accounts.
    @ViewBuilder private var content: some View {
        Section {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                AdminStatTile(title: AccountStatus.active.title, value: viewModel.count(.active), color: Theme.successText)
                AdminStatTile(title: AccountStatus.restricted.title, value: viewModel.count(.restricted), color: Theme.goldText)
                AdminStatTile(title: AccountStatus.banned.title, value: viewModel.count(.banned), color: Theme.dangerText)
                AdminStatTile(title: L.t("الكل", "Total"), value: viewModel.accounts.count, color: Theme.tealText)
            }
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())
        }
        Section {
            Picker(L.t("الحالة", "Status"), selection: $viewModel.filter) {
                Text(L.t("الكل", "All")).tag(AccountStatus?.none)
                ForEach(AccountStatus.allCases) { status in
                    Text(status.title).tag(AccountStatus?.some(status))
                }
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
        }
        Section {
            if viewModel.shown.isEmpty && !viewModel.isLoading && viewModel.errorMessage == nil {
                Text(L.t("لا توجد حسابات هنا", "No accounts here")).foregroundStyle(Theme.muted)
            }
            ForEach(viewModel.shown) { account in
                NavigationLink {
                    AdminAccountDetailView(viewModel: viewModel, accountID: account.id)
                } label: {
                    AccountRow(account: account, isMe: account.id == session.user?.id)
                }
            }
        }
    }
}

/// One account in the list: photo, name, email, type and status.
private struct AccountRow: View {
    let account: AppUser
    let isMe: Bool

    var body: some View {
        HStack(spacing: 12) {
            ProfileAvatar(user: account, size: 44)
                .overlay(Circle().stroke(Theme.line))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(isMe ? L.line(account.fullName, L.t("أنت", "You")) : account.fullName)
                    .font(.app(15, .semibold))
                    .lineLimit(1)
                Text(L.line(L.code(account.email), account.type.title))
                    .font(.app(12)).foregroundStyle(Theme.muted)
                    .lineLimit(2)
            }
            Spacer(minLength: 6)
            AccessPill(status: account.status)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - One account (restrict / ban / restore)

/// One account: who it is, what it may do now, and the buttons that change it (F10).
struct AdminAccountDetailView: View {
    let viewModel: AccountsViewModel
    let accountID: String

    @Environment(SessionViewModel.self) private var session
    /// The status the admin is about to give: opens the reason sheet.
    @State private var target: AccountStatus?
    @State private var confirmRestore = false
    /// Final polish: the type the admin is about to give: opens the confirmation.
    @State private var newRole: UserType?
    @State private var working = false

    private var account: AppUser? { viewModel.account(id: accountID) }

    var body: some View {
        if let account {
            let manageable = viewModel.canManage(account, by: session.user)
            List {
                Section {
                    HStack(spacing: 14) {
                        ProfileAvatar(user: account, size: 64)
                            .overlay(Circle().stroke(Theme.line))
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(account.fullName).font(.app(19, .bold))
                            Text(L.code(account.email)).font(.app(13)).foregroundStyle(Theme.muted)
                            AccessPill(status: account.status)
                        }
                    }
                    if let error = viewModel.errorMessage { Text(error).foregroundStyle(Theme.dangerText) }
                }
                Section(L.t("البيانات", "Details")) {
                    LabeledContent(L.t("نوع الحساب", "Account type"), value: account.type.title)
                    // Final polish: only an admin moves an account between the three types —
                    // never their own account, never an admin's, never to admin (firestore.rules).
                    if manageable {
                        Menu {
                            ForEach([UserType.explorer, .provider, .host], id: \.self) { role in
                                if role != account.type {
                                    Button(role.title, systemImage: role.icon) { newRole = role }
                                }
                            }
                        } label: {
                            Label(L.t("تغيير نوع الحساب", "Change account type"),
                                  systemImage: "arrow.triangle.2.circlepath")
                                .font(.app(15, .semibold))
                                .foregroundStyle(Theme.tealText)
                        }
                        .disabled(working)
                        .confirmationDialog(L.t("تغيير نوع الحساب؟", "Change the account type?"),
                                            isPresented: Binding(get: { newRole != nil },
                                                                 set: { if !$0 { newRole = nil } }),
                                            titleVisibility: .visible, presenting: newRole) { role in
                            Button(L.t("اجعله \(role.title)", "Make it \(role.title)")) {
                                changeRole(account, to: role)
                            }
                        } message: { role in
                            Text(role.isOrganizer
                                 ? L.t("سيصبح الحساب «\(role.title)»، ويبدأ توثيق جديد قبل أن يضيف أي إعلان.",
                                       "The account becomes \(role.title), and a fresh verification starts before it can add listings.")
                                 : L.t("يعود الحساب مستكشفاً، ويُزال توثيق المنظّم.",
                                       "The account goes back to Explorer, and the organizer verification is removed."))
                        }
                    }
                    LabeledContent(L.t("البريد الإلكتروني", "Email"), value: account.email)
                    if !account.details.summary.isEmpty { LabeledContent(L.t("عن الحساب", "About"), value: account.details.summary) }
                    if !account.details.registration.isEmpty { LabeledContent(L.t("السجل التجاري", "CR number"), value: L.code(account.details.registration)) }
                    LabeledContent(L.t("النقاط", "Points"), value: "\(account.points)")
                }
                Section {
                    Label(account.status.detail, systemImage: account.status.icon)
                        .foregroundStyle(account.status.color)
                    if account.status != .active {
                        AccessFacts(access: account.access, setBy: viewModel.name(ofAdmin: account.access.changedBy))
                    } else if account.access.status == .restricted {
                        // The end date passed, so the account is active again without an admin.
                        Text(L.t("انتهت مدة التقييد، وعاد الحساب نشطاً.", "The restriction ended by itself. The account is active again."))
                            .font(.app(13)).foregroundStyle(Theme.muted)
                    }
                } header: {
                    Text(L.t("الصلاحية", "Access"))
                } footer: {
                    if !manageable {
                        Text(account.id == session.user?.id
                             ? L.t("لا يمكنك تغيير صلاحية حسابك.", "You can't change the access of your own account.")
                             : L.t("لا يمكن تقييد حسابات المشرفين أو حظرها.", "Admin accounts can't be restricted or banned."))
                    }
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("صلاحية الحساب", "Account access"))
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                if manageable { actions(account) }
            }
            .sheet(item: $target) { status in
                AccessSheet(account: account, target: status) { reasons, note, until in
                    change(account, to: status, reasons: reasons, note: note, until: until)
                }
            }
        }
    }

    /// Two buttons: the two statuses the account does not have now.
    private func actions(_ account: AppUser) -> some View {
        HStack(spacing: 12) {
            if account.status != .active {
                Button { confirmRestore = true } label: {
                    if working { ProgressView().tint(.white) } else { Label(L.t("أعِد الصلاحية", "Restore"), systemImage: "arrow.uturn.backward") }
                }
                .buttonStyle(PrimaryButtonStyle(color: Theme.success))
                // On the button, so the question opens next to it.
                .confirmationDialog(L.t("هل تريد إعادة الصلاحية الكاملة إلى \(account.fullName)؟", "Give \(account.fullName) full access again?"),
                                    isPresented: $confirmRestore, titleVisibility: .visible) {
                    Button(L.t("أعِد الصلاحية", "Restore access")) { change(account, to: .active) }
                }
            }
            if account.status != .restricted {
                Button { target = .restricted } label: { Label(L.t("قيّد", "Restrict"), systemImage: AccountStatus.restricted.icon) }
                    .buttonStyle(PrimaryButtonStyle(color: Color(hex: 0x946510))) // dark gold: white text on it is 5:1
            }
            if account.status != .banned {
                Button { target = .banned } label: { Label(L.t("احظر", "Ban"), systemImage: AccountStatus.banned.icon) }
                    .buttonStyle(PrimaryButtonStyle(color: Theme.danger))
            }
        }
        .disabled(working)
        .padding()
        .background(.bar)
    }

    private func change(_ account: AppUser, to status: AccountStatus, reasons: [AccessReason] = [],
                        note: String = "", until: Date? = nil) {
        working = true
        Task {
            _ = await viewModel.setAccess(account, to: status, reasons: reasons, note: note, until: until, by: session.user)
            working = false
        }
    }

    /// Final polish: gives the account another type (explorer, provider or host).
    private func changeRole(_ account: AppUser, to role: UserType) {
        working = true
        Task {
            _ = await viewModel.setRole(account, to: role, by: session.user)
            working = false
        }
    }
}

// MARK: - Reason sheet

/// The admin says why, and for a restriction how long. A reason is required (F10).
struct AccessSheet: View {
    let account: AppUser
    /// `.restricted` or `.banned`.
    let target: AccountStatus
    var onConfirm: (_ reasons: [AccessReason], _ note: String, _ until: Date?) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<AccessReason> = []
    @State private var note = ""
    @State private var length = RestrictionLength.week

    private var hasReason: Bool {
        !selected.isEmpty || !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(L.line(account.fullName, L.code(account.email))).font(.app(14, .semibold))
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L.t("لن يتمكن هذا الحساب من:", "This account will lose:"))
                        ForEach(target.blocked, id: \.self) { line in
                            Label(line, systemImage: "xmark.circle")
                        }
                    }
                }
                Section(L.t("السبب (يراه صاحب الحساب)", "Reason (the account owner sees it)")) {
                    ForEach(AccessReason.allCases) { reason in
                        Button {
                            if selected.contains(reason) { selected.remove(reason) } else { selected.insert(reason) }
                        } label: {
                            HStack {
                                Text(reason.title).foregroundStyle(Theme.ink)
                                Spacer()
                                if selected.contains(reason) {
                                    Image(systemName: "checkmark").foregroundStyle(Theme.dangerText).accessibilityHidden(true)
                                }
                            }
                        }
                        .accessibilityAddTraits(selected.contains(reason) ? .isSelected : [])
                    }
                }
                Section(L.t("ملاحظة (اختياري)", "Note (optional)")) {
                    TextField(L.t("مثال: 3 إعلانات بمعلومات خاطئة", "e.g. three listings with wrong information"), text: $note, axis: .vertical)
                        .lineLimit(2...5)
                        .onChange(of: note) { if note.utf16.count > AccountAccess.noteLimit { note = AccountAccess.clip(note) } }
                }
                if target == .restricted {
                    Section {
                        Picker(L.t("المدة", "Duration"), selection: $length) {
                            ForEach(RestrictionLength.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    } header: {
                        Text(L.t("المدة", "Duration"))
                    } footer: {
                        Text(length == .open
                             ? L.t("يبقى الحساب مقيّداً حتى يرفع أحد المشرفين القيد.", "It stays restricted until an admin lifts it.")
                             : L.t("ينتهي التقييد تلقائياً بعد انقضاء المدة.", "The restriction ends by itself after this time."))
                    }
                }
            }
            .font(.app(15))
            .navigationTitle(target == .banned ? L.t("حظر الحساب", "Ban account") : L.t("تقييد الحساب", "Restrict account"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(target == .banned ? L.t("احظر", "Ban") : L.t("قيّد", "Restrict"), role: .destructive) {
                        onConfirm(Array(selected), note, target == .restricted ? length.end : nil)
                        dismiss()
                    }
                    .disabled(!hasReason) // a reason is required
                }
            }
        }
        .presentationDetents([.large])
        .presentationBackground(Color(uiColor: .systemGroupedBackground)) // Solid, so the page behind does not show through
        .appLayoutDirection()
    }
}
