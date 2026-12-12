// Diratna – F6, F7 · Profile, bookings, hobby log and rewards

import SwiftUI

// MARK: - Profile

/// Account page: personal lists, shop tools, admin link and settings (F6).
struct ProfileView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @AppStorage("lang") private var lang = "ar"
    @AppStorage("appearance") private var appearance = "system"
    @State private var confirmLogout = false
    @State private var confirmSeed = false

    var body: some View {
        List {
            if let user = session.user {
                Section {
                    VStack(spacing: 8) {
                        Text(user.initials)
                            .font(.app(26, .bold)).foregroundStyle(.white)
                            .frame(width: 84, height: 84)
                            .background(Theme.teal, in: Circle())
                        Text(user.fullName).font(.app(19, .bold))
                        Text("@\(user.username)").font(.app(13)).foregroundStyle(Theme.muted)
                        Label(user.type.title, systemImage: user.type.icon)
                            .font(.app(12, .semibold)).foregroundStyle(Theme.tealText)
                            .padding(.horizontal, 12).padding(.vertical, 6)
                            .background(Theme.tealLight, in: Capsule())
                        HStack(spacing: 10) {
                            stat("\(user.points)", L.t("نقطة", "points"))
                            stat("\(session.bookings.count)", L.t("حجوزات", "bookings"))
                            stat("\(user.saved.count)", L.t("محفوظة", "saved"))
                        }
                        .padding(.top, 6)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                }

                Section {
                    NavigationLink { EditProfileView() } label: { row("person", L.t("تعديل البروفايل", "Edit profile")) }
                    NavigationLink { SavedView() } label: { row("bookmark", L.t("المحفوظات", "Saved")) }
                    NavigationLink { MyBookingsView() } label: { row("calendar", L.t("حجوزاتي", "My bookings")) }
                    NavigationLink { HobbyLogView() } label: { row("book.closed", L.t("سجل الهوايات", "Hobby log")) }
                    NavigationLink { RewardsView() } label: { row("gift", L.t("النقاط والمكافآت", "Points & rewards")) }
                }

                // Explorers cannot send listings, so they do not see this section.
                if !user.type.requestKinds.isEmpty {
                    Section(user.type == .host ? L.t("لمنظمي التجمعات", "For community hosts") : L.t("للمحلات والمنظمين", "For shops & organizers")) {
                        NavigationLink { SubmitRequestView(type: user.type) } label: {
                            row("plus.circle", user.type == .host ? L.t("أضف تجمع أو فعالية", "Add a meetup or event")
                                                                  : L.t("أضف محلك أو فعاليتك أو إعلانك", "Add your shop, event or ad"))
                        }
                        NavigationLink { MyRequestsView() } label: { row("doc.text", L.t("طلباتي", "My requests")) }
                    }
                }

                if user.isAdmin {
                    Section(L.t("الأدمن", "Admin")) {
                        NavigationLink { AdminDashboardView() } label: { row("checkmark.shield", L.t("لوحة الأدمن", "Admin panel")) }
                        Button { confirmSeed = true } label: { row("square.and.arrow.down", L.t("تحميل البيانات التجريبية", "Load demo data")) }
                    }
                }

                Section(L.t("الإعدادات", "Settings")) {
                    Picker(selection: $lang) {
                        Text("العربية").tag("ar")
                        Text("English").tag("en")
                    } label: { row("globe", L.t("اللغة", "Language")) }
                    Picker(selection: $appearance) {
                        Text(L.t("حسب الجهاز", "System")).tag("system")
                        Text(L.t("فاتح", "Light")).tag("light")
                        Text(L.t("مظلم", "Dark")).tag("dark")
                    } label: { row("moon", L.t("المظهر", "Appearance")) }
                }

                Section {
                    NavigationLink { InfoPageView(kind: .about) } label: { row("info.circle", L.t("عن التطبيق", "About")) }
                    NavigationLink { InfoPageView(kind: .privacy) } label: { row("lock.shield", L.t("سياسة الخصوصية", "Privacy policy")) }
                    NavigationLink { InfoPageView(kind: .terms) } label: { row("doc.plaintext", L.t("شروط الاستخدام", "Terms of use")) }
                    NavigationLink { InfoPageView(kind: .contact) } label: { row("envelope", L.t("تواصل معنا", "Contact us")) }
                }

                Section {
                    Button(role: .destructive) { confirmLogout = true } label: {
                        Label(L.t("تسجيل الخروج", "Log out"), systemImage: "rectangle.portrait.and.arrow.right")
                    }
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("حسابي", "Profile"))
        .confirmationDialog(L.t("تبي تطلع من حسابك؟", "Log out of your account?"), isPresented: $confirmLogout, titleVisibility: .visible) {
            Button(L.t("تسجيل الخروج", "Log out"), role: .destructive) { session.logout() }
        }
        .confirmationDialog(L.t("تحميل البيانات التجريبية لـ Firestore؟", "Upload demo data to Firestore?"), isPresented: $confirmSeed, titleVisibility: .visible) {
            Button(L.t("تحميل", "Upload")) { Task { await catalog.seedDemoData() } }
        }
        .refreshable {
            await session.refreshUser()
            await session.loadBookings()
        }
    }

    /// One number under the user's name.
    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.app(20, .bold)).foregroundStyle(Theme.tealText)
            Text(label).font(.app(11)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
    }

    /// An icon and a title.
    private func row(_ icon: String, _ title: String) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: icon)
                .foregroundStyle(Theme.tealText)
        }
    }
}

