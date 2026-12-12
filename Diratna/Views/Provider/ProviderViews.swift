// Diratna – F9 · Shop listings and their status

import SwiftUI
import PhotosUI

// MARK: - Submit a listing request (F9)

/// Shops and organizers send a request. It appears in the app only after an admin approves it.
/// Pass `editing` to fix and resend a rejected request.
struct SubmitRequestView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var form: RequestFormViewModel
    @State private var viewModel = RequestsViewModel()
    @State private var photo: PhotosPickerItem?
    @State private var sending = false
    @State private var sent = false

    /// Starts empty, or with a rejected request to fix.
    init(type: UserType, editing: ListingRequest? = nil) {
        _form = State(initialValue: RequestFormViewModel(type: type, editing: editing))
    }

    var body: some View {
        Form {
            if let reason = form.editing?.reason {
                Section(L.t("سبب الرفض", "Rejection reason")) { Text(reason).foregroundStyle(Theme.dangerText) }
            } else {
                Text(L.t("عبّي البيانات وفريق ديرتنا يراجعها. إذا انقبلت تطلع في التطبيق، وإذا انرفضت نرسل لك السبب.",
                         "Fill in the details and the Diratna team will review them. If rejected, we'll tell you why."))
                    .font(.app(13)).foregroundStyle(Theme.muted)
            }
            Section(L.t("نوع الطلب", "Request type")) {
                Picker(L.t("النوع", "Type"), selection: $form.kind) {
                    ForEach(form.kinds) { Label($0.title, systemImage: $0.icon).tag($0) }
                }
            }
            detailsSection
            datesSection
            if form.kind == .gathering { meetupSection }
            if form.kind == .ad { adSection }
            photoSection
            submitSection
        }
        .font(.app(15))
        .navigationTitle(form.editing == nil ? L.t("أضف محلك أو فعاليتك", "Add your listing") : L.t("عدّل الطلب", "Fix your request"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: photo) { _, newItem in
            Task { form.photoData = await Self.loadJPEG(newItem) }
        }
        .alert(L.t("انرسل طلبك للمراجعة", "Request sent for review"), isPresented: $sent) {
            Button(L.t("تمام", "OK")) { dismiss() }
        } message: {
            Text(L.t("تقدر تتابع حالته من \"طلباتي\"", "You can follow it in \"My requests\""))
        }
    }

    private var detailsSection: some View {
        Section(L.t("البيانات", "Details")) {
            TextField(L.t("اسم المحل / الجهة", "Shop / organizer name"), text: $form.businessName)
            TextField(form.kind == .ad ? L.t("عنوان الإعلان", "Ad title") : L.t("الاسم اللي يطلع في التطبيق", "Name shown in the app"), text: $form.title)
            Picker(L.t("المنطقة", "Area"), selection: $form.area) {
                ForEach(Area.all) { Text($0.title).tag($0.id) }
            }
            TextField(L.t("العنوان بالتفصيل", "Full address"), text: $form.place)
            if form.kind != .ad {
                TextField(L.t("السعر بالدينار (فاضي = مجاني)", "Price in BD (empty = free)"), text: $form.price).keyboardType(.decimalPad)
            }
            TextField(L.t("الوصف", "Description"), text: $form.about, axis: .vertical).lineLimit(3...6)
            TextField(L.t("رقم التواصل", "Contact number"), text: $form.contact).keyboardType(.phonePad)
        }
    }

    private var datesSection: some View {
        Section {
            DatePicker(form.kind == .shop ? L.t("تاريخ الافتتاح", "Opening date") : L.t("أول يوم", "First day"),
                       selection: $form.start, displayedComponents: .date)
            if form.needsEndDate {
                DatePicker(L.t("آخر يوم", "Last day"), selection: $form.end, displayedComponents: .date)
            }
            TextField(L.t("الوقت، مثال: 4:00 م – 10:00 م", "Time, e.g. 4:00 PM – 10:00 PM"), text: $form.hours)
            if form.needsCapacity {
                Stepper(L.t("المقاعد: \(form.capacity)", "Seats: \(form.capacity)"), value: $form.capacity, in: 1...500)
            }
        } header: {
            Text(L.t("التاريخ والوقت", "Date and time"))
        } footer: {
            if form.kind == .gathering {
                Text(L.t("التجمع يتكرر كل أسبوع في نفس اليوم.", "The meetup repeats every week on the same day."))
            }
        }
    }

    private var meetupSection: some View {
        Section(L.t("التجمع", "Meetup")) {
            Picker(L.t("الفئة", "Group"), selection: $form.group) {
                ForEach(MeetupGroup.allCases) { Text($0.title).tag($0) }
            }
            TextField(L.t("نقطة التجمع والباص", "Meeting point and bus"), text: $form.meetPoint)
        }
    }

    private var adSection: some View {
        Section {
            Picker(L.t("مكان الإعلان", "Placement"), selection: $form.placement) {
                ForEach(AdPlacement.allCases) { placement in
                    Text(L.line(placement.title, Fmt.price(placement.pricePerDay) + L.t("/يوم", "/day"))).tag(placement)
                }
            }
            Stepper(L.t("المدة: \(form.adDays) أيام", "Duration: \(L.plural(form.adDays, "day", "days"))"), value: $form.adDays, in: 1...30)
            LabeledContent(L.t("التكلفة", "Cost"), value: Fmt.price(form.adCost)).fontWeight(.semibold)
        } header: {
            Text(L.t("الإعلان", "Advertising"))
        } footer: {
            Text(L.t("نسخة تجريبية: ما ينسحب أي مبلغ.", "Demo version: no money is taken."))
        }
    }

    private var photoSection: some View {
        let hasPhoto = form.photoData != nil
        return Section {
            PhotosPicker(selection: $photo, matching: .images) {
                Label(!hasPhoto ? L.t("أضف الشعار أو صورة", "Add a logo or photo") : L.t("تمت إضافة الصورة", "Photo added"),
                      systemImage: !hasPhoto ? "photo.badge.plus" : "checkmark.circle.fill")
            }
            .disabled(!CloudinaryService.isConfigured)
        } header: {
            Text(L.t("الصور", "Photos"))
        } footer: {
            if !CloudinaryService.isConfigured {
                Text(L.t("رفع الصور مو متوفر للحين", "Photo upload isn't available yet"))
            }
        }
    }

    private var submitSection: some View {
        Section {
            Button {
                Task { await send() }
            } label: {
                if sending { ProgressView() } else { Text(L.t("أرسل الطلب للمراجعة", "Submit for review")).frame(maxWidth: .infinity) }
            }
            .disabled(form.problem != nil || sending)
        } footer: {
            if let error = viewModel.errorMessage {
                Text(error).foregroundStyle(Theme.dangerText)
            } else if let problem = form.problem {
                Text(problem)
            }
        }
    }

    /// Sends the form and shows the success message.
    private func send() async {
        guard let user = session.user else { return }
        sending = true
        sent = await viewModel.submit(form.makeRequest(ownerId: user.id), imageData: form.photoData)
        sending = false
    }

    /// Loads the chosen photo and makes it smaller, so the upload is quick.
    private static func loadJPEG(_ item: PhotosPickerItem?) async -> Data? {
        guard let data = try? await item?.loadTransferable(type: Data.self), let image = UIImage(data: data) else { return nil }
        let scale = min(1, 1200 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        return await image.byPreparingThumbnail(ofSize: size)?.jpegData(compressionQuality: 0.8)
    }
}

// MARK: - My requests (shop side)

/// The shop's own requests with their status. Rejected ones can be fixed and sent again.
struct MyRequestsView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var viewModel = RequestsViewModel()

    var body: some View {
        List(viewModel.requests) { request in
            Section {
                RequestRow(request: request)
                if request.status == .rejected, let type = session.user?.type, type.requestKinds.contains(request.kind) {
                    NavigationLink(L.t("عدّل وأرسل مرة ثانية", "Fix and resubmit")) { SubmitRequestView(type: type, editing: request) }
                        .font(.app(14, .semibold))
                }
            }
        }
        .overlay {
            if let error = viewModel.errorMessage {
                EmptyStateView(icon: "wifi.exclamationmark", title: L.t("ما قدرنا نحمّل الطلبات", "Couldn't load requests"), message: error)
            } else if viewModel.requests.isEmpty && !viewModel.isLoading {
                EmptyStateView(icon: "doc.text", title: L.t("ما أرسلت طلبات للحين", "No requests yet"), illustration: "illustration_pottery")
            }
        }
        .navigationTitle(L.t("طلباتي", "My requests"))
        .onAppear { Task { await reload() } } // also runs when coming back from the form
        .refreshable { await reload() }
    }

    /// Loads this user's requests.
    private func reload() async {
        guard let uid = session.user?.id else { return }
        await viewModel.load(ownerId: uid)
    }
}

