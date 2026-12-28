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
    @State private var picked: [PhotosPickerItem] = []
    @State private var loadingPhotos = false
    /// Picked photos that could not be opened, said under the photo grid.
    @State private var photoProblem: String?
    @State private var sending = false
    @State private var sent = false

    /// Starts empty, or with a rejected request to fix.
    init(type: UserType, editing: ListingRequest? = nil) {
        _form = State(initialValue: RequestFormViewModel(type: type, editing: editing))
    }

    var body: some View {
        Form {
            if session.user?.canAct == false { // F10: say it before the form is filled in
                RestrictedNotice(text: restrictedText)
            }
            if let reason = form.editing?.reason {
                Section(L.t("سبب الرفض", "Rejection reason")) { Text(reason).foregroundStyle(Theme.dangerText) }
            } else {
                Text(L.t("عبّي البيانات وفريق ديرتنا يراجعها. إذا انقبلت تطلع في التطبيق، وإذا انرفضت نرسل لك السبب.",
                         "Fill in the details and the Diratna team will review them. If rejected, we'll tell you why."))
                    .font(.app(13)).foregroundStyle(Theme.muted)
            }
            Group {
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
                policySection
            }
            .disabled(sending) // what is sent is what was checked: nothing changes while it uploads
            submitSection
        }
        .font(.app(15))
        .navigationTitle(form.editing == nil ? L.t("أضف محلك أو فعاليتك", "Add your listing") : L.t("عدّل الطلب", "Fix your request"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            Task { await addPhotos(items) }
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

    /// Sprint 4 (F8): up to five photos in a grid. The first one is the cover; tap another to make it the cover.
    private var photoSection: some View {
        Section {
            ListingPhotoGrid(photos: form.photos,
                             canAdd: form.canAddPhotos && CloudinaryService.isConfigured,
                             remaining: RequestFormViewModel.maxPhotos - form.photos.count,
                             isLoading: loadingPhotos,
                             picked: $picked,
                             onCover: { form.makeCover($0) },
                             onRemove: { form.remove($0) })
                .padding(.vertical, 4)
        } header: {
            Text(L.t("الصور (\(form.photos.count) من \(RequestFormViewModel.maxPhotos))", "Photos (\(form.photos.count) of \(RequestFormViewModel.maxPhotos))"))
        } footer: {
            if let photoProblem {
                Text(photoProblem).foregroundStyle(Theme.dangerText)
            } else if form.photos.isEmpty && !CloudinaryService.isConfigured {
                // The team adds the Cloudinary cloud name and preset in CloudinaryService.swift.
                Text(L.t("رفع الصور بيتوفر قريب. تقدر ترسل طلبك بدون صور.", "Photo upload is coming soon. You can send your request without photos."))
            } else {
                Text(L.t("أول صورة هي الغلاف اللي يطلع في التطبيق. اضغط على صورة ثانية عشان تصير الغلاف.",
                         "The first photo is the cover shown in the app. Tap another photo to make it the cover."))
            }
        }
    }

    /// Sprint 4 (F8): the honest listing policy, and the checkbox that unlocks the submit button.
    private var policySection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Label(L.t("سياسة الإعلان الصادق", "Honest listing policy"), systemImage: "checkmark.shield")
                    .font(.app(15, .bold)).foregroundStyle(Theme.tealText)
                Text(L.t("اكتب معلومات صحيحة عن نشاطك: الاسم والمكان والتواريخ والسعر والصور لازم تكون حقيقية وحديثة. فريق ديرتنا يراجع كل طلب، والمعلومات المضللة تنرفض ويمكن يوقف الحساب.",
                         "Give true information about your listing: the name, place, dates, price and photos must be real and current. The Diratna team reviews every request; misleading listings are rejected and the account can be suspended."))
                    .font(.app(13)).foregroundStyle(Theme.ink.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.vertical, 4)
            Button {
                form.confirmedHonest.toggle()
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: form.confirmedHonest ? "checkmark.square.fill" : "square")
                        .font(.system(size: 24))
                        .foregroundStyle(form.confirmedHonest ? Theme.teal : Theme.muted)
                    Text(L.t("أؤكد إن كل المعلومات والصور صحيحة وأتحمل مسؤوليتها",
                             "I confirm that all the information and photos are true and I am responsible for them"))
                        .font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isToggle)
            .accessibilityValue(form.confirmedHonest ? L.t("مؤكد", "Checked") : L.t("غير مؤكد", "Not checked"))
            TermsNote(L.t("إرسال الطلب يخضع لشروط الإعلانات.", "Requests follow the listing terms."), topic: .listings)
        } header: {
            Text(L.t("التعهد", "Confirmation"))
        }
    }

    /// Shown at the top and next to the button when the account is restricted (F10).
    private var restrictedText: String {
        L.t("حسابك مقيّد، فإرسال الطلبات موقوف", "Your account is restricted, so you can't send listings")
    }

    private var submitSection: some View {
        Section {
            Button {
                Task { await send() }
            } label: {
                if sending { ProgressView() } else { Text(L.t("أرسل الطلب للمراجعة", "Submit for review")).frame(maxWidth: .infinity) }
            }
            // Off while picked photos are still being prepared, so the request is never sent without them.
            .disabled(form.problem != nil || sending || loadingPhotos || session.user?.canAct == false)
        } footer: {
            if session.user?.canAct == false { // F10
                RestrictedNotice(text: restrictedText)
            } else if let error = viewModel.errorMessage {
                Text(error).foregroundStyle(Theme.dangerText)
            } else if let problem = form.problem {
                Text(problem)
            }
        }
    }

    /// Uploads the new photos, sends the form and shows the success message.
    private func send() async {
        // The same conditions that switch the button off.
        guard let user = session.user, user.canAct, !sending, !loadingPhotos, form.problem == nil else { return }
        sending = true
        defer { sending = false }
        do {
            try await form.uploadPhotos() // new photos go to Cloudinary first, cover first
        } catch {
            viewModel.errorMessage = error.localizedDescription
            return
        }
        sent = await viewModel.submit(form.makeRequest(ownerId: user.id))
    }

    /// Shrinks the picked photos and adds them to the form, then clears the picker.
    /// A photo that cannot be opened is left out, and the grid's footer says how many.
    private func addPhotos(_ items: [PhotosPickerItem]) async {
        loadingPhotos = true
        photoProblem = nil
        var list: [Data] = []
        for item in items {
            if let data = await PhotoLoader.jpeg(item) { list.append(data) }
        }
        form.add(photoData: list)
        let failed = items.count - list.count
        if failed > 0 {
            photoProblem = items.count == 1
                ? L.t("ما قدرنا نفتح هالصورة. جرّب صورة ثانية.", "This photo couldn't be opened. Try another one.")
                : L.t("ما قدرنا نفتح \(failed) من \(items.count) صور. جرّب صور ثانية.",
                      "\(failed) of \(items.count) photos couldn't be opened. Try other photos.")
        }
        picked = []
        loadingPhotos = false
    }
}