// MARK: - Edit profile

/// Edit the name and phone number.
struct EditProfileView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var phone = ""
    @State private var saving = false

    private var isValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty
            && !lastName.trimmingCharacters(in: .whitespaces).isEmpty
            && SignupForm.isBahrainiMobile(phone)
    }

    var body: some View {
        Form {
            Section {
                TextField(L.t("الاسم الأول", "First name"), text: $firstName)
                TextField(L.t("اسم العائلة", "Last name"), text: $lastName)
                TextField(L.t("رقم الجوال", "Mobile"), text: $phone).keyboardType(.numberPad)
            } footer: {
                if let error = session.errorMessage {
                    Text(error).foregroundStyle(Theme.dangerText)
                } else if !isValid {
                    Text(L.t("اكتب الاسم ورقم بحريني من 8 أرقام", "Enter your name and an 8-digit Bahraini number"))
                }
            }
            Section {
                LabeledContent(L.t("اسم المستخدم", "Username"), value: "@\(session.user?.username ?? "")")
                LabeledContent(L.t("البريد", "Email"), value: session.user?.email ?? "")
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("تعديل البروفايل", "Edit profile"))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(L.t("حفظ", "Save")) {
                    Task {
                        saving = true
                        let done = await session.updateProfile(firstName: firstName.trimmingCharacters(in: .whitespaces),
                                                               lastName: lastName.trimmingCharacters(in: .whitespaces),
                                                               phone: phone.filter(\.isNumber))
                        saving = false
                        if done { dismiss() }
                    }
                }
                .disabled(!isValid || saving)
            }
        }
        .onAppear {
            session.errorMessage = nil
            firstName = session.user?.firstName ?? ""
            lastName = session.user?.lastName ?? ""
            phone = session.user?.phone ?? ""
        }
    }
}

// MARK: - Saved

/// Items the user saved.
struct SavedView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog

    var body: some View {
        let saved = catalog.items.filter { session.user?.saved.contains($0.id) ?? false }
        List(saved) { item in
            NavigationLink(value: item) { ItemRow(item: item) }
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .overlay {
            if saved.isEmpty { EmptyStateView(icon: "bookmark", title: L.t("ما حفظت شي للحين", "Nothing saved yet"), illustration: "illustration_heritage_houses") }
        }
        .navigationTitle(L.t("المحفوظات", "Saved"))
    }
}

// MARK: - Bookings

