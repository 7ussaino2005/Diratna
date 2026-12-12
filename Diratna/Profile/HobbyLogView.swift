// Diratna – F6 · Hobby log

import SwiftUI

/// What the user has done: past bookings plus entries they add themselves.
struct HobbyLogView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var viewModel = HobbyLogViewModel()
    @State private var showAdd = false

    var body: some View {
        List {
            if let error = viewModel.errorMessage {
                Text(error).foregroundStyle(Theme.dangerText)
            }
            Section(L.t("هواياتي", "My hobbies")) {
                if viewModel.entries.isEmpty && !viewModel.isLoading {
                    Text(L.t("سجّل أول هواية أو تجربة سويتها", "Add the first hobby or experience you did"))
                        .foregroundStyle(Theme.muted)
                }
                ForEach(viewModel.entries) { entry in
                    logRow(icon: entry.category.icon, title: entry.title, date: entry.date, note: entry.note)
                        .swipeActions {
                            Button(L.t("حذف", "Delete"), role: .destructive) {
                                Task { await viewModel.delete(entry, uid: session.user?.id) }
                            }
                        }
                }
            }
            if !session.completedBookings.isEmpty {
                Section(L.t("من حجوزاتك", "From your bookings")) {
                    ForEach(session.completedBookings) { booking in
                        logRow(icon: "checkmark.seal", title: booking.itemTitle, date: booking.date, note: "")
                    }
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("سجل الهوايات", "Hobby log"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(L.t("إضافة", "Add"), systemImage: "plus") { showAdd = true }
            }
        }
        .sheet(isPresented: $showAdd) { AddHobbySheet(viewModel: viewModel) }
        .task { await viewModel.load(uid: session.user?.id) }
    }

    /// One line in the hobby log.
    private func logRow(icon: String, title: String, date: Date, note: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(15, .semibold))
                Text(Fmt.fullDay(date)).font(.app(12)).foregroundStyle(Theme.muted)
                if !note.isEmpty { Text(note).font(.app(13)) }
            }
        } icon: {
            Image(systemName: icon).foregroundStyle(Theme.tealText)
        }
    }
}

/// Form for one hobby log entry.
struct AddHobbySheet: View {
    let viewModel: HobbyLogViewModel
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var category: ItemCategory = .activities
    @State private var date = Date()
    @State private var note = ""
    @State private var saving = false

    var body: some View {
        NavigationStack {
            Form {
                TextField(L.t("شنو سويت؟", "What did you do?"), text: $title)
                Picker(L.t("القسم", "Category"), selection: $category) {
                    ForEach(ItemCategory.allCases) { Text($0.title).tag($0) }
                }
                DatePicker(L.t("التاريخ", "Date"), selection: $date, in: ...Date(), displayedComponents: .date)
                TextField(L.t("ملاحظات", "Notes"), text: $note, axis: .vertical).lineLimit(3...6)
                if let error = viewModel.errorMessage { Text(error).foregroundStyle(Theme.dangerText) }
            }
            .font(.app(15))
            .navigationTitle(L.t("أضف للسجل", "Add to log"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("حفظ", "Save")) {
                        Task {
                            saving = true
                            let done = await viewModel.add(title: title, category: category, date: date, note: note, uid: session.user?.id)
                            saving = false
                            if done { dismiss() }
                        }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || saving)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color(uiColor: .systemGroupedBackground))
    }
}
