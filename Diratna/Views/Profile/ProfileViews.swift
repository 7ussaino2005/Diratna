// Diratna – F6, F7 · Profile, bookings, hobby log and rewards

import SwiftUI

// MARK: - Profile

/// Account page (F6, Sprint 3 redesign): the same Bahrain photo and waves as Home,
/// a floating avatar and stats card, then the user's tools in rounded cards.
struct ProfileView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @AppStorage("lang") private var lang = "ar"
    @AppStorage("appearance") private var appearance = "system"
    @State private var confirmLogout = false
    @State private var confirmSeed = false
    /// Height of the status bar, so the photo can reach the top of the screen.
    @State private var topInset: CGFloat = 0
    /// All requests, loaded only for admins to show how many are waiting.
    @State private var adminRequests = RequestsViewModel()

    var body: some View {
        ScrollView {
            if let user = session.user {
                VStack(spacing: 22) {
                    ProfileBanner(user: user, topInset: topInset)
                    ProfileStats(points: user.points, bookings: session.bookings.count, saved: user.saved.count)
                        .padding(.horizontal)
                        .padding(.top, -12)

                    // Admin only: a clear tab for admin tasks (F1/F11). Everyone else never sees it.
                    if user.isAdmin {
                        AdminProfileCard(newRequests: adminRequests.count(.pending)) { confirmSeed = true }
                            .padding(.horizontal)
                    }

                    card(nil) {
                        link("person", L.t("تعديل البروفايل", "Edit profile"), Theme.teal) { EditProfileView() }
                        link("bookmark", L.t("المحفوظات", "Saved"), Color(hex: 0xD9534F)) { SavedView() }
                        link("calendar", L.t("حجوزاتي", "My bookings"), Color(hex: 0x3B7DD8)) { MyBookingsView() }
                        link("book.closed", L.t("سجل الهوايات", "Hobby log"), Color(hex: 0x8E5BD0)) { HobbyLogView() }
                        link("gift", L.t("النقاط والمكافآت", "Points & rewards"), Color(hex: 0xD9A23A), last: true) { RewardsView() }
                    }

                    // Providers, hosts and admins can send listings. Explorers only browse, so they never see this card.
                    if !user.type.requestKinds.isEmpty {
                        card(listingCardTitle(user.type)) {
                            link("chart.bar", L.t("نشاطاتي ولوحة التحكم", "My listings & dashboard"), Theme.teal) { ProviderDashboardView() }
                            link("plus", user.type == .host ? L.t("أضف تجمع أو فعالية", "Add a meetup or event")
                                                            : L.t("أضف محلك أو فعاليتك أو إعلانك", "Add your shop, event or ad"),
                                 Theme.success) { SubmitRequestView(type: user.type) }
                            link("doc.text", L.t("طلباتي", "My requests"), Color(hex: 0xD9A23A), last: true) { MyRequestsView() }
                        }
                    }

                    card(L.t("الإعدادات", "Settings")) {
                        Menu {
                            Picker(L.t("اللغة", "Language"), selection: $lang) {
                                Text("العربية").tag("ar")
                                Text("English").tag("en")
                            }
                        } label: {
                            ProfileRow(icon: "globe", title: L.t("اللغة", "Language"), color: Color(hex: 0x3B7DD8),
                                       value: lang == "ar" ? "العربية" : "English", chevron: false)
                        }
                        Menu {
                            Picker(L.t("المظهر", "Appearance"), selection: $appearance) {
                                Text(L.t("حسب الجهاز", "System")).tag("system")
                                Text(L.t("فاتح", "Light")).tag("light")
                                Text(L.t("مظلم", "Dark")).tag("dark")
                            }
                        } label: {
                            ProfileRow(icon: "moon", title: L.t("المظهر", "Appearance"), color: Color(hex: 0x4B4F8C),
                                       value: appearanceTitle, last: true, chevron: false)
                        }
                    }

                    card(L.t("عن ديرتنا", "About Diratna")) {
                        link("info.circle", L.t("عن التطبيق", "About"), Color(hex: 0x6B7B80)) { InfoPageView(kind: .about) }
                        link("lock", L.t("سياسة الخصوصية", "Privacy policy"), Color(hex: 0x6B7B80)) { InfoPageView(kind: .privacy) }
                        link("doc.plaintext", L.t("شروط الاستخدام", "Terms of use"), Color(hex: 0x6B7B80)) { InfoPageView(kind: .terms) }
                        link("envelope", L.t("تواصل معنا", "Contact us"), Color(hex: 0x6B7B80), last: true) { InfoPageView(kind: .contact) }
                    }

                    Button(role: .destructive) { confirmLogout = true } label: {
                        Label(L.t("تسجيل الخروج", "Log out"), systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.app(15, .semibold))
                            .foregroundStyle(Theme.dangerText)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Theme.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: 20))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal)
                }
                .padding(.bottom, 28)
            }
        }
        .background(Theme.bg)
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
        .toolbar(.hidden, for: .navigationBar)
        .confirmationDialog(L.t("تبي تطلع من حسابك؟", "Log out of your account?"), isPresented: $confirmLogout, titleVisibility: .visible) {
            Button(L.t("تسجيل الخروج", "Log out"), role: .destructive) { session.logout() }
        }
        .confirmationDialog(L.t("تحميل البيانات التجريبية لـ Firestore؟", "Upload demo data to Firestore?"), isPresented: $confirmSeed, titleVisibility: .visible) {
            Button(L.t("تحميل", "Upload")) { Task { await catalog.seedDemoData() } }
        }
        .task { if session.user?.isAdmin == true { await adminRequests.load() } }
        .refreshable {
            await session.refreshUser()
            await session.loadBookings()
            if session.user?.isAdmin == true { await adminRequests.load() }
        }
    }

    private func listingCardTitle(_ type: UserType) -> String {
        switch type {
        case .host: L.t("لمنظمي التجمعات", "For community hosts")
        case .admin: L.t("النشاطات والإعلانات", "Listings & ads")
        default: L.t("للمحلات والمنظمين", "For shops & organizers")
        }
    }

    private var appearanceTitle: String {
        switch appearance {
        case "light": L.t("فاتح", "Light")
        case "dark": L.t("مظلم", "Dark")
        default: L.t("حسب الجهاز", "System")
        }
    }

    /// A titled rounded card, like the cards on Home.
    private func card<Content: View>(_ title: String?, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title {
                Text(title).font(.app(13, .semibold)).foregroundStyle(Theme.muted).padding(.horizontal, 6)
            }
            VStack(spacing: 0) { content() }
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
        }
        .padding(.horizontal)
    }

    /// A row that opens another page.
    private func link<Destination: View>(_ icon: String, _ title: String, _ color: Color, last: Bool = false,
                                         @ViewBuilder destination: @escaping () -> Destination) -> some View {
        NavigationLink(destination: destination) {
            ProfileRow(icon: icon, title: title, color: color, last: last)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Profile parts (F6, Sprint 3)

/// The admin tab on Profile: opens the admin panel and shows how many requests are waiting.
private struct AdminProfileCard: View {
    let newRequests: Int
    let loadDemo: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            NavigationLink { AdminDashboardView() } label: {
                HStack(spacing: 14) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.title2).foregroundStyle(Theme.gold)
                        .frame(width: 50, height: 50)
                        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 15))
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L.t("لوحة الأدمن", "Admin panel")).font(.app(18, .bold))
                        Text(newRequests > 0
                             ? L.t("\(newRequests) طلب جديد ينتظر مراجعتك", "\(newRequests) new \(newRequests == 1 ? "request" : "requests") waiting for you")
                             : L.t("ما في طلبات جديدة، كل شي تمام", "No new requests, all clear"))
                            .font(.app(13)).opacity(0.9)
                    }
                    Spacer(minLength: 6)
                    if newRequests > 0 {
                        Text("\(newRequests)")
                            .font(.app(14, .bold)).foregroundStyle(Theme.tealDark)
                            .frame(minWidth: 30, minHeight: 30)
                            .background(Theme.gold, in: Circle())
                    }
                    Image(systemName: "chevron.forward").font(.footnote.weight(.bold)).opacity(0.7)
                }
                .foregroundStyle(.white)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: loadDemo) {
                Label(L.t("تحميل البيانات التجريبية", "Load demo data"), systemImage: "square.and.arrow.down")
                    .font(.app(13, .semibold))
                    .frame(maxWidth: .infinity, minHeight: 40)
                    .background(.white.opacity(0.14), in: Capsule())
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background {
            ZStack(alignment: .bottom) {
                Theme.headerGradient
                WaveShape(start: 0.55, end: 0.3).fill(.white.opacity(0.08)).frame(height: 60)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22))
        }
        .accessibilityElement(children: .contain)
    }
}