/// The user's bookings, newest first.
struct MyBookingsView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog

    var body: some View {
        List(session.bookings) { booking in
            if let item = catalog.item(id: booking.itemId) {
                NavigationLink(value: item) { bookingRow(booking, item: item) }
            } else {
                bookingRow(booking, item: nil)
            }
        }
        .listStyle(.insetGrouped)
        .overlay {
            if session.bookings.isEmpty {
                EmptyStateView(icon: "calendar", title: L.t("ما عندك حجوزات للحين", "No bookings yet"),
                               message: L.t("احجز نشاط أو سجّل في دورة وبتطلع هني", "Book an activity or join a course and it will show here"),
                               illustration: "illustration_kayak")
            }
        }
        .navigationTitle(L.t("حجوزاتي", "My bookings"))
        .refreshable { await session.loadBookings() }
    }

    /// One booking with its date, people, ID and price.
    private func bookingRow(_ booking: Booking, item: Item?) -> some View {
        HStack(spacing: 12) {
            if let item { ItemThumb(item: item).frame(width: 64, height: 64) }
            VStack(alignment: .leading, spacing: 4) {
                Text(booking.itemTitle).font(.app(15, .semibold))
                Label(Fmt.fullDay(booking.date), systemImage: "calendar").font(.app(12)).foregroundStyle(Theme.muted)
                HStack {
                    Label(booking.time, systemImage: "clock")
                    Label("\(booking.people)", systemImage: "person.2")
                }
                .font(.app(12)).foregroundStyle(Theme.muted)
                HStack {
                    Text(L.code("#\(booking.code)")).font(.app(11)).foregroundStyle(Theme.muted)
                    Spacer()
                    Text(Fmt.price(booking.total)).font(.app(14, .bold)).foregroundStyle(Theme.tealText)
                }
            }
        }
    }
}

// MARK: - Hobby log (F6)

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

// MARK: - Rewards (F7)

/// Points balance and the rewards it can buy. A reward is used later, on the booking form.
struct RewardsView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var redeemed: Reward?
    @State private var confirming: Reward?
    @State private var working = false

    private let goal = Reward.all.map(\.cost).max() ?? 500

    var body: some View {
        let points = session.user?.points ?? 0
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L.t("رصيدك", "Your balance")).font(.app(13)).opacity(0.85)
                    Text(L.t("\(points) نقطة", "\(points) points")).font(.app(32, .heavy))
                    ProgressView(value: Double(min(max(points, 0), goal)), total: Double(goal)).tint(Theme.gold).accessibilityHidden(true)
                }
                .foregroundStyle(.white)
                .padding()
                .listRowBackground(Theme.headerGradient)
            }
            Section(L.t("كيف تجمع النقاط؟", "How to earn points")) {
                LabeledContent(L.t("حجز", "Booking"), value: L.code("+\(Reward.bookingPoints)"))
                LabeledContent(L.t("تعليق", "Review"), value: L.code("+\(Reward.reviewPoints)"))
            }
            Section {
                ForEach(Reward.all) { rewardRow($0, points: points) }
            } header: {
                Text(L.t("المكافآت", "Rewards"))
            } footer: {
                if let error = session.errorMessage {
                    Text(error).foregroundStyle(Theme.dangerText)
                } else {
                    Text(L.t("بعد الاستبدال، اختار المكافأة في صفحة الحجز.", "After redeeming, choose the reward on the booking form."))
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("النقاط والمكافآت", "Points & rewards"))
        .onAppear { session.errorMessage = nil }
        .refreshable { await session.refreshUser() }
        .alert(L.t("تستبدل نقاطك؟", "Redeem your points?"), isPresented: isPresented($confirming), presenting: confirming) { reward in
            Button(L.t("استبدل", "Redeem")) {
                Task {
                    working = true
                    if await session.redeem(reward) { redeemed = reward }
                    working = false
                }
            }
            Button(L.t("إلغاء", "Cancel"), role: .cancel) {}
        } message: { reward in
            Text(L.t("\(reward.title) مقابل \(reward.cost) نقطة", "\(reward.title) for \(reward.cost) points"))
        }
        .alert(L.t("تم الاستبدال", "Redeemed"), isPresented: isPresented($redeemed), presenting: redeemed) { _ in
            Button(L.t("تمام", "OK")) {}
        } message: { reward in
            Text(reward.title)
        }
    }

    /// One reward with its cost and Redeem button.
    private func rewardRow(_ reward: Reward, points: Int) -> some View {
        HStack {
            Image(systemName: "gift").foregroundStyle(Theme.tealText).accessibilityHidden(true)
            VStack(alignment: .leading) {
                Text(reward.title)
                Text(L.t("\(reward.cost) نقطة", "\(reward.cost) points")).font(.app(12)).foregroundStyle(Theme.muted)
                if session.owned(reward) > 0 {
                    Text(L.t("جاهزة للاستخدام: \(session.owned(reward))", "Ready to use: \(session.owned(reward))"))
                        .font(.app(12, .semibold)).foregroundStyle(Theme.successText)
                }
            }
            Spacer()
            Button(points >= reward.cost ? L.t("استبدل", "Redeem") : L.t("مقفول", "Locked")) { confirming = reward }
                .buttonStyle(.borderedProminent)
                .fixedSize()
                .tint(Theme.teal)
                .disabled(points < reward.cost || working)
        }
    }

    /// Turns an optional value into the true/false binding an alert needs.
    private func isPresented(_ value: Binding<Reward?>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue != nil }, set: { if !$0 { value.wrappedValue = nil } })
    }
}

