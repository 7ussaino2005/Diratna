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
    /// Why the favourite could not be removed, shown on the card.
    @State private var removeProblem: String?

    var body: some View {
        Group {
            if let entry = viewModel.favourite {
                filled(entry)
            } else if viewModel.hasLoaded {
                invitation(L.t("اختر أفضل نشاط قمت به واكتب رأيك، وسيظهر هنا", "Pick the best activity you did and write your opinion. It shows here.")) {
                    Button(L.t("اختر", "Pick")) { picking = true }
                        .font(.app(13, .semibold))
                        .buttonStyle(.borderedProminent).tint(Theme.teal)
                }
            } else if viewModel.loadFailed && !viewModel.isLoading {
                // Not "no favourite yet": the log could not be read, so there is nothing to pick from.
                invitation(L.t("تعذّر تحميل سجل هواياتك", "Your hobby log couldn't be loaded")) {
                    Button(L.t("حاول مرة أخرى", "Try again")) { Task { await viewModel.load(uid: session.user?.id) } }
                        .font(.app(13, .semibold))
                        .buttonStyle(.bordered)
                }
            } else {
                invitation(L.t("جارٍ تحميل سجل هواياتك…", "Loading your hobby log…")) { ProgressView() }
            }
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
                if let removeProblem {
                    Label(removeProblem, systemImage: "exclamationmark.triangle")
                        .font(.app(12)).foregroundStyle(Theme.dangerText)
                }
                HStack {
                    Text(Fmt.fullDay(entry.date)).font(.app(12)).foregroundStyle(Theme.muted)
                    Spacer()
                    Menu {
                        Button { removeProblem = nil; editing = entry } label: { Label(L.t("عدّل رأيي", "Edit my opinion"), systemImage: "pencil") }
                        Button { removeProblem = nil; picking = true } label: { Label(L.t("اختر تجربة أخرى", "Choose another"), systemImage: "arrow.2.squarepath") }
                        Button(role: .destructive) {
                            Task {
                                let removed = await viewModel.removeFavourite(uid: session.user?.id)
                                removeProblem = removed ? nil : viewModel.errorMessage
                            }
                        } label: { Label(L.t("إزالة من الملف الشخصي", "Remove from profile"), systemImage: "star.slash") }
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
                Label(L.t("أفضل تجربة", "My favourite experience"), systemImage: "star.fill")
                    .font(.app(11, .bold)).foregroundStyle(Theme.gold)
                Text(item?.title ?? entry.title).font(.app(18, .bold)).foregroundStyle(.white)
            }
            .padding(14)
        }
        .frame(height: 150)
        .contentShape(Rectangle())   // only the visible photo opens the activity, not the space around the card
    }

    /// The dashed card shown while there is no favourite: one line of text and a control at the end.
    private func invitation(_ text: String, @ViewBuilder control: () -> some View) -> some View {
        HStack(spacing: 14) {
            Image(systemName: "star.circle").font(.system(size: 30)).foregroundStyle(Theme.gold)
            VStack(alignment: .leading, spacing: 3) {
                Text(L.t("أفضل تجربة", "My favourite experience")).font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                Text(text).font(.app(12)).foregroundStyle(Theme.muted)
            }
            Spacer()
            control()
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.gold.opacity(0.6), style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
    }
}

// MARK: - Pick the favourite

/// What the user chose as their favourite.
enum FavouriteChoice: Identifiable {
    /// An activity that is already in the log.
    case entry(HobbyEntry)
    /// A past booking that is not in the log yet, with its activity. It is added to the log when
    /// the opinion is saved, not before.
    case booking(Booking, Item)

    var id: String {
        switch self {
        case .entry(let entry): entry.id
        case .booking(let booking, _): "booking-" + booking.id
        }
    }

    /// The day the activity was done.
    var date: Date {
        switch self {
        case .entry(let entry): entry.date
        case .booking(let booking, _): booking.date
        }
    }
}

/// Choose the favourite: an entry from the log, or a past booking that is not in the log yet.
struct FavouritePickerSheet: View {
    let viewModel: HobbyLogViewModel
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var chosen: FavouriteChoice?

    /// Past bookings not in the log yet, each with its activity (only those still in the catalog).
    private var bookingsToAdd: [(booking: Booking, item: Item)] {
        session.completedBookings.compactMap { booking in
            guard !viewModel.contains(itemId: booking.itemId), let item = catalog.item(id: booking.itemId) else { return nil }
            return (booking, item)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                if viewModel.entries.isEmpty && bookingsToAdd.isEmpty {
                    Text(L.t("احجز أو سجّل نشاطاً أولاً، ثم اختر أفضل تجربة", "Book or log an activity first, then pick your favourite"))
                        .foregroundStyle(Theme.muted)
                }
                if !viewModel.entries.isEmpty {
                    Section(L.t("من سجلك", "From your log")) {
                        ForEach(viewModel.entries) { entry in
                            Button { chosen = .entry(entry) } label: {
                                row(item: entry.itemId.flatMap { catalog.item(id: $0) }, category: entry.category,
                                    title: entry.title, date: entry.date, marked: entry.isFavourite)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                if !bookingsToAdd.isEmpty {
                    Section(L.t("من حجوزاتك", "From your bookings")) {
                        ForEach(bookingsToAdd, id: \.booking.id) { pair in
                            // Nothing is saved here. The booking goes into the log when the opinion is saved.
                            Button { chosen = .booking(pair.booking, pair.item) } label: {
                                row(item: pair.item, category: pair.item.category,
                                    title: pair.booking.itemTitle, date: pair.booking.date, marked: false)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("اختر أفضل تجربة", "Pick your favourite"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
            }
            .sheet(item: $chosen) { choice in
                FavouriteNoteSheet(choice: choice, viewModel: viewModel) { dismiss() }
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
                    .accessibilityLabel(L.t("أفضل تجربة حالياً", "Current favourite"))
            }
            Image(systemName: "chevron.forward").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
        }
    }
}

// MARK: - Write the opinion

/// Writes the opinion for "My favourite experience" and saves the mark on the entry.
/// A past booking is added to the log first, but only when the user saves: opening this sheet
/// and cancelling changes nothing.
struct FavouriteNoteSheet: View {
    let choice: FavouriteChoice
    let viewModel: HobbyLogViewModel
    /// Called after a successful save, so a sheet underneath can close too.
    var onSaved: (() -> Void)? = nil
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var note = ""
    @State private var saving = false
    /// The entry made from the booking. It is kept, so trying again after a failure never adds it twice.
    @State private var added: HobbyEntry?

    /// The longest opinion, in the units of `String.cut`. firestore.rules have the same limit.
    private static let limit = 300

    /// For an activity that is already in the log.
    init(entry: HobbyEntry, viewModel: HobbyLogViewModel, onSaved: (() -> Void)? = nil) {
        self.init(choice: .entry(entry), viewModel: viewModel, onSaved: onSaved)
    }

    init(choice: FavouriteChoice, viewModel: HobbyLogViewModel, onSaved: (() -> Void)? = nil) {
        self.choice = choice
        self.viewModel = viewModel
        self.onSaved = onSaved
    }

    private var isValid: Bool { !note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    /// The activity in the catalogue, so its name follows the app language.
    private var item: Item? {
        switch choice {
        case .entry(let entry): entry.itemId.flatMap { catalog.item(id: $0) }
        case .booking(_, let item): item
        }
    }

    /// The title and category as they were saved, for an activity that left the catalogue.
    private var saved: (title: String, category: ItemCategory) {
        switch choice {
        case .entry(let entry): (entry.title, entry.category)
        case .booking(_, let item): (item.title, item.category)
        }
    }

    /// The line under the opinion. For a booking it says what saving does, until it was added.
    private var hint: String {
        if case .booking = choice, added == nil {
            return L.t("عند الحفظ، يُضاف هذا النشاط إلى سجل هواياتك", "Saving also adds this activity to your hobby log")
        }
        return L.t("يظهر رأيك في ملفك الشخصي", "Your opinion is shown on your profile")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        HobbyThumb(item: item, category: saved.category, corner: 12)
                            .frame(width: 64, height: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item?.title ?? saved.title).font(.app(16, .semibold))
                            Text(Fmt.fullDay(choice.date)).font(.app(12)).foregroundStyle(Theme.muted)
                        }
                    }
                }
                Section {
                    TextField(L.t("لماذا كانت هذه أفضل تجربة قمت بها؟", "Why was this your favourite?"), text: $note, axis: .vertical)
                        .lineLimit(3...8)
                } footer: {
                    if let error = viewModel.errorMessage {
                        Text(error).foregroundStyle(Theme.dangerText)
                    } else {
                        Text(L.line("\(note.utf16.count)/\(Self.limit)", hint))
                    }
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("أفضل تجربة", "My favourite experience"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("حفظ", "Save")) { Task { await save() } }
                        .disabled(!isValid || saving)
                }
            }
        }
        .onAppear {
            viewModel.errorMessage = nil
            if case .entry(let entry) = choice { note = entry.favouriteNote }
        }
        .onChange(of: note) { _, text in
            if text.utf16.count > Self.limit { note = text.cut(toSize: Self.limit) }
        }
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled(saving) // no swipe away in the middle of a save
        .presentationBackground(Color(uiColor: .systemGroupedBackground))
        .appLayoutDirection()
    }

    /// Saves the opinion. A past booking is a real activity the user did, so it goes into the log
    /// first and then becomes the favourite. If a step fails, the footer shows why.
    private func save() async {
        saving = true
        defer { saving = false }
        let entry: HobbyEntry
        switch choice {
        case .entry(let chosen):
            entry = chosen
        case .booking(let booking, let item):
            // The picker offers a booking only while its activity is not in the log. If it is there
            // now, an earlier try saved it (this sheet was closed before that save ended): use it.
            if added == nil { added = viewModel.entries.first { $0.itemId == item.id } }
            if added == nil { added = await viewModel.add(item: item, date: booking.date, note: "", session: session) }
            guard let added else { return }
            entry = added
        }
        // Closing the sheet underneath (the picker) closes this one too.
        if await viewModel.setFavourite(entry, note: note, uid: session.user?.id) {
            if let onSaved { onSaved() } else { dismiss() }
        }
    }
}
