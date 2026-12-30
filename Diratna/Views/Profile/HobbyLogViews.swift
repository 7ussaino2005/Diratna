// Diratna – F7 · Hobby log: a timeline of real activities, a summary, and the add sheet

import SwiftUI

// MARK: - Hobby log

/// What the user has done in Diratna. Every entry is an activity from the catalog, shown as a
/// card with its photo on a timeline by date. A new entry earns 5 points, three times a day.
struct HobbyLogView: View {
    let viewModel: HobbyLogViewModel
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    /// nil = the add sheet is closed.
    @State private var adding: AddHobbySheet.Start?
    /// The entry whose "favourite" opinion is being written.
    @State private var favouriteOf: HobbyEntry?
    /// The entry waiting for the delete confirmation.
    @State private var deleting: HobbyEntry?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle")
                        .font(.app(13)).foregroundStyle(Theme.dangerText)
                }
                if let notice = viewModel.notice {
                    Label(notice, systemImage: "star.circle.fill")
                        .font(.app(13, .semibold)).foregroundStyle(Theme.goldText)
                        .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.gold.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
                }
                if let user = session.user {
                    HobbySummaryCard(viewModel: viewModel, paidToday: HobbyLogViewModel.paidToday(user), restricted: !user.canAct)
                }
                if !viewModel.entries.isEmpty {
                    timeline
                } else if viewModel.hasLoaded {
                    emptyCard
                } else if viewModel.loadFailed && !viewModel.isLoading {
                    // The reason is shown above. The log is not called empty before it was read once.
                    Button(L.t("حاول مرة أخرى", "Try again")) { Task { await viewModel.load(uid: session.user?.id) } }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)
                } else {
                    ProgressView().frame(maxWidth: .infinity).padding(.vertical, 30)
                }
                // Only when the log is known, so an activity that is already in it is not offered again.
                if viewModel.hasLoaded { bookingsSection }
            }
            .padding()
            .padding(.bottom, 20)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("سجل الهوايات", "Hobby log"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(L.t("إضافة", "Add"), systemImage: "plus") { adding = .pick }
                    .disabled(!viewModel.hasLoaded)
            }
        }
        .sheet(item: $adding) { start in AddHobbySheet(viewModel: viewModel, start: start) }
        .sheet(item: $favouriteOf) { entry in FavouriteNoteSheet(entry: entry, viewModel: viewModel) }
        .task { await viewModel.load(uid: session.user?.id) }
        .refreshable { await viewModel.refresh(uid: session.user?.id) }
        .onAppear { viewModel.notice = nil }    // a notice from an older save is not shown again
        .onDisappear { viewModel.notice = nil }
    }

    /// Month headers, then one card per entry with the day on the left.
    private var timeline: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(viewModel.months, id: \.month) { section in
                Text(Fmt.monthYear(section.month))
                    .font(.app(13, .semibold)).foregroundStyle(Theme.muted)
                    .padding(.horizontal, 6).padding(.top, 6)
                ForEach(section.entries) { entry in
                    HobbyEntryCard(entry: entry, item: entry.itemId.flatMap { catalog.item(id: $0) },
                                   onFavourite: { favouriteOf = entry },
                                   onDelete: { deleting = entry })
                        // The question opens from the card that is about to be deleted.
                        .confirmationDialog(L.t("هل تريد حذف هذا النشاط من سجلك؟", "Delete this activity from your log?"),
                                            isPresented: Binding(get: { deleting?.id == entry.id },
                                                                 set: { if !$0 { deleting = nil } }),
                                            titleVisibility: .visible) {
                            Button(L.t("حذف", "Delete"), role: .destructive) {
                                Task { await viewModel.delete(entry, uid: session.user?.id) }
                            }
                        } message: {
                            Text(L.t("تبقى لك النقاط التي حصلت عليها", "Points you already earned stay yours"))
                        }
                }
            }
        }
    }

    /// Promises points only when the next entry really earns them (not for a restricted account,
    /// when today's three are used, or while the points are paused).
    private var emptyHint: String {
        if let user = session.user, viewModel.pointsForNextEntry(user) > 0 {
            return L.t("أضف نشاطاً قمت به من ديرتنا، واحصل على 5 نقاط عن كل نشاط جديد",
                       "Add an activity you did from Diratna and earn 5 points for each new one")
        }
        return L.t("أضف نشاطاً قمت به من ديرتنا ليبقى في سجلك", "Add an activity you did from Diratna to keep it in your log")
    }

    private var emptyCard: some View {
        VStack(spacing: 12) {
            Image(systemName: "book.closed").font(.system(size: 40, weight: .light)).foregroundStyle(Theme.tealText)
            Text(L.t("سجلك فارغ حتى الآن", "Your log is empty")).font(.app(17, .bold)).foregroundStyle(Theme.ink)
            Text(emptyHint)
                .font(.app(14)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            Button(L.t("أضف نشاطاً", "Add an activity")) { adding = .pick }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.top, 4)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
    }

    /// Past bookings that are not in the log yet, each with an "Add" button that pre-fills the sheet.
    private var bookingsSection: some View {
        let pending = session.completedBookings.filter { !viewModel.contains(itemId: $0.itemId) }
        return Group {
            if !pending.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L.t("من حجوزاتك", "From your bookings"))
                        .font(.app(13, .semibold)).foregroundStyle(Theme.muted).padding(.horizontal, 6)
                    ForEach(pending) { booking in
                        let item = catalog.item(id: booking.itemId)
                        HStack(spacing: 12) {
                            HobbyThumb(item: item, category: item?.category ?? .activities, corner: 12)
                                .frame(width: 48, height: 48)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(booking.itemTitle).font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                                Text(Fmt.fullDay(booking.date)).font(.app(12)).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            if item != nil {
                                Button(L.t("أضف", "Add")) { adding = .booking(booking) }
                                    .font(.app(13, .semibold))
                                    .buttonStyle(.borderedProminent).tint(Theme.teal)
                            }
                        }
                        .padding(12)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
        }
    }
}