// MARK: - Static info pages

/// About, privacy, terms and contact pages.
struct InfoPageView: View {
    /// Which page to show.
    enum Kind { case about, privacy, terms, contact }
    let kind: Kind

    var body: some View {
        ScrollView {
            Text(text)
                .font(.app(15))
                .lineSpacing(6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle(title)
    }

    private var title: String {
        switch kind {
        case .about: L.t("عن التطبيق", "About")
        case .privacy: L.t("سياسة الخصوصية", "Privacy policy")
        case .terms: L.t("شروط الاستخدام", "Terms of use")
        case .contact: L.t("تواصل معنا", "Contact us")
        }
    }

    /// Credits that the photo licences ask for. The full list with links is in README.md.
    private var photoCredits: String {
        L.t("الصور من Wikimedia Commons:", "Photos from Wikimedia Commons:") + """

        Zairon (CC BY-SA 4.0)
        Think Heritage / Melanie Münzner (CC BY-SA 1.0)
        Gabby Canonizado (CC BY 2.0)
        Abdulla Al Muhairi (CC BY 2.0)
        Wikiklrsc (CC BY-SA 3.0)
        Ahmed Ali (CC BY 3.0)
        """
    }

    private var text: String {
        switch kind {
        case .about:
            L.t("ديرتنا يجمع كل اللي يصير في البحرين في مكان واحد: الفعاليات، الأنشطة، الدورات، التجمعات والافتتاحات الجديدة.\n\nمشروع IT8108 – Group 03.\n\n\(photoCredits)",
                "Diratna brings everything happening in Bahrain into one place: events, activities, courses, meetups and new openings.\n\nIT8108 project – Group 03.\n\n\(photoCredits)")
        case .privacy:
            L.t("نحفظ حسابك وحجوزاتك في Firebase، والصور اللي ترفعها في Cloudinary. اسمك الأول يطلع مع تعليقاتك. ما نبيع بياناتك، ونستخدمها بس عشان يشتغل التطبيق.",
                "Your account and bookings are stored in Firebase, and photos you upload are stored in Cloudinary. Your first name appears with your reviews. We don't sell your data and only use it to run the app.")
        case .terms:
            L.t("باستخدامك التطبيق توافق على كتابة تعليقات محترمة ومعلومات صحيحة. الحجوزات تخضع لسياسة كل جهة منظمة.",
                "By using the app you agree to post respectful reviews and accurate information. Bookings follow each organizer's policy.")
        case .contact:
            L.t("فريق ديرتنا – IT8108 Group 03\nبوليتكنك البحرين، مدينة عيسى\n\nللملاحظات: github.com/7ussaino2005/Diratna/issues",
                "The Diratna team – IT8108 Group 03\nBahrain Polytechnic, Isa Town\n\nFeedback: github.com/7ussaino2005/Diratna/issues")
        }
    }
}
