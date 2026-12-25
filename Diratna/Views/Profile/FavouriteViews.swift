// Diratna – F7 · "My favourite experience": the card on the profile and the sheets that set it

import SwiftUI

// MARK: - Profile card

/// The activity the user liked most, with their opinion, as a card on the profile.
/// Without a favourite, it invites the user to pick one from their log or bookings.
struct FavouriteExperienceCard: View {
    let viewModel: HobbyLogViewModel
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @State private var picking = false
    @State private var editing: HobbyEntry?

    var body: some View {
        Group {
            if let entry = viewModel.favourite { filled(entry) } else { empty }
        }
        .sheet(isPresented: $picking) { FavouritePickerSheet(viewModel: viewModel) }
        .sheet(item: $editing) { entry in FavouriteNoteSheet(entry: entry, viewModel: viewModel) }
    }

    private func filled(_ entry: HobbyEntry) -> some View {
        let item = entry.itemId.flatMap { catalog.item(id: $0) }
        return VStack(alignment: .leading, spacing: 0) {
            Group {
                if let item {
                    NavigationLink { ItemDetailView(itemID: item.id) } label: { photo(entry, item: item) }
                        .buttonStyle(.plain)
                } else {
                    photo(entry, item: nil)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                if !entry.favouriteNote.isEmpty {
                    Text(verbatim: "“\(entry.favouriteNote)”")   // verbatim: the quote follows the direction of what the user wrote
                        .font(.app(14)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                HStack {
                    Text(Fmt.fullDay(entry.date)).font(.app(12)).foregroundStyle(Theme.muted)
                    Spacer()
                    Menu {
                        Button { editing = entry } label: { Label(L.t("عدّل رأيي", "Edit my opinion"), systemImage: "pencil") }
                        Button { picking = true } label: { Label(L.t("اختر تجربة ثانية", "Choose another"), systemImage: "arrow.2.squarepath") }
                        Button(role: .destructive) {
                            Task { _ = await viewModel.removeFavourite(uid: session.user?.id) }
                        } label: { Label(L.t("شيل من البروفايل", "Remove from profile"), systemImage: "star.slash") }
                    } label: {
                        Label(L.t("تعديل", "Edit"), systemImage: "ellipsis.circle")
                            .font(.app(13, .semibold)).foregroundStyle(Theme.tealText)
                    }
                }
            }
            .padding(14)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
    }

    /// The photo with the label and title over a dark gradient.
    private func photo(_ entry: HobbyEntry, item: Item?) -> some View {
        ZStack(alignment: .bottomLeading) {
            HobbyThumb(item: item, category: entry.category, corner: 0)
                .frame(height: 150)
                .clipped()
            LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 4) {
                Label(L.t("أحلى تجربة", "My favourite experience"), systemImage: "star.fill")
                    .font(.app(11, .bold)).foregroundStyle(Theme.gold)
                Text(item?.title ?? entry.title).font(.app(18, .bold)).foregroundStyle(.white)
            }
            .padding(14)
        }
        .frame(height: 150)
        .contentShape(Rectangle())   // only the visible photo opens the activity, not the space around the card
    }

    private var empty: some View {
        HStack(spacing: 14) {
            Image(systemName: "star.circle").font(.system(size: 30)).foregroundStyle(Theme.gold)
            VStack(alignment: .leading, spacing: 3) {
                Text(L.t("أحلى تجربة", "My favourite experience")).font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                Text(L.t("اختر أحلى نشاط سويته واكتب رأيك، ويطلع هنا", "Pick the best activity you did and write your opinion. It shows here."))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
            Spacer()
            Button(L.t("اختر", "Pick")) { picking = true }
                .font(.app(13, .semibold))
                .buttonStyle(.borderedProminent).tint(Theme.teal)
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.gold.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
    }
}

// MARK: - Pick the favourite

/// Choose the favourite: an entry from the log, or a past booking, which is added to the log first.
struct FavouritePickerSheet: View {
    let viewModel: HobbyLogViewModel
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var chosen: HobbyEntry?
    @State private var working = false

    /// Past bookings not in the log yet (and still in the catalog).
    private var bookingsToAdd: [Booking] {
        session.completedBookings.filter { !viewModel.contains(itemId: $0.itemId) && catalog.item(id: $0.itemId) != nil }
    }

    var body: some View {
        NavigationStack {
            List {
                if viewModel.entries.isEmpty && bookingsToAdd.isEmpty {
                    Text(L.t("احجز أو سجّل نشاط أول، وبعدين اختر أحلى تجربة", "Book or log an activity first, then pick your favourite"))
                        .foregroundStyle(Theme.muted)
                }
                if !viewModel.entries.isEmpty {
                    Section(L.t("من سجلك", "From your log")) {
                        ForEach(viewModel.entries) { entry in
                            Button { chosen = entry } label: {
                                row(item: entry.itemId.flatMap { catalog.item(id: $0) }, category: entry.category,
                                    title: entry.title, date: entry.date, marked: entry.isFavourite)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if !bookingsToAdd.isEmpty {
                    Section(L.t("من حجوزاتك", "From your bookings")) {
                        ForEach(bookingsToAdd) { booking in
                            Button { Task { await addAndChoose(booking) } } label: {
                                row(item: catalog.item(id: booking.itemId), category: .activities,
                                    title: booking.itemTitle, date: booking.date, marked: false)
                            }
                            .buttonStyle(.plain)
                            .disabled(working)
                        }
                    }
                }
                if let error = viewModel.errorMessage { Text(error).foregroundStyle(Theme.dangerText) }
            }
            .font(.app(15))
            .navigationTitle(L.t("اختر أحلى تجربة", "Pick your favourite"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
            }
            .sheet(item: $chosen) { entry in
                FavouriteNoteSheet(entry: entry, viewModel: viewModel) { dismiss() }
            }
        }
        .presentationDetents([.medium, .large])
        .appLayoutDirection()
    }

    private func row(item: Item?, category: ItemCategory, title: String, date: Date, marked: Bool) -> some View {
        HStack(spacing: 12) {
            HobbyThumb(item: item, category: item?.category ?? category, corner: 10).frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(item?.title ?? title).font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                Text(Fmt.fullDay(date)).font(.app(12)).foregroundStyle(Theme.muted)
            }
            Spacer()
            if marked {
                Image(systemName: "star.fill").foregroundStyle(Theme.gold)
                    .accessibilityLabel(L.t("أحلى تجربة حالياً", "Current favourite"))
            }
            Image(systemName: "chevron.forward").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
        }
    }

    /// A booking is a real activity the user did, so it goes into the log first and then becomes the favourite.
    private func addAndChoose(_ booking: Booking) async {
        guard let item = catalog.item(id: booking.itemId) else { return }
        working = true
        if let entry = await viewModel.add(item: item, date: booking.date, note: "", session: session) { chosen = entry }
        working = false
    }
}

// MARK: - Write the opinion

/// Writes the opinion for "My favourite experience" and saves the mark on the entry.
struct FavouriteNoteSheet: View {
    let entry: HobbyEntry
    let viewModel: HobbyLogViewModel
    /// Called after a successful save, so a sheet underneath can close too.
    var onSaved: (() -> Void)? = nil
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var note = ""
    @State private var saving = false

    private var isValid: Bool { !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    /// The activity in the catalogue, so its name follows the app language.
    private var item: Item? { entry.itemId.flatMap { catalog.item(id: $0) } }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        HobbyThumb(item: item, category: entry.category, corner: 12)
                            .frame(width: 64, height: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item?.title ?? entry.title).font(.app(16, .semibold))
                            Text(Fmt.fullDay(entry.date)).font(.app(12)).foregroundStyle(Theme.muted)
                        }
                    }
                }
                Section {
                    TextField(L.t("ليش هذي أحلى تجربة سويتها؟", "Why was this your favourite?"), text: $note, axis: .vertical)
                        .lineLimit(3...8)
                } footer: {
                    if let error = viewModel.errorMessage {
                        Text(error).foregroundStyle(Theme.dangerText)
                    } else {
                        Text(L.t("\(note.unicodeScalars.count)/300 · رأيك يطلع على بروفايلك", "\(note.unicodeScalars.count)/300 · Your opinion is shown on your profile"))
                    }
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("أحلى تجربة", "My favourite experience"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("حفظ", "Save")) {
                        Task {
                            saving = true
                            let done = await viewModel.setFavourite(entry, note: note, uid: session.user?.id)
                            saving = false
                            // Closing the sheet underneath (the picker) closes this one too.
                            if done {
                                if let onSaved { onSaved() } else { dismiss() }
                            }
                        }
                    }
                    .disabled(!isValid || saving)
                }
            }
        }
        .onAppear {
            viewModel.errorMessage = nil
            note = entry.favouriteNote
        }
        .onChange(of: note) { _, text in
            if text.unicodeScalars.count > 300 { note = String(text.unicodeScalars.prefix(300)) }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color(uiColor: .systemGroupedBackground))
        .appLayoutDirection()
    }
}
