// Diratna – F11 · Admin dashboard

import SwiftUI

// MARK: - Admin dashboard

/// Admins review shop / event / ad requests. Rejecting always requires a reason.
struct AdminDashboardView: View {
    @State private var viewModel = RequestsViewModel()
    @State private var filter: ListingRequest.Status? = .pending

    private var shown: [ListingRequest] {
        guard let filter else { return viewModel.requests }
        return viewModel.requests.filter { $0.status == filter }
    }

    var body: some View {
        List {
            // F10: every account, with restrict / ban / restore.
            Section {
                NavigationLink { AdminAccountsView() } label: {
                    Label(L.t("الحسابات والصلاحيات", "Accounts & access"), systemImage: "person.2.fill")
                }
            }
            Section {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    AdminStatTile(title: L.t("طلبات جديدة", "New"), value: viewModel.count(.pending), color: Theme.goldText)
                    AdminStatTile(title: L.t("مقبولة", "Approved"), value: viewModel.count(.approved), color: Theme.successText)
                    AdminStatTile(title: L.t("مرفوضة", "Rejected"), value: viewModel.count(.rejected), color: Theme.dangerText)
                    AdminStatTile(title: L.t("الكل", "Total"), value: viewModel.requests.count, color: Theme.tealText)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section {
                Picker(L.t("الحالة", "Status"), selection: $filter) {
                    Text(L.t("جديدة", "New")).tag(ListingRequest.Status?.some(.pending))
                    Text(L.t("مقبولة", "Approved")).tag(ListingRequest.Status?.some(.approved))
                    Text(L.t("مرفوضة", "Rejected")).tag(ListingRequest.Status?.some(.rejected))
                    Text(L.t("الكل", "All")).tag(ListingRequest.Status?.none)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            }
            Section {
                if shown.isEmpty && !viewModel.isLoading {
                    Text(L.t("ما في طلبات هني", "No requests here")).foregroundStyle(Theme.muted)
                }
                ForEach(shown) { request in
                    NavigationLink {
                        AdminRequestDetailView(viewModel: viewModel, requestID: request.id)
                    } label: {
                        RequestRow(request: request)
                    }
                }
            }
        }
        .overlay {
            if let error = viewModel.errorMessage, viewModel.requests.isEmpty {
                EmptyStateView(icon: "wifi.exclamationmark", title: L.t("ما قدرنا نحمّل الطلبات", "Couldn't load requests"), message: error)
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("لوحة الأدمن", "Admin panel"))
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }
}

/// One number at the top of an admin screen (requests and accounts use it).
struct AdminStatTile: View {
    let title: String
    let value: Int
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(value)").font(.app(26, .bold)).foregroundStyle(color)
            Text(title).font(.app(12)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Request detail (approve / reject)

/// All the details of one request, with Approve and Reject (F11).
struct AdminRequestDetailView: View {
    let viewModel: RequestsViewModel
    let requestID: String

    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var showReject = false
    @State private var working = false

    private var request: ListingRequest? { viewModel.requests.first { $0.id == requestID } }

    var body: some View {
        if let request {
            List {
                Section {
                    HStack {
                        Label(request.kind.title, systemImage: request.kind.icon).foregroundStyle(Theme.tealText)
                        Spacer()
                        StatusPill(status: request.status)
                    }
                    Text(request.title).font(.app(20, .bold))
                    if let error = viewModel.errorMessage { Text(error).foregroundStyle(Theme.dangerText) }
                }
                // Sprint 4 (F8): the admin sees every photo, cover first, before deciding.
                let photos = request.photoURLs.isEmpty ? [request.logoURL].compactMap { $0 } : request.photoURLs
                if !photos.isEmpty {
                    Section(L.t("الصور (\(photos.count))", L.plural(photos.count, "photo", "photos"))) {
                        ListingPhotoGallery(urls: photos)
                            .frame(height: 230)
                            .listRowInsets(EdgeInsets())
                    }
                }
                Section {
                    if let confirmedAt = request.confirmedAt {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(L.t("أكّد صاحب الطلب إن المعلومات صحيحة", "The owner confirmed the information is true"))
                                Text(L.line(Fmt.fullDay(confirmedAt), Fmt.time(confirmedAt))).font(.app(12))
                            }
                        } icon: {
                            Image(systemName: "checkmark.shield.fill")
                        }
                        .foregroundStyle(Theme.successText)
                    } else {
                        Label(L.t("ما فيه تأكيد سياسة الإعلان الصادق على هالطلب", "No honest listing confirmation on this request"),
                              systemImage: "exclamationmark.shield")
                            .foregroundStyle(Theme.goldText)
                    }
                }
                Section(L.t("البيانات", "Details")) {
                    LabeledContent(L.t("الجهة", "Organizer"), value: request.ownerName)
                    LabeledContent(L.t("المنطقة", "Area"), value: Area.title(for: request.area))
                    LabeledContent(L.t("العنوان", "Address"), value: request.place)
                    LabeledContent(L.t("التاريخ", "Dates"), value: Fmt.range(request.start, request.end))
                    LabeledContent(L.t("الوقت", "Time"), value: request.dates)
                    if request.capacity > 0 { LabeledContent(L.t("المقاعد", "Seats"), value: "\(request.capacity)") }
                    if request.kind == .gathering {
                        LabeledContent(L.t("الفئة", "Group"), value: MeetupGroup(rawValue: request.group ?? "")?.title ?? "")
                        LabeledContent(L.t("نقطة التجمع", "Meeting point"), value: request.meetPoint)
                    }
                    if request.kind == .ad {
                        LabeledContent(L.t("مكان الإعلان", "Placement"), value: AdPlacement(rawValue: request.adPlacement ?? "")?.title ?? "")
                        LabeledContent(L.t("المدة", "Duration"), value: L.t("\(request.adDays) أيام", L.plural(request.adDays, "day", "days")))
                        LabeledContent(L.t("التكلفة", "Cost"), value: Fmt.price(request.adCost))
                    } else {
                        LabeledContent(L.t("السعر", "Price"), value: Fmt.price(request.price))
                    }
                    LabeledContent(L.t("التواصل", "Contact"), value: request.contact)
                }
                Section(L.t("الوصف", "Description")) { Text(request.about) }
                if request.status == .rejected, let reason = request.reason {
                    Section(L.t("سبب الرفض", "Rejection reason")) { Text(reason).foregroundStyle(Theme.dangerText) }
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("مراجعة الطلب", "Review request"))
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                if request.status == .pending {
                    HStack(spacing: 12) {
                        Button { showReject = true } label: { Label(L.t("رفض", "Reject"), systemImage: "xmark") }
                            .buttonStyle(PrimaryButtonStyle(color: Theme.danger))
                        Button {
                            working = true
                            Task {
                                let done = await viewModel.approve(request, catalog: catalog)
                                working = false
                                if done { dismiss() }
                            }
                        } label: {
                            if working { ProgressView().tint(.white) } else { Label(L.t("قبول", "Approve"), systemImage: "checkmark") }
                        }
                        .buttonStyle(PrimaryButtonStyle(color: Theme.success))
                        .disabled(working)
                    }
                    .padding()
                    .background(.bar)
                }
            }
            .sheet(isPresented: $showReject) {
                RejectSheet(request: request) { reason in
                    Task {
                        if await viewModel.reject(request, reason: reason) { dismiss() }
                    }
                }
            }
        }
    }
}

// MARK: - Reject with reason

/// The admin must give a reason, which the shop can read.
struct RejectSheet: View {
    let request: ListingRequest
    var onReject: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<String> = []
    @State private var note = ""

    private var reason: String {
        let chips = RequestsViewModel.rejectReasons.filter { selected.contains($0) }.joined(separator: L.t("، ", ", "))
        let text = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return [chips, text].filter { !$0.isEmpty }.joined(separator: ": ")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(L.line(request.title, request.ownerName)).font(.app(14, .semibold))
                }
                Section(L.t("سبب الرفض (يوصل للمحل)", "Reason (sent to the shop)")) {
                    ForEach(RequestsViewModel.rejectReasons, id: \.self) { r in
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
                Section(L.t("اكتب له شنو يعدل", "Tell them what to fix")) {
                    TextField(L.t("مثال: ضيف صور واضحة للمحل", "e.g. add clear photos of the shop"), text: $note, axis: .vertical)
                        .lineLimit(3...6)
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("رفض الطلب", "Reject request"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("ارفض", "Reject"), role: .destructive) {
                        onReject(reason)
                        dismiss()
                    }
                    .disabled(reason.isEmpty) // a reason is required
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color(uiColor: .systemGroupedBackground)) // Solid, so the page behind does not show through
    }
}