// MARK: - Pieces of the log

/// Totals at the top of the log: activities tried, points earned, and the categories with counts.
struct HobbySummaryCard: View {
    let viewModel: HobbyLogViewModel
    let paidToday: Int
    /// F10: a restricted account earns no points.
    var restricted = false

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 0) {
                stat("\(viewModel.distinctActivities)", L.t("نشاطات جربتها", "Activities tried"))
                divider
                stat("\(viewModel.pointsEarned)", L.t("نقاط من السجل", "Points earned"))
                divider
                stat("\(viewModel.categoryCounts.count)", L.t("أقسام", "Categories"))
            }
            if !viewModel.categoryCounts.isEmpty {
                WrapLayout(spacing: 8) {
                    ForEach(viewModel.categoryCounts, id: \.category) { pair in
                        Label(L.line(pair.category.title, "\(pair.count)"), systemImage: pair.category.icon)
                            .font(.app(12, .semibold))
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(pair.category.color.opacity(0.12), in: Capsule())
                            .foregroundStyle(pair.category.textColor)
                    }
                }
            }
            Label(todayLine, systemImage: "star.circle").font(.app(12)).foregroundStyle(Theme.muted)
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
    }

    /// How many entries can still earn points today.
    private var todayLine: String {
        if restricted {
            return L.t("حسابك مقيّد، لذا تُحفظ النشاطات بدون نقاط.", "Your account is restricted, so activities are saved without points.")
        }
        if viewModel.pointsPaused {
            return L.t("النقاط غير متاحة حالياً. نشاطاتك تُحفظ كالمعتاد.", "Points aren't available right now. Your activities are still saved.")
        }
        let left = max(0, HobbyEntry.paidEntriesPerDay - paidToday)
        return left == 0
            ? L.t("حصلت على كل نقاط اليوم (3 نشاطات في اليوم)", "Today's points are all earned (3 activities a day)")
            : L.line(L.t("كل نشاط جديد = \(L.code("+5")) نقاط", "Each new activity = +5 points"),
                     L.t("المتبقي اليوم: \(left)", "\(left) left today"))
    }

    private var divider: some View { Rectangle().fill(Theme.line).frame(width: 1, height: 36) }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.app(22, .bold)).foregroundStyle(Theme.tealText)
            Text(label).font(.app(11)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

/// The activity's photo, or a tile with the category icon when the activity is no longer in the catalog.
struct HobbyThumb: View {
    let item: Item?
    let category: ItemCategory
    var corner: CGFloat = 14

    var body: some View {
        if let item {
            ItemThumb(item: item, corner: corner)
        } else {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(category.color)
                .overlay {
                    Image(systemName: category.icon)
                        .font(.system(size: 26, weight: .light))
                        .foregroundStyle(category.tint)
                }
                .accessibilityHidden(true)
        }
    }
}

/// One activity on the timeline: the day on the left, then a card with the photo, title,
/// category, points and note. Tapping the card opens the activity; the menu has favourite and delete.
struct HobbyEntryCard: View {
    let entry: HobbyEntry
    let item: Item?
    var onFavourite: () -> Void
    var onDelete: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 2) {
                Text(Fmt.dayNumber(entry.date)).font(.app(20, .bold)).foregroundStyle(Theme.ink)
                Text(Fmt.weekdayShort(entry.date)).font(.app(11)).foregroundStyle(Theme.muted)
            }
            .frame(width: 44)
            .padding(.top, 10)
            .accessibilityElement(children: .combine)

            ZStack(alignment: .topTrailing) {
                if let item {
                    NavigationLink { ItemDetailView(itemID: item.id) } label: { card }
                        .buttonStyle(.plain)
                } else {
                    card
                }
                menu.padding(4)
            }
        }
    }

    private var card: some View {
        HStack(alignment: .top, spacing: 12) {
            HobbyThumb(item: item, category: entry.category).frame(width: 72, height: 72)
            VStack(alignment: .leading, spacing: 6) {
                Text(item?.title ?? entry.title)
                    .font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                    .lineLimit(2)
                    .padding(.trailing, 32) // room for the menu button
                HStack(spacing: 6) {
                    Label(entry.category.title, systemImage: entry.category.icon)
                        .font(.app(11, .semibold)).foregroundStyle(entry.category.textColor)
                    if entry.points > 0 {
                        Text(L.code("+\(entry.points)"))
                            .font(.app(11, .bold))
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(Theme.gold.opacity(0.18), in: Capsule())
                            .foregroundStyle(Theme.goldText)
                            .accessibilityLabel(L.t("\(entry.points) نقاط", L.plural(entry.points, "point", "points")))
                    }
                    if entry.isFavourite {
                        Image(systemName: "star.fill").font(.system(size: 11)).foregroundStyle(Theme.gold)
                            .accessibilityLabel(L.t("أفضل تجربة", "Favourite"))
                    }
                }
                if !entry.note.isEmpty {
                    Text(entry.note).font(.app(13)).foregroundStyle(Theme.muted).lineLimit(3)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))
    }

    private var menu: some View {
        Menu {
            Button { onFavourite() } label: {
                Label(entry.isFavourite ? L.t("عدّل رأيي", "Edit my opinion") : L.t("اجعلها أفضل تجربة", "Make it my favourite"),
                      systemImage: "star")
            }
            Button(role: .destructive) { onDelete() } label: {
                Label(L.t("احذف من السجل", "Delete from log"), systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.system(size: 18))
                .foregroundStyle(Theme.muted)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(L.t("خيارات", "Options"))
    }
}

// MARK: - Add an activity

/// Adds one activity to the log in two steps: pick a real activity from Diratna, then the day and a note.
struct AddHobbySheet: View {
    /// How the sheet opens: choose an activity, or start from a past booking.
    enum Start: Identifiable {
        case pick
        case booking(Booking)
        var id: String {
            if case .booking(let booking) = self { return booking.id }
            return "pick"
        }
    }

    let viewModel: HobbyLogViewModel
    let start: Start
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var item: Item?
    @State private var date = Date()
    @State private var note = ""
    @State private var search = ""
    @State private var category: ItemCategory?
    @State private var saving = false
    /// The points line as it was when Save was tapped. The live profile (F10) counts the entry
    /// before the save has finished, so without this the line would describe the next entry.
    @State private var savingLine: String?

    var body: some View {
        NavigationStack {
            Group {
                if let item { details(item) } else { picker }
            }
            .navigationTitle(item == nil ? L.t("ماذا فعلت؟", "What did you do?") : L.t("أضف للسجل", "Add to log"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
                if item != nil {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(L.t("حفظ", "Save")) { Task { await save() } }.disabled(saving)
                    }
                }
            }
        }
        .onAppear {
            viewModel.notice = nil
            viewModel.errorMessage = nil
            if case .booking(let booking) = start {
                item = catalog.item(id: booking.itemId)
                date = booking.date
            }
        }
        .presentationDetents([.large])
        .interactiveDismissDisabled(saving) // no swipe away in the middle of a save
        .presentationBackground(Color(uiColor: .systemGroupedBackground))
        .appLayoutDirection()
    }

    // MARK: Step 1 – pick a real activity

    /// Activities, events, courses and meetups from the catalog. Shops and ads are not hobbies.
    private var choices: [Item] {
        catalog.items
            .filter { $0.category != .openings && $0.adPlacement == nil }
            .filter { category == nil || $0.category == category }
            .filter { search.isEmpty || $0.titleAR.localizedCaseInsensitiveContains(search)
                                     || $0.titleEN.localizedCaseInsensitiveContains(search) }
            .sorted { $0.title.localizedCompare($1.title) == .orderedAscending }
    }

    /// Items this user booked, shown first.
    private var bookedIds: Set<String> { Set(session.bookings.map(\.itemId)) }

    private var picker: some View {
        let booked = choices.filter { bookedIds.contains($0.id) }
        let others = choices.filter { !bookedIds.contains($0.id) }
        return List {
            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Chip(title: L.t("الكل", "All"), selected: category == nil) { category = nil }
                        ForEach([ItemCategory.activities, .events, .courses, .gatherings]) { choice in
                            Chip(title: choice.title, icon: choice.icon, selected: category == choice, color: choice.color) {
                                category = choice
                            }
                        }
                    }
                }
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                .listRowBackground(Color.clear)
            }
            if !booked.isEmpty {
                Section(L.t("حجزتها في ديرتنا", "Booked in Diratna")) { ForEach(booked) { row($0) } }
            }
            Section(booked.isEmpty ? L.t("كل النشاطات", "All activities") : L.t("باقي النشاطات", "Other activities")) {
                if others.isEmpty && booked.isEmpty {
                    Text(L.t("لا توجد نتائج", "No results")).foregroundStyle(Theme.muted)
                }
                ForEach(others) { row($0) }
            }
        }
        .searchable(text: $search, prompt: L.t("ابحث عن نشاط", "Search activities"))
        .font(.app(15))
    }

    private func row(_ item: Item) -> some View {
        Button { self.item = item } label: {
            HStack(spacing: 12) {
                ItemThumb(item: item, corner: 10).frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.title).font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                    Text(L.line(item.category.title, item.area)).font(.app(12)).foregroundStyle(Theme.muted)
                }
                Spacer()
                if viewModel.contains(itemId: item.id) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(Theme.success)
                        .accessibilityLabel(L.t("في سجلك", "Already in your log"))
                }
                Image(systemName: "chevron.forward").font(.system(size: 12, weight: .semibold)).foregroundStyle(Theme.muted)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: Step 2 – when, and how was it

    private func details(_ item: Item) -> some View {
        Form {
            Section {
                HStack(spacing: 12) {
                    ItemThumb(item: item, corner: 12).frame(width: 64, height: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title).font(.app(16, .semibold))
                        Label(item.category.title, systemImage: item.category.icon)
                            .font(.app(12)).foregroundStyle(item.category.textColor)
                    }
                    Spacer()
                    Button(L.t("غيّر", "Change")) { self.item = nil }
                        .font(.app(13, .semibold))
                        .buttonStyle(.borderless) // only this button, not the whole row
                }
            }
            Section {
                DatePicker(L.t("متى قمت به؟", "When did you do it?"), selection: $date, in: ...Date(), displayedComponents: .date)
                TextField(L.t("كيف كانت التجربة؟ (اختياري)", "How was it? (optional)"), text: $note, axis: .vertical)
                    .lineLimit(3...6)
            } footer: {
                if let error = viewModel.errorMessage { Text(error).foregroundStyle(Theme.dangerText) }
            }
            Section {
                Label(savingLine ?? pointsLine, systemImage: "star.circle.fill")
                    .font(.app(13, .semibold)).foregroundStyle(Theme.goldText)
            }
        }
        .font(.app(15))
    }

    /// Tells the user what this entry earns before they save it.
    private var pointsLine: String {
        guard let user = session.user else { return "" }
        if !user.canAct { // F10
            return L.t("حسابك مقيّد، لذا يُحفظ هذا النشاط بدون نقاط", "Your account is restricted, so this one is saved without points")
        }
        if viewModel.pointsPaused {
            return L.t("النقاط غير متاحة حالياً، لذا يُحفظ هذا النشاط بدون نقاط", "Points aren't available right now, so this one is saved without points")
        }
        let points = viewModel.pointsForNextEntry(user)
        let number = HobbyLogViewModel.paidToday(user) + 1
        return points > 0
            ? L.t("هذا النشاط يعطيك \(L.code("+\(points)")) نقاط (\(number) من 3 اليوم)", "This entry earns +\(points) points (\(number) of 3 today)")
            : L.t("حصلت على نقاط 3 نشاطات اليوم، لذا يُحفظ هذا النشاط بدون نقاط", "You earned points for 3 activities today, so this one is saved without points")
    }

    private func save() async {
        guard let item else { return }
        savingLine = pointsLine
        saving = true
        let saved = await viewModel.add(item: item, date: date, note: note, session: session)
        saving = false
        if saved != nil { dismiss() } else { savingLine = nil }
    }
}