/// One row in a profile card: coloured icon square, title, optional value and a chevron.
private struct ProfileRow: View {
    let icon: String
    let title: String
    let color: Color
    var value: String? = nil
    var last = false
    var chevron = true

    var body: some View {
        HStack(spacing: 14) {
            // One calm brand style for every row (teal on light teal), instead of many colours.
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(Theme.tealText)
                .frame(width: 34, height: 34)
                .background(Theme.tealLight, in: Circle())
                .accessibilityHidden(true)
            Text(title).font(.app(15)).foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            if let value {
                Text(value).font(.app(14)).foregroundStyle(Theme.tealText)
                Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.semibold)).foregroundStyle(Theme.muted)
            }
            if chevron {
                Image(systemName: "chevron.forward").font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted.opacity(0.6))
            }
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 54)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            if !last { Rectangle().fill(Theme.line).frame(height: 1).padding(.leading, 60) }
        }
    }
}

/// The photo banner with the waves, a short line for the account type and the avatar on the waves.
private struct ProfileBanner: View {
    let user: AppUser
    let topInset: CGFloat
    private let part = DayPart.now

    /// A short line that fits each account type.
    /// A different line each time the page opens, so the header feels alive.
    @State private var lineIndex = Int.random(in: 0..<4)

    /// Four short lines for each account type (Arabic, English).
    private var lines: [(String, String)] {
        switch user.type {
        case .explorer: [
            ("كل ويكند في البحرين له حكاية، وأنت بطلها", "Every Bahraini weekend has a story, and you're in it"),
            ("من سوق المنامة لقلعة البحرين، الديرة كلها تنتظرك", "From Manama souq to Bahrain Fort, the island is waiting"),
            ("جرّب شي جديد هالأسبوع، وخل النقاط تشتغل لك", "Try something new this week and let the points add up"),
            ("ديرتك أحلى لما تكتشفها بنفسك", "Home feels better when you explore it yourself")]
        case .provider: [
            ("نشاطك يستاهل يوصل لكل بيت في البحرين", "Your activity deserves to reach every home in Bahrain"),
            ("كل مقعد ينحجز هو ابتسامة جديدة", "Every seat booked is a new smile"),
            ("اعرض فكرتك، واحنا نوصلك بالناس", "Share your idea, we'll bring the people"),
            ("من محلك الصغير لأكبر فعالية، المكان لك", "From a small shop to a big event, there's room for you")]
        case .host: [
            ("أحلى الذكريات تبدأ بتجمع بسيط", "The best memories start with a simple meetup"),
            ("اجمع الناس على هواية وحدة، والباقي يصير", "Bring people together around a hobby; the rest follows"),
            ("كل تجمع تنظمه يقرّب أهل الديرة من بعض", "Every meetup you host brings neighbours closer"),
            ("صحبة حلوة تبدأ بدعوة منك", "Good company starts with your invite")]
        case .admin: [
            ("أنت عين ديرتنا اللي تحرسها", "You're the eye that looks after Diratna"),
            ("كل طلب تراجعه يخلي التجربة أصدق للناس", "Every request you review keeps Diratna honest"),
            ("محتوى نظيف، وناس مرتاحين، هذي مهمتك", "Clean listings and happy people, that's your job"),
            ("وراء كل نشاط موثوق، أدمن صاحي", "Behind every trusted listing is a wide-awake admin")]
        }
    }

