import SwiftUI

// FEATURE 10 – Admin approval

struct RejectReasonSheet: View {
    let request: ApprovalRequest
    var onReject: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selected: Set<String> = []
    @State private var note = ""

    private var reason: String {
        let chips = AdminApprovalViewModel.rejectReasons.filter { selected.contains($0) }.joined(separator: L.t("، ", ", "))
        let text = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return [chips, text].filter { !$0.isEmpty }.joined(separator: ": ")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("\(request.title) · \(request.ownerName)").font(.app(14, .semibold))
                }
                Section(L.t("سبب الرفض (يوصل للمحل)", "Reason (sent to the shop)")) {
                    ForEach(AdminApprovalViewModel.rejectReasons, id: \.self) { r in
                        Button {
                            if selected.contains(r) { selected.remove(r) } else { selected.insert(r) }
                        } label: {
                            HStack {
                                Text(r).foregroundStyle(Theme.ink)
                                Spacer()
                                if selected.contains(r) { Image(systemName: "checkmark").foregroundStyle(Theme.danger) }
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
    }
}
