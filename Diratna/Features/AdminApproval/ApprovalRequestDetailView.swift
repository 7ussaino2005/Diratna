import SwiftUI

// FEATURE 10 – Admin approval

struct ApprovalRequestDetailView: View {
    let viewModel: AdminApprovalViewModel
    let requestID: String

    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var showReject = false
    @State private var working = false

    private var request: ApprovalRequest? { viewModel.requests.first { $0.id == requestID } }

    var body: some View {
        if let request {
            List {
                Section {
                    HStack {
                        Label(request.kind.title, systemImage: request.kind.icon).foregroundStyle(Theme.teal)
                        Spacer()
                        ApprovalStatusPill(status: request.status)
                    }
                    Text(request.title).font(.app(20, .bold))
                    if let logo = request.logoURL, let url = URL(string: logo) {
                        AsyncImage(url: url) { image in image.resizable().scaledToFit() } placeholder: { ProgressView() }
                            .frame(maxHeight: 160)
                    }
                }
                Section(L.t("البيانات", "Details")) {
                    LabeledContent(L.t("الجهة", "Organizer"), value: request.ownerName)
                    LabeledContent(L.t("المنطقة", "Area"), value: request.area)
                    LabeledContent(L.t("العنوان", "Address"), value: request.place)
                    LabeledContent(L.t("التاريخ", "Dates"), value: request.dates)
                    if request.kind == .ad {
                        LabeledContent(L.t("مكان الإعلان", "Placement"), value: request.adPlacement ?? "")
                        LabeledContent(L.t("المدة", "Duration"), value: L.t("\(request.adDays) أيام", "\(request.adDays) days"))
                        LabeledContent(L.t("التكلفة", "Cost"), value: Fmt.price(request.adCost))
                    } else {
                        LabeledContent(L.t("السعر", "Price"), value: Fmt.price(request.price))
                    }
                    LabeledContent(L.t("التواصل", "Contact"), value: request.contact)
                }
                Section(L.t("الوصف", "Description")) { Text(request.about) }
                if request.status == .rejected, let reason = request.reason {
                    Section(L.t("سبب الرفض", "Rejection reason")) { Text(reason).foregroundStyle(Theme.danger) }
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
                                await viewModel.approve(request, catalog: catalog)
                                working = false
                                dismiss()
                            }
                        } label: {
                            if working { ProgressView().tint(.white) } else { Label(L.t("قبول", "Approve"), systemImage: "checkmark") }
                        }
                        .buttonStyle(PrimaryButtonStyle(color: Theme.success))
                    }
                    .padding()
                    .background(.bar)
                }
            }
            .sheet(isPresented: $showReject) {
                RejectReasonSheet(request: request) { reason in
                    Task {
                        await viewModel.reject(request, reason: reason)
                        dismiss()
                    }
                }
            }
        }
    }
}