/// The listing photos as a grid: the cover first with a label, a remove button on each,
/// and an "add" tile that opens the Photos picker while there is room (F8).
private struct ListingPhotoGrid: View {
    let photos: [RequestFormViewModel.ListingPhoto]
    let canAdd: Bool
    let remaining: Int
    /// True while picked photos are being made smaller, before they appear in the grid.
    let isLoading: Bool
    @Binding var picked: [PhotosPickerItem]
    var onCover: (RequestFormViewModel.ListingPhoto) -> Void
    var onRemove: (RequestFormViewModel.ListingPhoto) -> Void

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                tile(photo, isCover: index == 0)
            }
            if isLoading {
                square(fill: Theme.bg, stroke: Theme.line).overlay { ProgressView() }
                    .accessibilityLabel(L.t("نجهّز الصور", "Preparing photos"))
            } else if canAdd {
                PhotosPicker(selection: $picked, maxSelectionCount: max(1, remaining), matching: .images) {
                    addTile(enabled: true)
                }
                .buttonStyle(.plain)
            } else if photos.isEmpty {
                // Upload is off (no Cloudinary keys yet): show the empty slot so the design is still clear.
                addTile(enabled: false).accessibilityHidden(true)
            }
        }
    }

    /// A dashed square that fills its grid column (a shape with a 1:1 ratio takes the column's width).
    private func square(fill: Color, stroke: Color) -> some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(fill)
            .aspectRatio(1, contentMode: .fit)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(stroke, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
    }

    /// The square that adds photos.
    private func addTile(enabled: Bool) -> some View {
        square(fill: enabled ? Theme.tealLight : Theme.bg, stroke: enabled ? Theme.teal.opacity(0.5) : Theme.line)
            .overlay {
                VStack(spacing: 6) {
                    Image(systemName: "photo.badge.plus").font(.system(size: 26))
                    Text(photos.isEmpty ? L.t("أضف صور", "Add photos") : L.t("أضف", "Add"))
                        .font(.app(12, .semibold)).minimumScaleFactor(0.8).lineLimit(1)
                }
                .foregroundStyle(enabled ? Theme.tealText : Theme.muted)
                .padding(6)
            }
    }

    /// One photo. Tapping a non-cover photo makes it the cover; the corner button removes it.
    private func tile(_ photo: RequestFormViewModel.ListingPhoto, isCover: Bool) -> some View {
        Button { if !isCover { onCover(photo) } } label: {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if let url = photo.url {
                        RemotePhoto(urlString: url)
                    } else if let data = photo.data {
                        PickedPhoto(data: data)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .contentShape(RoundedRectangle(cornerRadius: 14))   // a tap counts for this tile only, never its neighbour
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(isCover ? Theme.gold : Theme.line, lineWidth: isCover ? 2.5 : 1))
                .overlay(alignment: .bottomLeading) {
                    if isCover { CategoryTag(text: L.t("الغلاف", "Cover"), color: Theme.tealDark).padding(6) }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isCover ? L.t("صورة الغلاف", "Cover photo") : L.t("صورة", "Photo"))
        .accessibilityHint(isCover ? "" : L.t("اضغط عشان تصير الغلاف", "Makes this photo the cover"))
        .overlay(alignment: .topTrailing) {
            // A separate button, so VoiceOver reaches it. The 44-point frame keeps it easy to tap.
            Button { onRemove(photo) } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 22))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.6))
                    .padding(4)
                    .frame(width: 44, height: 44, alignment: .topTrailing)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L.t("احذف الصورة", "Remove photo"))
        }
    }
}

/// A photo that was just picked. Its JPEG is decoded once, when the tile appears,
/// and not again every time the form redraws (for example on each typed letter).
private struct PickedPhoto: View {
    let data: Data
    @State private var image: UIImage?

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Rectangle().fill(Theme.line)
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .accessibilityHidden(true)
            .task { image = await PhotoLoader.thumbnail(data) }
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
            if !request.photoURLs.isEmpty {
                HStack(spacing: 6) {
                    // The position is the id, so the same address twice cannot clash.
                    ForEach(Array(request.photoURLs.prefix(5).enumerated()), id: \.offset) { _, url in
                        RemotePhoto(urlString: url)
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .accessibilityLabel(L.t("\(request.photoURLs.count) صور", L.plural(request.photoURLs.count, "photo", "photos")))
            }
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