    private var tagline: String {
        let line = lines[lineIndex % lines.count]
        return L.t(line.0, line.1)
    }

    var body: some View {
        VStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Image("LogoWhite").resizable().scaledToFit().frame(height: 44)
                        .accessibilityLabel("Diratna")
                    Spacer()
                    Label(Fmt.fullDay(Date()), systemImage: part.icon)
                        .font(.app(12, .semibold))
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(.black.opacity(0.3), in: Capsule())
                }
                VStack(alignment: .leading, spacing: 6) {
                    Text(L.t("حسابي", "My profile")).font(.app(32, .heavy))
                    Text(tagline)
                        .font(.app(15, .medium)).opacity(0.95)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)
                        .id(lineIndex)
                }
            }
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.35), radius: 6, y: 1)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .padding(.top, 8)
            .padding(.bottom, 100)
            .background { photo }
            .onTapGesture { withAnimation(.easeInOut) { lineIndex += 1 } } // tap the header for another line

            avatar.padding(.top, -78)

            VStack(spacing: 6) {
                Text(user.fullName).font(.app(22, .bold)).foregroundStyle(Theme.ink)
                Text("@\(user.username)").font(.app(13)).foregroundStyle(Theme.muted)
                HStack(spacing: 6) {
                    Image(systemName: user.type.icon)
                    Text(user.type.title)
                }
                .font(.app(12, .semibold)).foregroundStyle(Theme.tealText)
                .padding(.horizontal, 12).padding(.vertical, 6)
                .background(Theme.tealLight, in: Capsule())
                .padding(.top, 2)
            }
        }
    }

    /// White circle with the initials, a gold ring and a small badge with the account type.
    private var avatar: some View {
        Text(user.initials)
            .font(.app(30, .bold)).foregroundStyle(Theme.tealDark)
            .frame(width: 96, height: 96)
            .background(.white, in: Circle())
            .overlay(Circle().stroke(Theme.goldGradient, lineWidth: 4))
            .padding(5)
            .background(Theme.bg, in: Circle())
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: user.type.icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.tealDark)
                    .frame(width: 32, height: 32)
                    .background(Theme.gold, in: Circle())
                    .overlay(Circle().stroke(Theme.bg, lineWidth: 3))
                    .accessibilityHidden(true)
            }
            .accessibilityLabel(user.fullName)
    }

    /// The same time-of-day Bahrain photo and three waves as the Home screen.
    private var photo: some View {
        Color.clear
            .overlay { Image(part.photo).resizable().scaledToFill() }
            .overlay {
                LinearGradient(colors: [.black.opacity(0.55), .black.opacity(0.2), Theme.tealDark.opacity(0.6)],
                               startPoint: .top, endPoint: .bottom)
            }
            .clipped()
            .padding(.top, -topInset)
            .overlay(alignment: .bottom) {
                ZStack(alignment: .bottom) {
                    WaveShape(start: 0.3, end: 0.35).fill(Theme.danger).frame(height: 92)
                    WaveShape(start: 0.5, end: 0.25).fill(Theme.teal).frame(height: 84)
                    WaveShape(start: 0.6, end: 0.3).fill(Theme.bg).frame(height: 72)
                }
                .offset(y: 1)
            }
            .accessibilityHidden(true)
    }
}

