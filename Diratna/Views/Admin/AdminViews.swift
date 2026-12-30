// Diratna – F11 · Admin dashboard

import SwiftUI

// MARK: - Admin dashboard

/// Admins review shop / event / ad requests. Rejecting always requires a reason.
/// Opened from the admin's Profile.
struct AdminDashboardView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @State private var viewModel = RequestsViewModel()
    @State private var filter: ListingRequest.Status? = .pending
    @State private var confirmSeed = false
    /// Sprint 4: adding seats to full meetups, and what happened.
    @State private var confirmSeats = false
    @State private var seatsMessage: String?
    /// Final polish: today-at-a-glance numbers. `bookings` stays nil while the live rules
    /// refuse admin reads of bookings, and the two booking cards then show a dash.
    @State private var bookings: [Booking]?
    @State private var openReports: Int?

    private var shown: [ListingRequest] {
        guard let filter else { return viewModel.requests }
        return viewModel.requests.filter { $0.status == filter }
    }

    /// Sprint 4: what organizers paid to publish their listings (the amount saved with each payment).
    private var listingIncome: String {
        Fmt.money(viewModel.requests.filter(\.isPaid).reduce(0) { $0 + $1.amountPaid })
    }

    /// Bookings made today, Bahrain time, or nil while bookings are unreadable.
    private var todayBookings: Int? {
        guard let bookings else { return nil }
        let start = PrayerTime.calendar.startOfDay(for: Date())
        return bookings.filter { $0.createdAt >= start }.count
    }

    /// Booking money taken over the last 7 calendar days, today included, or nil while bookings are unreadable.
    private var weekRevenue: Double? {
        guard let bookings else { return nil }
        let calendar = PrayerTime.calendar
        let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: Date())) ?? Date()
        return bookings.filter { $0.createdAt >= start }.reduce(0) { $0 + $1.total }
    }

    var body: some View {
        List {
            // Final polish: the dashboard opens with summary cards.
            Section {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    summaryCard(icon: "tray.full.fill", tint: Theme.gold,
                                title: L.t("طلبات تنتظر", "Pending listings"),
                                value: "\(viewModel.count(.pending))")
                    summaryCard(icon: "flag.fill", tint: Theme.danger,
                                title: L.t("بلاغات مفتوحة", "Open reports"),
                                value: openReports.map { "\($0)" } ?? "—")
                    summaryCard(icon: "ticket.fill", tint: Theme.teal,
                                title: L.t("حجوزات اليوم", "Today's bookings"),
                                value: todayBookings.map(String.init) ?? "—")
                    summaryCard(icon: "banknote.fill", tint: Theme.success,
                                title: L.t("إيراد الأسبوع", "Revenue this week"),
                                value: weekRevenue.map { Fmt.money($0) } ?? "—")
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section { AdminInsightsLink() }
            // Sprint 4: organizer verification, fixing or hiding what is shown in the app, and the
            // listing income with its payment log (references, amounts and payment methods for audits).
            Section {
                NavigationLink { AdminOrganizersView() } label: {
                    Label(L.t("توثيق المنظّمين", "Organizer verification"), systemImage: "checkmark.seal.fill")
                }
                NavigationLink { AdminListingsView() } label: {
                    Label(L.t("المعروض في التطبيق", "Listings in the app"), systemImage: "square.stack.fill")
                }
                NavigationLink { AdminIncomeView(viewModel: viewModel) } label: {
                    LabeledContent {
                        Text(listingIncome).fontWeight(.semibold).foregroundStyle(Theme.successText)
                    } label: {
                        Label(L.t("دخل الإعلانات", "Listing income"), systemImage: "banknote.fill")
                    }
                }
                // Final polish: every booking payment, with references and revenue.
                NavigationLink { AdminPaymentsView() } label: {
                    Label(L.t("المدفوعات", "Payments"), systemImage: "creditcard.fill")
                }
            }
            // F10: every account, with restrict / ban / restore.
            Section {
                NavigationLink { AdminAccountsView() } label: {
                    Label(L.t("الحسابات والصلاحيات", "Accounts & access"), systemImage: "person.2.fill")
                }
                // Sprint 4: complaints & suggestions from visitors and organizers, with replies.
                NavigationLink { AdminFeedbackView() } label: {
                    Label(L.t("الشكاوى والمقترحات", "Complaints & suggestions"), systemImage: "bubble.left.and.text.bubble.right.fill")
                }
                // Sprint 4: the admin edits the terms of use (the Edit button on the terms page).
                NavigationLink { TermsPageView() } label: {
                    Label(L.t("تعديل شروط الاستخدام", "Edit the terms of use"), systemImage: "doc.text.fill")
                }
            }
            Section {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    AdminStatTile(title: L.t("طلبات جديدة", "New"), value: viewModel.count(.pending), color: Theme.goldText)
                    AdminStatTile(title: L.t("منشورة", "Published"), value: viewModel.count(.approved), color: Theme.successText)
                    AdminStatTile(title: L.t("مرفوضة", "Rejected"), value: viewModel.count(.rejected), color: Theme.dangerText)
                    AdminStatTile(title: L.t("الكل", "Total"), value: viewModel.requests.count, color: Theme.tealText)
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
            Section {
                Picker(L.t("الحالة", "Status"), selection: $filter) {
                    Text(L.t("جديدة", "New")).tag(ListingRequest.Status?.some(.pending))
                    Text(L.t("تنتظر الدفع", "To pay")).tag(ListingRequest.Status?.some(.priced))
                    Text(L.t("منشورة", "Published")).tag(ListingRequest.Status?.some(.approved))
                    Text(L.t("مرفوضة", "Rejected")).tag(ListingRequest.Status?.some(.rejected))
                    Text(L.t("الكل", "All")).tag(ListingRequest.Status?.none)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
            }
            Section {
                if shown.isEmpty && !viewModel.isLoading {
                    Text(L.t("لا توجد طلبات هنا", "No requests here")).foregroundStyle(Theme.muted)
                }
                ForEach(shown) { request in
                    NavigationLink {
                        AdminRequestDetailView(viewModel: viewModel, requestID: request.id)
                    } label: {
                        RequestRow(request: request)
                    }
                }
            }
            // For the demo: uploads the sample places and requests. Kept at the bottom, out of the daily work.
            Section {
                Button { confirmSeed = true } label: {
                    Label(L.t("تحميل البيانات التجريبية", "Load demo data"), systemImage: "square.and.arrow.down")
                }
                // Sprint 4: full meetups get more seats in Firestore, so people can join them again.
                // Ended activities need no button: the app renews them by itself (Item.renewIfEnded).
                Button { confirmSeats = true } label: {
                    Label(L.t("إتاحة \(CatalogViewModel.extraSeats) مقاعد إضافية في التجمعات المكتملة",
                              "Add \(CatalogViewModel.extraSeats) seats to full meetups"),
                          systemImage: "person.badge.plus")
                }
                .disabled(catalog.fullMeetupsCount == 0 || catalog.isLoading)
            } header: {
                Text(L.t("للعرض التجريبي", "For the demo"))
            } footer: {
                Text(L.t("يرفع الأماكن والطلبات التجريبية، ويحدّث نصوصها دون حذف الحجوزات والتقييمات.",
                         "Uploads the sample places and requests, and updates their texts without removing bookings or reviews."))
            }
        }
        .confirmationDialog(L.t("تحميل البيانات التجريبية إلى Firestore؟", "Upload demo data to Firestore?"), isPresented: $confirmSeed, titleVisibility: .visible) {
            Button(L.t("تحميل", "Upload")) { Task { await catalog.seedDemoData() } }
        }
        .confirmationDialog(L.t("إتاحة مقاعد في التجمعات المكتملة؟", "Add seats to full meetups?"), isPresented: $confirmSeats, titleVisibility: .visible) {
            Button(L.t("إتاحة المقاعد", "Add seats")) {
                Task {
                    if let count = await catalog.addSeatsToFullMeetups() {
                        seatsMessage = count == 0
                            ? L.t("لا توجد تجمعات مكتملة حالياً.", "No meetups are full right now.")
                            : L.t("أُضيفت \(CatalogViewModel.extraSeats) مقاعد إلى كل تجمّع مكتمل. عدد التجمعات: \(count).",
                                  "Added \(CatalogViewModel.extraSeats) seats to \(L.plural(count, "meetup", "meetups")).")
                    } else {
                        seatsMessage = catalog.errorMessage ?? L.t("تعذّرت إضافة المقاعد. حاول مرة أخرى.", "Couldn't add the seats. Try again.")
                    }
                }
            }
        } message: {
            Text(L.t("ستُضاف \(CatalogViewModel.extraSeats) مقاعد إلى كل تجمّع مكتمل في قاعدة البيانات المشتركة، ليتمكّن الأعضاء من التسجيل مجدداً. عدد التجمعات المكتملة: \(catalog.fullMeetupsCount).",
                     "Each full meetup gets \(CatalogViewModel.extraSeats) more seats in the shared database, so people can join again. Full meetups: \(catalog.fullMeetupsCount)."))
        }
        .alert(L.t("مقاعد التجمعات", "Meetup seats"),
               isPresented: Binding(get: { seatsMessage != nil }, set: { if !$0 { seatsMessage = nil } })) {
            Button(L.t("حسناً", "OK"), role: .cancel) { }
        } message: {
            Text(seatsMessage ?? "")
        }
        .overlay {
            if let error = viewModel.errorMessage, viewModel.requests.isEmpty {
                EmptyStateView(icon: "wifi.exclamationmark", title: L.t("تعذّر تحميل الطلبات", "Couldn't load requests"), message: error)
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("لوحة الإشراف", "Admin panel"))
        // The catalog loads too, so the full-meetups button counts seats that visitors took after sign-in.
        .task { await viewModel.load(); await catalog.load(); await loadGlance() }
        .refreshable { await viewModel.load(); await catalog.load(); await loadGlance() }
    }

    /// Loads the glance-card numbers. A refused bookings read (live rules) just leaves dashes.
    private func loadGlance() async {
        // Reports are complaints that are not closed yet; a failed read shows "—", never a false 0.
        openReports = (try? await ExtrasService.shared.allMessages())?
            .filter { $0.kind == .complaint && ($0.status == .new || $0.status == .review) }.count
        bookings = try? await FirestoreService.shared.fetchAllBookings()
    }

    private func summaryCard(icon: String, tint: Color, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.app(14, .semibold)).foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .accessibilityHidden(true)
            Text(value).font(.app(21, .heavy)).foregroundStyle(Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.5).monospacedDigit()
            Text(title).font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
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
    @State private var showApprove = false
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
                // Sprint 4: the price the admin set, and whether the organizer turned down the last one.
                if let declined = request.declinedFee, request.status == .pending {
                    Section {
                        Label(L.t("لم يوافق المنظّم على السعر السابق: \(Fmt.price(declined))",
                                  "The organizer did not accept the last price: \(Fmt.price(declined))"),
                              systemImage: "arrow.uturn.backward.circle.fill")
                            .foregroundStyle(Theme.goldText)
                    }
                }
                if request.status == .priced || (request.status == .approved && request.fee > 0) {
                    Section {
                        LabeledContent(L.t("سعر النشر", "Listing price"), value: Fmt.money(request.fee))
                        if request.status == .priced {
                            Text(L.t("أُرسل السعر إلى المنظّم، ويُنشر للزوار بعد أن يدفع.", "The price was sent to the organizer. It goes live after they pay."))
                                .font(.app(13)).foregroundStyle(Theme.muted)
                        }
                    }
                }
                // Sprint 4 (F8): the admin sees every photo, cover first, before deciding.
                // Final polish: photos saved inside the request (Base64) show the same way.
                let photos = !request.photoURLs.isEmpty ? request.photoURLs
                    : !request.photosData.isEmpty ? request.dataPhotoURLs
                    : [request.logoURL].compactMap { $0 }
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
                                Text(L.t("أكّد صاحب الطلب أن المعلومات صحيحة", "The owner confirmed the information is true"))
                                Text(L.line(Fmt.fullDay(confirmedAt), Fmt.time(confirmedAt))).font(.app(12))
                            }
                        } icon: {
                            Image(systemName: "checkmark.shield.fill")
                        }
                        .foregroundStyle(Theme.successText)
                    } else {
                        Label(L.t("لا يوجد تأكيد لسياسة الإعلان الصادق في هذا الطلب", "No honest listing confirmation on this request"),
                              systemImage: "exclamationmark.shield")
                            .foregroundStyle(Theme.goldText)
                    }
                }
                Section(L.t("البيانات", "Details")) {
                    LabeledContent(L.t("الجهة", "Organizer"), value: request.ownerName)
                    // Sprint 4: shown on the listing page once approved.
                    if !request.instagram.isEmpty { LabeledContent(L.t("إنستغرام", "Instagram"), value: L.code("@" + request.instagram)) }
                    // Sprint 4: the type the listing goes under inside its section once approved.
                    LabeledContent(L.t("يظهر في قسم", "Shows in"), value: request.listedUnder)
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
                        LabeledContent(L.t("المدة", "Duration"), value: L.t(L.arabicCount(request.adDays, one: "يوم واحد", two: "يومان", few: "أيام", many: "يوماً", hundreds: "يوم"), L.plural(request.adDays, "day", "days")))
                        LabeledContent(L.t("التكلفة", "Cost"), value: Fmt.price(request.adCost))
                    } else {
                        LabeledContent(request.kind == .gathering ? L.t("رسوم الحافلة", "Bus fee") : L.t("السعر", "Price"),
                                       value: Fmt.price(request.price))
                    }
                    if request.kind.offersParking {
                        LabeledContent(L.t("موقف خاص", "Private parking"),
                                       value: request.parkingPrice > 0 ? Fmt.price(request.parkingPrice) : L.t("لا يوجد", "None"))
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
                        // Sprint 4: accepting asks for the price first (0 = free and live at once).
                        Button { showApprove = true } label: {
                            if working { ProgressView().tint(.white) } else { Label(L.t("قبول وتحديد السعر", "Accept & set price"), systemImage: "checkmark") }
                        }
                        .buttonStyle(PrimaryButtonStyle(color: Theme.success))
                        .disabled(working)
                    }
                    .padding()
                    .background(.bar)
                }
            }
            .sheet(isPresented: $showApprove) {
                ApproveSheet(request: request) { fee in
                    working = true
                    Task {
                        let done = await viewModel.approve(request, fee: fee, catalog: catalog)
                        working = false
                        if done { dismiss() }
                    }
                }
                .presentationDetents([.medium, .large])
                .appLayoutDirection()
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

// MARK: - Accept and set the price (Sprint 4)

/// The admin writes the price the organizer pays to publish the listing.
/// 0 means free: it goes live at once. Above 0 the organizer accepts and pays, or says it does not suit them.
struct ApproveSheet: View {
    let request: ListingRequest
    var onApprove: (Double) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    private var fee: Double? {
        let value = Fmt.number(from: text.trimmingCharacters(in: .whitespaces))
        guard let value, value >= 0, value <= 10_000 else { return nil }
        return value
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(L.line(request.title, request.ownerName)).font(.app(14, .semibold))
                    if request.kind == .ad {
                        LabeledContent(L.t("تقدير التطبيق لتكلفة الإعلان", "App estimate for the ad"), value: Fmt.price(request.adCost))
                    }
                    if let declined = request.declinedFee {
                        LabeledContent(L.t("السعر الذي لم يوافق عليه", "Price they turned down"), value: Fmt.price(declined))
                            .foregroundStyle(Theme.goldText)
                    }
                }
                Section {
                    TextField(L.t("سعر النشر على المنظم (د.ب)", "Listing price for the organizer (BD)"), text: $text)
                        .keyboardType(.decimalPad)
                } header: {
                    Text(L.t("سعر النشر", "Listing price"))
                } footer: {
                    Text(L.t("اكتب 0 إذا كان مجانياً، وسيُنشر للزوار مباشرةً. وإلا فسيصل السعر إلى المنظّم ليوافق ويدفع، أو يُبلغ بأنه لا يناسبه.",
                             "Enter 0 for free and it goes live at once. Otherwise the organizer gets the price and can pay or say it does not suit them."))
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("قبول الطلب", "Accept request"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(fee == 0 ? L.t("انشر مجاناً", "Publish free") : L.t("أرسل السعر", "Send price")) {
                        guard let fee else { return }
                        dismiss()
                        onApprove(fee)
                    }
                    .disabled(fee == nil)
                }
            }
            .onAppear {
                if text.isEmpty, request.kind == .ad, request.adCost > 0 { text = String(format: "%.3f", request.adCost) }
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
                Section(L.t("سبب الرفض (يُرسل إلى المحل)", "Reason (sent to the shop)")) {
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
                Section(L.t("اكتب له ما يجب تعديله", "Tell them what to fix")) {
                    TextField(L.t("مثال: أضف صوراً واضحة للمحل", "e.g. add clear photos of the shop"), text: $note, axis: .vertical)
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