/// Shared row for shop and admin lists.
struct RequestRow: View {
    let request: ListingRequest

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(request.kind.title, systemImage: request.kind.icon)
                    .font(.app(11, .semibold)).foregroundStyle(Theme.tealText)
                Spacer()
                StatusPill(status: request.status)
            }
            Text(request.title).font(.app(15, .semibold))
            Text(L.line(request.ownerName, Area.title(for: request.area), Fmt.relative(request.createdAt)))
                .font(.app(12)).foregroundStyle(Theme.muted)
            if request.kind == .ad {
                Text(L.line(AdPlacement(rawValue: request.adPlacement ?? "")?.title ?? "",
                            L.t("\(request.adDays) أيام", L.plural(request.adDays, "day", "days")),
                            Fmt.price(request.adCost)))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
            if request.status == .rejected, let reason = request.reason {
                Label(L.t("سبب الرفض: \(reason)", "Reason: \(reason)"), systemImage: "exclamationmark.bubble")
                    .font(.app(12))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Theme.dangerText)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Small coloured label with the request status.
struct StatusPill: View {
    let status: ListingRequest.Status
    private var color: Color {
        switch status {
        case .pending: Theme.goldText
        case .approved: Theme.successText
        case .rejected: Theme.dangerText
        }
    }
    var body: some View {
        Text(status.title)
            .font(.app(11, .bold))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(color.opacity(0.14), in: Capsule())
            .foregroundStyle(color)
    }
}