/// Points, bookings and saved in one floating card.
private struct ProfileStats: View {
    let points: Int
    let bookings: Int
    let saved: Int

    var body: some View {
        HStack(spacing: 0) {
            stat("star.circle.fill", "\(points)", L.t("نقطة", "Points"), Theme.goldText)
            divider
            stat("calendar.circle.fill", "\(bookings)", L.t("حجوزات", "Bookings"), Theme.tealText)
            divider
            stat("bookmark.circle.fill", "\(saved)", L.t("محفوظة", "Saved"), Color(hex: 0xD9534F))
        }
        .padding(.vertical, 14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
    }

    private var divider: some View {
        Rectangle().fill(Theme.line).frame(width: 1, height: 36)
    }

    private func stat(_ icon: String, _ value: String, _ label: String, _ color: Color) -> some View {
        VStack(spacing: 3) {
            Text(value).font(.app(22, .bold)).foregroundStyle(Theme.tealText)
            Text(label).font(.app(11)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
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

/// Points balance, a level, the rewards it can buy and the ones ready to use.
/// A reward is used later, on the booking form.
struct RewardsView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var redeemed: Reward?
    @State private var confirming: Reward?
    @State private var working = false
    @State private var shownPoints = 0

    var body: some View {
        let points = session.user?.points ?? 0
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                balanceCard(points)
                if !owned.isEmpty { wallet }
                earnSection
                VStack(alignment: .leading, spacing: 10) {
                    sectionTitle(L.t("استبدل نقاطك", "Spend your XP"), icon: "gift.fill")
                    ForEach(Reward.all) { coupon($0, points: points) }
                    if let error = session.errorMessage {
                        Text(error).font(.app(12)).foregroundStyle(Theme.dangerText)
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("النقاط والمكافآت", "Points & rewards"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            session.errorMessage = nil
            if reduceMotion { shownPoints = points }
            else { withAnimation(.easeOut(duration: 0.9)) { shownPoints = points } }
        }
        .onChange(of: points) { withAnimation(.snappy) { shownPoints = points } }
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
        .sheet(item: $redeemed) { reward in
            RedeemedSheet(reward: reward)
                .presentationDetents([.medium])
        }
        .sensoryFeedback(.success, trigger: redeemed)
    }

    /// Rewards the user has and has not used yet.
    private var owned: [Reward] { Reward.all.filter { session.owned($0) > 0 } }

    // MARK: Balance

    private func balanceCard(_ points: Int) -> some View {
        let level = RewardLevel(points: points)
        let next = Reward.all.sorted { $0.cost < $1.cost }.first { $0.cost > points }
        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 16) {
                ZStack {
                    Circle().stroke(.white.opacity(0.18), lineWidth: 9)
                    Circle()
                        .trim(from: 0, to: level.progress(points: shownPoints))
                        .stroke(Theme.goldGradient, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: level.icon)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(Theme.goldGradient)
                }
                .frame(width: 88, height: 88)
                .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(L.t("رصيدك", "Your balance")).font(.app(13)).opacity(0.85)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(shownPoints)")
                            .font(.app(38, .heavy))
                            .contentTransition(.numericText(value: Double(shownPoints)))
                        Text(L.t("نقطة", "XP")).font(.app(15, .bold)).foregroundStyle(Theme.gold)
                    }
                    Label(level.title, systemImage: "rosette")
                        .font(.app(12, .bold))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(.white.opacity(0.16), in: Capsule())
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                Image(systemName: next == nil ? "checkmark.seal.fill" : "lock.open.fill").foregroundStyle(Theme.gold)
                if let next {
                    Text(L.t("باقي \(next.cost - points) نقطة وتفتح: \(next.title)",
                             "\(next.cost - points) XP to unlock \(next.title)"))
                } else {
                    Text(L.t("كل المكافآت مفتوحة لك!", "Every reward is unlocked for you!"))
                }
            }
            .font(.app(13, .semibold))
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(Theme.headerGradient, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(alignment: .topTrailing) {
            Image(systemName: "sparkles").font(.system(size: 70)).foregroundStyle(.white.opacity(0.07))
                .offset(x: -10, y: 8).accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: Wallet

    /// Rewards ready to use on the next booking.
    private var wallet: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(L.t("جاهزة للاستخدام", "Ready to use"), icon: "wallet.pass.fill")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(owned) { reward in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(reward.badge).font(.app(22, .heavy))
                                Spacer()
                                Text("×\(session.owned(reward))").font(.app(13, .bold))
                                    .padding(.horizontal, 8).padding(.vertical, 2)
                                    .background(.white.opacity(0.25), in: Capsule())
                            }
                            Text(reward.title).font(.app(13, .semibold)).lineLimit(2)
                            Text(L.t("اختارها في صفحة الحجز", "Pick it on the booking form")).font(.app(11)).opacity(0.85)
                        }
                        .foregroundStyle(.white)
                        .padding(14)
                        .frame(width: 210, alignment: .leading)
                        .background(reward.color.gradient, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }
        }
    }

    // MARK: How to earn

    private var earnSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(L.t("كيف تجمع النقاط؟", "How to earn XP"), icon: "bolt.fill")
            HStack(spacing: 10) {
                earnTile("calendar.badge.checkmark", L.t("احجز تجربة", "Book an outing"), Reward.bookingPoints, Theme.teal)
                earnTile("star.bubble.fill", L.t("اكتب تقييم", "Write a review"), Reward.reviewPoints, Theme.gold)
            }
        }
    }

    private func earnTile(_ icon: String, _ title: String, _ points: Int, _ color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon).font(.system(size: 18, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(title).font(.app(14, .semibold))
            Text(L.code("+\(points) XP")).font(.app(18, .heavy)).foregroundStyle(Theme.tealText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }

    // MARK: Rewards to buy

    /// A reward drawn as a coupon: a coloured stub with the discount, then the details.
    private func coupon(_ reward: Reward, points: Int) -> some View {
        let unlocked = points >= reward.cost
        return HStack(spacing: 0) {
            VStack(spacing: 2) {
                Text(reward.badge).font(.app(22, .heavy)).minimumScaleFactor(0.7).lineLimit(1)
                Text(L.t("خصم", "OFF")).font(.app(11, .bold)).opacity(0.85)
            }
            .foregroundStyle(.white)
            .frame(width: 92)
            .frame(maxHeight: .infinity)
            .background(unlocked ? AnyShapeStyle(reward.color.gradient) : AnyShapeStyle(Theme.muted.opacity(0.45)))

            // Dashed tear line between the stub and the details
            Rectangle().fill(.clear).frame(width: 1)
                .overlay(Rectangle().stroke(style: StrokeStyle(lineWidth: 1.5, dash: [4, 4])).foregroundStyle(Theme.line))

            VStack(alignment: .leading, spacing: 8) {
                Text(reward.title).font(.app(15, .bold)).lineLimit(2)
                if let only = reward.onlyCategory {
                    CategoryTag(text: only.title, color: only.color)
                } else {
                    CategoryTag(text: L.t("كل الأقسام", "Every category"), color: Theme.teal)
                }
                if unlocked {
                    Button { confirming = reward } label: {
                        Label(L.t("استبدل بـ \(reward.cost)", "Redeem for \(reward.cost) XP"), systemImage: "sparkles")
                            .font(.app(13, .bold))
                            .padding(.horizontal, 14).frame(height: 36)
                            .background(Theme.goldGradient, in: Capsule())
                            .foregroundStyle(Color(hex: 0x0A3E43))
                    }
                    .buttonStyle(.plain)
                    .disabled(working)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(value: Double(max(points, 0)), total: Double(reward.cost)).tint(Theme.gold)
                        Label(L.t("\(points)/\(reward.cost) نقطة", "\(points)/\(reward.cost) XP"), systemImage: "lock.fill")
                            .font(.app(11, .semibold)).foregroundStyle(Theme.muted)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .fixedSize(horizontal: false, vertical: true)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line))
        .accessibilityElement(children: .combine)
    }

    private func sectionTitle(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon).font(.app(17, .bold)).foregroundStyle(Theme.ink)
    }

    /// Turns an optional value into the true/false binding an alert needs.
    private func isPresented(_ value: Binding<Reward?>) -> Binding<Bool> {
        Binding(get: { value.wrappedValue != nil }, set: { if !$0 { value.wrappedValue = nil } })
    }
}

/// Shown after a reward is redeemed.
private struct RedeemedSheet: View {
    let reward: Reward
    @Environment(\.dismiss) private var dismiss
    @State private var appear = false

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "gift.fill")
                .font(.system(size: 44))
                .foregroundStyle(.white)
                .frame(width: 96, height: 96)
                .background(reward.color.gradient, in: Circle())
                .scaleEffect(appear ? 1 : 0.4)
                .rotationEffect(.degrees(appear ? 0 : -20))
            Text(L.t("مبروك! المكافأة صارت لك", "It's yours!")).font(.app(22, .bold))
            Text(reward.title).font(.app(16, .semibold)).foregroundStyle(reward.color)
            Text(L.t("اختارها في صفحة الحجز الجاي وبينزل الخصم على طول.",
                     "Pick it on your next booking form and the discount comes off straight away."))
                .font(.app(14)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            Button(L.t("تمام", "Great")) { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .onAppear { withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { appear = true } }
    }
}

/// A level that grows with the points balance.
private struct RewardLevel {
    let points: Int

    private var steps: [Int] { [0, 200, 500, 1000] }
    private var index: Int { steps.lastIndex { points >= $0 } ?? 0 }

    var title: String {
        [L.t("مستكشف", "Explorer"), L.t("مغامر", "Adventurer"), L.t("ابن الديرة", "Local Hero"), L.t("أسطورة الديرة", "Diratna Legend")][index]
    }
    var icon: String { ["figure.walk", "map.fill", "star.fill", "crown.fill"][index] }

    /// How far the shown points are between this level and the next (0...1).
    func progress(points shown: Int) -> CGFloat {
        guard index < steps.count - 1 else { return 1 }
        let low = steps[index], high = steps[index + 1]
        return CGFloat(min(max(shown - low, 0), high - low)) / CGFloat(high - low)
    }
}

extension Reward {
    /// The discount in short, such as "10%" or "BD 2".
    var badge: String { percentOff > 0 ? "\(Int(percentOff * 100))%" : Fmt.price(amountOff) }
    /// Colour of the reward: its category, or teal for every category.
    var color: Color { onlyCategory?.color ?? Theme.teal }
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
