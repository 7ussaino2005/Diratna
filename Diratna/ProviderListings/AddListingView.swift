// Diratna – F9 · Add a listing

import SwiftUI

/// A provider or host fills in this form. An admin approves it before it appears in the app.
struct AddListingView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var vm = AddListingViewModel()
    @State private var sent = false

    private var kinds: [ListingRequest.Kind] { AddListingViewModel.kinds(for: session.user?.role ?? "user") }

    var body: some View {
        Form {
            Section(L.t("النوع", "Type")) {
                Picker(L.t("النوع", "Type"), selection: $vm.kind) {
                    ForEach(kinds) { Label($0.title, systemImage: $0.icon).tag($0) }
                }
            }
            Section(L.t("البيانات", "Details")) {
                TextField(L.t("اسم المحل أو المنظم", "Shop or organizer name"), text: $vm.ownerName)
                TextField(L.t("العنوان", "Title"), text: $vm.title)
                Picker(L.t("المنطقة", "Area"), selection: $vm.area) {
                    ForEach(Area.all) { Text($0.title).tag($0.id) }
                }
                TextField(L.t("المكان", "Place"), text: $vm.place)
                TextField(L.t("السعر بالدينار (فاضي = مجاني)", "Price in BD (empty = free)"), text: $vm.price)
                    .keyboardType(.decimalPad)
                TextField(L.t("الوصف", "Description"), text: $vm.about, axis: .vertical).lineLimit(3...6)
                TextField(L.t("رقم التواصل", "Contact number"), text: $vm.contact).keyboardType(.phonePad)
            }
            Section(L.t("التاريخ والوقت", "Date and time")) {
                DatePicker(L.t("أول يوم", "First day"), selection: $vm.start, displayedComponents: .date)
                if vm.needsEndDate {
                    DatePicker(L.t("آخر يوم", "Last day"), selection: $vm.end, displayedComponents: .date)
                }
                TextField(L.t("الوقت، مثال: 4:00 م – 10:00 م", "Time, e.g. 4:00 PM – 10:00 PM"), text: $vm.hours)
                if vm.needsSeats {
                    Stepper(L.t("المقاعد: \(vm.seats)", "Seats: \(vm.seats)"), value: $vm.seats, in: 1...500)
                }
            }
            Section {
                Button(L.t("أرسل للمراجعة", "Submit for review")) {
                    Task {
                        guard let uid = session.user?.id else { return }
                        sent = await vm.send(ownerId: uid)
                    }
                }
                .disabled(vm.problem != nil || vm.isSending)
            } footer: {
                if let message = vm.errorMessage ?? vm.problem { Text(message) }
            }
        }
        .navigationTitle(L.t("أضف إعلانك", "Add a Listing"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if !kinds.contains(vm.kind), let first = kinds.first { vm.kind = first } }
        .alert(L.t("انرسل طلبك", "Request sent"), isPresented: $sent) {
            Button(L.t("تمام", "OK")) { dismiss() }
        } message: {
            Text(L.t("تابع حالته في طلباتي", "Follow it in My Requests"))
        }
    }
}
