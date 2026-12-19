import SwiftUI
import PhotosUI

// FEATURE 10 – Admin approval (shop side)

/// Shops and organizers send a request; it appears in the app only after admin approval.
struct ApprovalSubmitView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = AdminApprovalViewModel()

    @State private var kind: ApprovalRequest.Kind = .shop
    @State private var businessName = ""
    @State private var title = ""
    @State private var area = "المنامة"
    @State private var place = ""
    @State private var dates = ""
    @State private var price = ""
    @State private var about = ""
    @State private var contact = ""
    @State private var adPlacement = 0
    @State private var adDays = 7
    @State private var photo: PhotosPickerItem?
    @State private var photoData: Data?
    @State private var sending = false
    @State private var sent = false

    private let areas = ["المنامة", "المحرق", "الرفاع", "مدينة عيسى", "مدينة حمد", "السيف", "البديع", "الصخير", "الزلاق", "أمواج", "سار"]
    private let placements: [(ar: String, en: String, perDay: Double)] = [
        ("بانر الرئيسية", "Home banner", 5), ("مميز في القسم", "Featured in category", 3), ("إشعار لكل المستخدمين", "Push to all users", 15)
    ]

    private var isValid: Bool {
        !businessName.trimmingCharacters(in: .whitespaces).isEmpty &&
        !title.trimmingCharacters(in: .whitespaces).isEmpty &&
        about.count >= 10 && contact.filter(\.isNumber).count >= 8
    }

    var body: some View {
        Form {
            Section {
                Text(L.t("عبّي البيانات وفريق ديرتنا يراجعها. إذا انقبلت تطلع في التطبيق، وإذا انرفضت نرسل لك السبب.",
                         "Fill in the details and the Diratna team will review them. If rejected, we'll tell you why."))
                    .font(.app(13)).foregroundStyle(Theme.muted)
            }
            Section(L.t("نوع الطلب", "Request type")) {
                Picker(L.t("النوع", "Type"), selection: $kind) {
                    ForEach(ApprovalRequest.Kind.allCases) { Label($0.title, systemImage: $0.icon).tag($0) }
                }
            }
            Section(L.t("البيانات", "Details")) {
                TextField(L.t("اسم المحل / الجهة", "Shop / organizer name"), text: $businessName)
                TextField(kind == .ad ? L.t("عنوان الإعلان", "Ad title") : L.t("الاسم اللي يطلع في التطبيق", "Name shown in the app"), text: $title)
                Picker(L.t("المنطقة", "Area"), selection: $area) { ForEach(areas, id: \.self) { Text($0).tag($0) } }
                TextField(L.t("العنوان بالتفصيل", "Full address"), text: $place)
                TextField(kind == .shop ? L.t("تاريخ الافتتاح", "Opening date") : L.t("التاريخ", "Dates"), text: $dates)
                if kind != .ad {
                    TextField(L.t("السعر بالدينار (0 = مجاني)", "Price in BD (0 = free)"), text: $price).keyboardType(.decimalPad)
                }
                TextField(L.t("الوصف", "Description"), text: $about, axis: .vertical).lineLimit(3...6)
                TextField(L.t("رقم التواصل", "Contact number"), text: $contact).keyboardType(.phonePad)
            }
            if kind == .ad {
                Section(L.t("الإعلان", "Advertising")) {
                    Picker(L.t("مكان الإعلان", "Placement"), selection: $adPlacement) {
                        ForEach(placements.indices, id: \.self) { i in
                            Text(L.t("\(placements[i].ar) · \(Int(placements[i].perDay)) د.ب/يوم", "\(placements[i].en) · BD \(Int(placements[i].perDay))/day")).tag(i)
                        }
                    }
                    Stepper(L.t("المدة: \(adDays) أيام", "Duration: \(adDays) days"), value: $adDays, in: 1...30)
                    LabeledContent(L.t("التكلفة", "Cost"), value: Fmt.price(placements[adPlacement].perDay * Double(adDays))).fontWeight(.semibold)
                }
            }
            Section(L.t("الصور", "Photos")) {
                PhotosPicker(selection: $photo, matching: .images) {
                    Label(photoData == nil ? L.t("أضف الشعار أو صورة", "Add a logo or photo") : L.t("تمت إضافة الصورة", "Photo added"),
                          systemImage: photoData == nil ? "photo.badge.plus" : "checkmark.circle.fill")
                }
                if !CloudinaryService.isConfigured {
                    Text(L.t("ملاحظة: الصور تنرفع على Cloudinary بعد ما تحطون الإعدادات في CloudinaryService.swift",
                             "Note: photos upload to Cloudinary once CloudinaryService.swift is configured"))
                        .font(.app(11)).foregroundStyle(Theme.muted)
                }
            }
            Section {
                Button {
                    Task { await send() }
                } label: {
                    if sending { ProgressView() } else { Text(L.t("أرسل الطلب للمراجعة", "Submit for review")).frame(maxWidth: .infinity) }
                }
                .disabled(!isValid || sending)
            } footer: {
                if !isValid {
                    Text(L.t("عبّي الاسم والعنوان والوصف (10 حروف على الأقل) ورقم تواصل صحيح", "Fill in the names, a description (10+ characters) and a valid contact number"))
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("أضف محلك أو فعاليتك", "Add your listing"))
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: photo) { _, newItem in
            Task { photoData = try? await newItem?.loadTransferable(type: Data.self) }
        }
        .alert(L.t("انرسل طلبك للمراجعة", "Request sent for review"), isPresented: $sent) {
            Button(L.t("تمام", "OK")) { dismiss() }
        } message: {
            Text(L.t("تقدر تتابع حالته من \"طلباتي\"", "You can follow it in \"My requests\""))
        }
    }

    private func send() async {
        guard let user = session.user else { return }
        sending = true
        var request = ApprovalRequest(id: UUID().uuidString, ownerId: user.id, ownerName: businessName, kind: kind,
                                     title: title, area: area, place: place.isEmpty ? area : place, dates: dates,
                                     price: Double(price) ?? 0, about: about, contact: contact)
        if kind == .ad {
            request.adPlacement = L.t(placements[adPlacement].ar, placements[adPlacement].en)
            request.adDays = adDays
            request.adCost = placements[adPlacement].perDay * Double(adDays)
        }
        sent = await viewModel.submit(request, imageData: photoData)
        sending = false
    }
}
