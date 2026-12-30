// Diratna – F6, F7 · Profile, bookings and rewards (the hobby log is in HobbyLogViews.swift)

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
    /// Height of the status bar, so the photo can reach the top of the screen.
    @State private var topInset: CGFloat = 0
    /// Admins only: what waits for them, shown on the admin panel card (listings, organizers, complaints).
    @State private var adminRequests = RequestsViewModel()
    @State private var adminAccounts = AccountsViewModel()
    @State private var newComplaints: Int?
    /// When the admin numbers were last loaded. Nil while they load the first time.
    @State private var adminUpdatedAt: Date?
    /// The hobby log, shared with the log page so the favourite card is always current (F7).
    @State private var log = HobbyLogViewModel()

    var body: some View {
        ScrollView {
            if let user = session.user {
                // Final polish: organizers explore, book and earn points like everyone else,
                // so the stats row shows for every account.
                VStack(spacing: 22) {
                    ProfileBanner(user: user, topInset: topInset)
                    ProfileStats(points: user.points, bookings: session.bookings.count, saved: user.saved.count)
                        .padding(.horizontal)
                        .padding(.top, -12)

                    // F10: a restricted account is told what is switched off, why and until when.
                    if user.status == .restricted {
                        RestrictedCard(access: user.access)
                            .padding(.horizontal)
                    }

                    // Sprint 4: an organizer sees whether the admin has verified their details.
                    if user.type.isOrganizer {
                        OrganizerStatusCard(review: user.organizerReview)
                            .padding(.horizontal)
                    }

                    // Sprint 4 (F7): the activity the user liked most, with their opinion.
                    FavouriteExperienceCard(viewModel: log)
                        .padding(.horizontal)

                    // Admin only: a clear tab for admin tasks (F1/F11). Everyone else never sees it.
                    if user.isAdmin {
                        AdminProfileCard(listings: adminCount(adminRequests.errorMessage) { adminRequests.count(.pending) },
                                         organizers: adminCount(adminAccounts.errorMessage) {
                                             adminAccounts.accounts.filter { $0.type.isOrganizer && $0.organizerReview.status == .pending }.count
                                         },
                                         complaints: adminUpdatedAt == nil ? nil : newComplaints,
                                         updatedAt: adminUpdatedAt)
                            .padding(.horizontal)
                    }

                    // Final polish: organizers explore too, so everyone gets the whole card.
                    card(nil) {
                        link("person", L.t("تعديل الملف الشخصي", "Edit profile"), Theme.teal) { EditProfileView() }
                        Group {
                            link("bookmark", L.t("المحفوظات", "Saved"), Color(hex: 0xD9534F)) { SavedView() }
                            link("map", L.t("خططي للنزهات", "My outing plans"), Color(hex: 0x2A9D8F)) { SavedPlansView() }
                            link("calendar", L.t("حجوزاتي", "My bookings"), Color(hex: 0x3B7DD8)) { MyBookingsView() }
                            link("book.closed", L.t("سجل الهوايات", "Hobby log"), Color(hex: 0x8E5BD0)) { HobbyLogView(viewModel: log) }
                            link("gift", L.t("النقاط والمكافآت", "Points & rewards"), Color(hex: 0xD9A23A), last: true) { RewardsView() }
                        }
                    }

                    // Sprint 4: one card with their listings by status, a clear "add" button and the dashboard.
                    // Final polish: organizers explore with the visitor tabs, so every organizer's work
                    // tools live here — providers see "My listings", community hosts "My communities".
                    if user.isAdmin || user.type.isOrganizer {
                        MyListingsCard(type: user.type, ownerId: user.id)
                            .padding(.horizontal)
                    }

                    // Sprint 4: password and deleting the account. The admin account can't be deleted here.
                    card(L.t("الحساب والأمان", "Account & security")) {
                        link("key", L.t("تغيير كلمة المرور", "Change password"), Color(hex: 0x17703A), last: user.isAdmin) { ChangePasswordView() }
                        if !user.isAdmin {
                            link("trash", L.t("حذف الحساب", "Delete account"), Theme.danger, last: true) { DeleteAccountView() }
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
                        // Sprint 4: a fuller privacy page, terms the admin can edit, complaints & suggestions and support.
                        link("lock", L.t("سياسة الخصوصية", "Privacy policy"), Color(hex: 0x6B7B80)) { PrivacyPolicyView() }
                        link("doc.plaintext", L.t("شروط الاستخدام", "Terms of use"), Color(hex: 0x6B7B80)) { TermsPageView() }
                        link("bubble.left.and.text.bubble.right", L.t("الشكاوى والمقترحات", "Complaints & suggestions"), Color(hex: 0x3B7DD8)) { FeedbackView() }
                        link("envelope", L.t("تواصل معنا والدعم الفني", "Contact us & support"), Color(hex: 0x6B7B80), last: true) { ContactSupportView() }
                    }

                    Button(role: .destructive) { confirmLogout = true } label: {
                        Label(L.t("تسجيل الخروج", "Log out"), systemImage: "rectangle.portrait.and.arrow.forward")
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
        .confirmationDialog(L.t("هل تريد تسجيل الخروج من حسابك؟", "Log out of your account?"), isPresented: $confirmLogout, titleVisibility: .visible) {
            Button(L.t("تسجيل الخروج", "Log out"), role: .destructive) { session.logout() }
        }
        .task {
            await log.load(uid: session.user?.id)
        }
        // Also runs when the admin comes back from the panel, so the numbers are current.
        .onAppear { Task { await loadAdminCounts() } }
        .refreshable {
            await session.refreshUser()
            await session.loadBookings()
            await log.load(uid: session.user?.id)
            await loadAdminCounts()
        }
    }

    /// Admins only: loads what waits for them. A number that could not be loaded stays empty ("–").
    private func loadAdminCounts() async {
        guard session.user?.isAdmin == true else { return }
        await adminRequests.load()
        await adminAccounts.load()
        newComplaints = (try? await ExtrasService.shared.allMessages())?.filter { $0.status == .new }.count
        adminUpdatedAt = Date()
    }

    /// A number for the admin card, or nil while it loads or when loading failed.
    private func adminCount(_ error: String?, _ value: () -> Int) -> Int? {
        adminUpdatedAt == nil || error != nil ? nil : value()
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

/// The admin's entry on Profile: what waits for them right now, each part opening its own page,
/// and when the numbers were updated. A number that could not be loaded shows "–".
private struct AdminProfileCard: View {
    let listings: Int?
    let organizers: Int?
    let complaints: Int?
    let updatedAt: Date?

    private var waiting: Int { (listings ?? 0) + (organizers ?? 0) + (complaints ?? 0) }

    private var subtitle: String {
        guard updatedAt != nil else { return L.t("جارٍ التحميل…", "Loading…") }
        if listings == nil || organizers == nil || complaints == nil {
            return L.t("تعذّر تحميل بعض الأرقام، اسحب للتحديث", "Some numbers didn't load. Pull to refresh.")
        }
        return waiting == 0 ? L.t("تمت مراجعة كل شيء، ولا يوجد ما ينتظرك", "All reviewed, nothing is waiting")
                            : L.t("بانتظار مراجعتك: \(waiting)", "\(L.plural(waiting, "item", "items")) waiting for your review")
    }

    private var updatedText: String? {
        guard let updatedAt else { return nil }
        let f = DateFormatter()
        f.locale = Locale(identifier: L.isArabic ? "ar" : "en")
        f.dateFormat = "h:mm a"
        return L.t("آخر تحديث \(f.string(from: updatedAt))", "Updated \(f.string(from: updatedAt))")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            NavigationLink { AdminDashboardView() } label: {
                HStack(spacing: 14) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.title2).foregroundStyle(Theme.gold)
                        .frame(width: 50, height: 50)
                        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 15))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L.t("لوحة الإشراف", "Admin panel")).font(.app(18, .bold))
                        Text(subtitle).font(.app(13)).opacity(0.9)
                    }
                    Spacer(minLength: 6)
                    Image(systemName: "chevron.forward").font(.footnote.weight(.bold)).opacity(0.7)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 10) {
                NavigationLink { AdminDashboardView() } label: {
                    tile(listings, L.t("إعلانات", "Listings"), icon: "doc.text.fill")
                }
                NavigationLink { AdminOrganizersView() } label: {
                    tile(organizers, L.t("منظّمون", "Organizers"), icon: "person.badge.shield.checkmark.fill")
                }
                NavigationLink { AdminFeedbackView() } label: {
                    tile(complaints, L.t("شكاوى", "Complaints"), icon: "bubble.left.and.exclamationmark.bubble.right.fill")
                }
            }
            .buttonStyle(.plain)

            if let updatedText {
                Label(updatedText, systemImage: "arrow.clockwise")
                    .font(.app(11)).opacity(0.75)
            }
        }
        .foregroundStyle(.white)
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

    /// One number that waits for the admin. Gold when something waits, so it stands out.
    private func tile(_ value: Int?, _ title: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).font(.system(size: 13, weight: .semibold)).opacity(0.85)
                .accessibilityHidden(true)
            Text(value.map { "\($0)" } ?? "–")
                .font(.app(22, .bold))
                .foregroundStyle((value ?? 0) > 0 ? Theme.gold : .white)
            Text(title).font(.app(12)).opacity(0.9).lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.line(value.map { "\($0)" } ?? "–", L.t("\(title) بانتظار المراجعة", "\(title) waiting")))
        .accessibilityAddTraits(.isButton)
    }
}

/// Sprint 4: the admin's own listings on Profile, like a real app: how many are in each state
/// (each number opens "My listings" on that state), a clear button to add one, and the dashboard.
private struct MyListingsCard: View {
    let type: UserType
    let ownerId: String
    @State private var requests = RequestsViewModel()
    /// False until the first load ends, so the numbers show "–" instead of a wrong 0.
    @State private var loaded = false

    /// Final polish: a community host sees "My communities" here, not the provider wording.
    private var isHost: Bool { type == .host }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            NavigationLink { destination } label: {
                HStack(spacing: 12) {
                    Image(systemName: isHost ? "person.3.fill" : "doc.text.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.tealText)
                        .frame(width: 44, height: 44)
                        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isHost ? L.t("مجتمعاتي", "My communities") : L.t("إعلاناتي", "My listings"))
                            .font(.app(17, .bold)).foregroundStyle(Theme.ink)
                        Text(subtitle).font(.app(12)).foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 6)
                    Text(L.t("عرض الكل", "See all")).font(.app(13, .semibold)).foregroundStyle(Theme.tealText)
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.bold)).foregroundStyle(Theme.muted)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 8) {
                ForEach([ListingRequest.Status.pending, .priced, .approved, .rejected], id: \.self) { tile($0) }
            }

            // Final polish: through the gate, so an unverified organizer reads why instead of a form
            // the rules would refuse.
            NavigationLink { AddListingTab() } label: {
                Label(isHost ? L.t("أضف تجمعاً جديداً", "Add a new meetup")
                             : L.t("أضف إعلاناً جديداً", "Add a new listing"),
                      systemImage: "plus.circle.fill")
            }
            .buttonStyle(PrimaryButtonStyle())

            Divider()

            NavigationLink { ProviderDashboardView() } label: {
                HStack(spacing: 10) {
                    Image(systemName: "chart.bar.xaxis")
                        .foregroundStyle(Theme.tealText)
                        .accessibilityHidden(true)
                    Text(L.t("لوحة التحكم والإحصاءات", "Dashboard and stats"))
                        .font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                    Spacer()
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.bold)).foregroundStyle(Theme.muted)
                        .accessibilityHidden(true)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
        .onAppear {
            Task {
                await requests.load(ownerId: ownerId)
                loaded = true
            }
        }
    }

    /// Hosts land on their communities screen; providers on the request list.
    @ViewBuilder private var destination: some View {
        if isHost { MyCommunitiesView() } else { MyRequestsView() }
    }

    private var failed: Bool { loaded && requests.errorMessage != nil }

    private var subtitle: String {
        if !loaded { return L.t("جارٍ التحميل…", "Loading…") }
        if failed { return L.t("تعذّر تحميل الأرقام", "Couldn't load the numbers") }
        let count = requests.requests.count
        if count == 0 {
            return isHost ? L.t("لم تنظّم أي تجمع بعد", "No meetups yet")
                          : L.t("لم ترسل أي إعلان بعد", "No listings yet")
        }
        if isHost {
            return L.t(L.arabicCount(count, one: "تجمع واحد", two: "تجمعان", few: "تجمعات", many: "تجمعاً", hundreds: "تجمع"),
                       L.plural(count, "meetup", "meetups"))
        }
        return L.t(L.arabicCount(count, one: "إعلان واحد", two: "إعلانان", few: "إعلانات", many: "إعلاناً", hundreds: "إعلان"),
                   L.plural(count, "listing", "listings"))
    }

    /// One status with its number. It opens "My listings" on that status.
    private func tile(_ status: ListingRequest.Status) -> some View {
        let value = loaded && !failed ? String(requests.count(status)) : "–"
        return NavigationLink { MyRequestsView(filter: status) } label: {
            VStack(spacing: 4) {
                Text(value)
                    .font(.app(20, .bold)).foregroundStyle(status.color)
                    .monospacedDigit()
                Text(status.shortTitle)
                    .font(.app(10, .semibold)).foregroundStyle(Theme.muted)
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.line(status.shortTitle, value))
        .accessibilityAddTraits(.isButton)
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
            ("لكل عطلة نهاية أسبوع في البحرين حكاية، وأنت بطلها", "Every Bahraini weekend has a story, and you're in it"),
            ("من سوق المنامة إلى قلعة البحرين، البلاد كلها تنتظرك", "From Manama souq to Bahrain Fort, the island is waiting"),
            ("جرّب شيئاً جديداً هذا الأسبوع، ودع النقاط تتراكم لك", "Try something new this week and let the points add up"),
            ("وطنك أجمل عندما تكتشفه بنفسك", "Home feels better when you explore it yourself")]
        case .provider: [
            ("نشاطك يستحق أن يصل إلى كل بيت في البحرين", "Your activity deserves to reach every home in Bahrain"),
            ("كل مقعد يُحجز هو ابتسامة جديدة", "Every seat booked is a new smile"),
            ("اعرض فكرتك، ونحن نوصلك بالناس", "Share your idea, we'll bring the people"),
            ("من محلك الصغير إلى أكبر فعالية، المكان لك", "From a small shop to a big event, there's room for you")]
        case .host: [
            ("أجمل الذكريات تبدأ بتجمّع بسيط", "The best memories start with a simple meetup"),
            ("اجمع الناس على هواية واحدة، وسيأتي الباقي", "Bring people together around a hobby; the rest follows"),
            ("كل تجمّع تنظّمه يقرّب أهل البلاد بعضهم من بعض", "Every meetup you host brings neighbours closer"),
            ("الصحبة الجميلة تبدأ بدعوة منك", "Good company starts with your invite")]
        case .admin: [
            ("أنت عين ديرتنا التي تحرسها", "You're the eye that looks after Diratna"),
            ("كل طلب تراجعه يجعل التجربة أصدق للناس", "Every request you review keeps Diratna honest"),
            ("محتوى نظيف، وأناس مرتاحون، هذه مهمتك", "Clean listings and happy people, that's your job"),
            ("وراء كل نشاط موثوق، مشرف يقظ", "Behind every trusted listing is a wide-awake admin")]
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
                        .accessibilityLabel(L.t("ديرتنا", "Diratna"))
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

            // F6: tapping the photo opens "Edit profile", where it is changed.
            NavigationLink { EditProfileView() } label: { avatar }
                .buttonStyle(.plain)
                .accessibilityHint(L.t("يفتح تعديل الملف الشخصي لتغيير صورتك", "Opens Edit profile to change your photo"))
                .padding(.top, -78)

            VStack(spacing: 6) {
                Text(user.fullName).font(.app(22, .bold)).foregroundStyle(Theme.ink)
                Text(user.details.summary.isEmpty ? user.email : user.details.summary)
                    .font(.app(13)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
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

    /// The profile photo (or the initials) in a white circle, a gold ring and a badge with the account type.
    private var avatar: some View {
        ProfileAvatar(user: user, size: 96)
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
            .overlay(alignment: .bottomLeading) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Theme.teal, in: Circle())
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
            stat("star.circle.fill", "\(points)", L.t("النقاط", "Points"), Theme.goldText)
            divider
            stat("calendar.circle.fill", "\(bookings)", L.t("الحجوزات", "Bookings"), Theme.tealText)
            divider
            stat("bookmark.circle.fill", "\(saved)", L.t("المحفوظات", "Saved"), Color(hex: 0xD9534F))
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

/// Edit the profile photo, the name and the details of the account type.
struct EditProfileView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var details = AccountDetails()
    @State private var saving = false
    /// Why the name or details were not saved. A copy, so a photo error is never shown here as well.
    @State private var saveProblem: String?

    /// A Provider or Host can change the business or community name, but not empty it.
    private var removesName: Bool {
        guard let saved = session.user?.details.name, !saved.isEmpty else { return false }
        return details.name.trimmingCharacters(in: .whitespaces).count < 2
    }

    private var isValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty
            && !lastName.trimmingCharacters(in: .whitespaces).isEmpty
            && !removesName
            && SignupForm.organizerFields.allSatisfy { detailError($0) == nil }
    }

    /// An organizer's answers follow the same checks as sign-up (mobile, Instagram, CR or note).
    private func detailError(_ field: SignupForm.Field) -> String? {
        guard let type = session.user?.type, type.isOrganizer, field != .orgName else { return nil }
        let check = SignupForm()
        check.type = type
        check.details = details
        return check.error(for: field)
    }

    var body: some View {
        Form {
            ProfilePhotoSection()
            Section {
                TextField(L.t("الاسم الأول", "First name"), text: $firstName)
                TextField(L.t("اسم العائلة", "Last name"), text: $lastName)
            } footer: {
                if let saveProblem {
                    Text(saveProblem).foregroundStyle(Theme.dangerText)
                } else if !isValid && !removesName {
                    Text(L.t("اكتب الاسم الأول واسم العائلة", "Enter your first and last name"))
                }
            }
            if let type = session.user?.type, type != .admin {
                Section {
                    AccountDetailsFields(type: type, details: $details,
                                         nameError: removesName ? L.t("لا يمكن أن يكون الاسم فارغاً", "The name can't be empty") : nil,
                                         focusError: detailError(.focus),
                                         mobileError: detailError(.mobile),
                                         instagramError: detailError(.instagram),
                                         registrationError: detailError(.registration),
                                         bioError: detailError(.bio)).padding(.vertical, 6)
                } header: {
                    Text(type.title)
                } footer: {
                    if type.isOrganizer {
                        Text(L.t("إذا غيّرت نوع النشاط أو الاسم أو السجل أو النبذة، يعود حسابك إلى مراجعة المشرف.",
                                 "If you change the activity type, name, CR or note, your account goes back to the admin for review."))
                    }
                }
            }
            Section {
                LabeledContent(L.t("نوع الحساب", "Account type"), value: session.user?.type.title ?? "")
                LabeledContent(L.t("البريد الإلكتروني", "Email"), value: session.user?.email ?? "")
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("تعديل الملف الشخصي", "Edit profile"))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(L.t("حفظ", "Save")) {
                    Task {
                        saving = true
                        let done = await session.updateProfile(firstName: firstName.trimmingCharacters(in: .whitespaces),
                                                               lastName: lastName.trimmingCharacters(in: .whitespaces),
                                                               details: details)
                        saving = false
                        saveProblem = done ? nil : session.errorMessage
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
            details = session.user?.details ?? AccountDetails()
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
            if saved.isEmpty { EmptyStateView(icon: "bookmark", title: L.t("لم تحفظ شيئاً بعد", "Nothing saved yet"), illustration: "illustration_heritage_houses") }
        }
        .navigationTitle(L.t("المحفوظات", "Saved"))
    }
}

// MARK: - Bookings

/// The user's bookings in two tabs (Sprint 4): upcoming (soonest first) and past (newest first).
/// Past bookings show "Visited" and a short summary, and open the item page where it can be reviewed.
struct MyBookingsView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    /// Which tab is shown.
    enum Tab: Hashable { case upcoming, past }
    @State private var tab: Tab = .upcoming
    /// Sprint 4: the past booking being reviewed from this list.
    @State private var reviewing: Item?

    private var today: Date { Calendar.current.startOfDay(for: Date()) }
    private var upcoming: [Booking] { session.bookings.filter { $0.date >= today }.sorted { $0.date < $1.date } }
    private var past: [Booking] { session.bookings.filter { $0.date < today }.sorted { $0.date > $1.date } }
    private var shown: [Booking] { tab == .upcoming ? upcoming : past }

    var body: some View {
        List {
            Section {
                Picker(L.t("الحجوزات", "Bookings"), selection: $tab) {
                    Text(L.t("القادمة \(upcoming.count)", "Upcoming \(upcoming.count)")).tag(Tab.upcoming)
                    Text(L.t("السابقة \(past.count)", "Past \(past.count)")).tag(Tab.past)
                }
                .pickerStyle(.segmented)
            }
            .listRowBackground(Color.clear)

            if tab == .past && !past.isEmpty {
                Section {
                    HStack {
                        summaryTile("\(past.count)", L.t("الحجوزات السابقة", "Past bookings"))
                        summaryTile(Fmt.price(past.reduce(0) { $0 + $1.total }), L.t("دفعت", "Spent"))
                        summaryTile("\(past.count * 50)", L.t("نقاط الحجوزات", "Points from bookings"))
                    }
                }
            }

            if tab == .upcoming {
                Section {
                    ForEach(upcoming) { booking in linkRow(booking) }
                }
            } else {
                // Sprint 4: each past booking has its own "write your review" button (+20 points).
                ForEach(past) { booking in
                    Section {
                        linkRow(booking)
                        // Final polish: organizers review their bookings too, just never their own listing.
                        if let item = catalog.item(id: booking.itemId), item.ownerId != session.user?.id {
                            Button { reviewing = item } label: {
                                Label(L.t("اكتب رأيك (+\(Reward.reviewPoints) نقطة)", "Write your review (+\(Reward.reviewPoints) points)"),
                                      systemImage: "square.and.pencil")
                                    .font(.app(14, .semibold))
                                    .foregroundStyle(Theme.tealText)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .sheet(item: $reviewing) { item in BookingReviewSheet(item: item) }
        .overlay {
            if shown.isEmpty {
                if tab == .upcoming {
                    EmptyStateView(icon: "calendar", title: L.t("لا توجد حجوزات قادمة", "No upcoming bookings"),
                                   message: L.t("احجز نشاطاً أو سجّل في دورة، وسيظهر هنا", "Book an activity or join a course and it will show here"),
                                   illustration: "illustration_kayak")
                } else {
                    EmptyStateView(icon: "clock.arrow.circlepath", title: L.t("لا توجد حجوزات سابقة", "No past bookings"),
                                   message: L.t("بعد أن تحضر حجزك، سيظهر هنا", "After you go to a booking, it shows here"))
                }
            }
        }
        .navigationTitle(L.t("حجوزاتي", "My bookings"))
        .refreshable { await session.loadBookings() }
    }

    /// A booking that opens its item's page when the item is still in the app.
    @ViewBuilder private func linkRow(_ booking: Booking) -> some View {
        if let item = catalog.item(id: booking.itemId) {
            NavigationLink(value: item) { bookingRow(booking, item: item) }
        } else {
            bookingRow(booking, item: nil)
        }
    }

    /// One number with its label, for the past-bookings summary.
    private func summaryTile(_ value: String, _ title: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.app(16, .bold)).foregroundStyle(Theme.tealText)
                .minimumScaleFactor(0.7).lineLimit(1)
            Text(title).font(.app(11)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    /// One booking with its date, people, ID and price.
    private func bookingRow(_ booking: Booking, item: Item?) -> some View {
        HStack(spacing: 12) {
            if let item { ItemThumb(item: item).frame(width: 64, height: 64) }
            VStack(alignment: .leading, spacing: 4) {
                Text(booking.itemTitle).font(.app(15, .semibold))
                Label(Fmt.fullDay(booking.date), systemImage: "calendar").font(.app(12)).foregroundStyle(Theme.muted)
                if booking.date < today {
                    Label(L.t("تمت الزيارة", "Visited"), systemImage: "checkmark.circle.fill")
                        .font(.app(11, .semibold)).foregroundStyle(Theme.successText)
                }
                HStack {
                    Label(booking.time, systemImage: "clock")
                    Label("\(booking.people)", systemImage: "person.2")
                }
                .font(.app(12)).foregroundStyle(Theme.muted)
                HStack {
                    Text(L.code("#\(booking.reference)")).font(.app(11)).foregroundStyle(Theme.muted)
                    Spacer()
                    Text(Fmt.price(booking.total)).font(.app(14, .bold)).foregroundStyle(Theme.tealText)
                }
            }
        }
    }
}

/// Sprint 4: writing a review from "My bookings". Says so if this item already has the user's review.
private struct BookingReviewSheet: View {
    let item: Item

    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = ReviewsViewModel()
    @State private var loaded = false

    var body: some View {
        Group {
            if !loaded {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.hasReview(by: session.user?.id) || session.user?.canAct == false {
                NavigationStack {
                    ContentUnavailableView {
                        Label(session.user?.canAct == false ? L.t("حسابك مقيّد", "Your account is restricted")
                                                             : L.t("قيّمته من قبل", "You already reviewed this"),
                              systemImage: session.user?.canAct == false ? "lock" : "star.bubble")
                    } description: {
                        Text(session.user?.canAct == false
                             ? L.t("كتابة التقييم موقوفة حتى تعود صلاحياتك.", "Writing reviews is off until your access is back.")
                             : L.t("يمكنك رؤية رأيك في صفحة \(item.title).", "You can see your review on the \(item.title) page."))
                    }
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) { Button(L.t("تم", "Done")) { dismiss() } }
                    }
                }
                .presentationDetents([.medium])
            } else {
                WriteReviewSheet(item: item, viewModel: viewModel).appLayoutDirection()
            }
        }
        .task {
            await viewModel.load(item)
            loaded = true
        }
    }
}

// MARK: - Rewards (F7)

/// Points balance, a level, the rewards it can buy and the ones ready to use.
/// A reward is used later, on the booking form.
struct RewardsView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var redeemed: Reward?
    @State private var confirming: Reward?
    @State private var working = false
    @State private var shownPoints = 0

    var body: some View {
        let points = session.user?.points ?? 0
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                balanceCard(points)
                historyLink // Sprint 4: where the points came from and where they went
                if !owned.isEmpty { wallet }
                badges(points)
                earnSection
                VStack(alignment: .leading, spacing: 10) {
                    sectionTitle(L.t("استبدل نقاطك", "Spend your points"), icon: "gift.fill")
                    if session.user?.canAct == false { // F10
                        RestrictedNotice(text: L.t("حسابك مقيّد، فاستبدال المكافآت موقوف", "Your account is restricted, so rewards can't be redeemed"))
                    }
                    ForEach(Reward.all) { coupon($0, points: points) }
                    TermsNote(L.t("النقاط والمكافآت لها شروط.", "Points and rewards have terms."), topic: .points)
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
        .alert(L.t("هل تريد استبدال نقاطك؟", "Redeem your points?"), isPresented: isPresented($confirming), presenting: confirming) { reward in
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

    /// Sprint 4: opens the points history.
    private var historyLink: some View {
        NavigationLink { PointsHistoryView() } label: {
            HStack(spacing: 12) {
                Image(systemName: "list.bullet.rectangle.portrait.fill")
                    .font(.app(16, .semibold)).foregroundStyle(Theme.tealText)
                    .frame(width: 38, height: 38)
                    .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.t("سجل النقاط", "Points history")).font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                    Text(L.t("من أين جاءت نقاطك وأين صرفتها", "Where your points came from and where they went"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.forward")
                    .font(.app(13, .semibold)).foregroundStyle(Theme.muted)
                    .accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(.plain)
    }

    // MARK: Balance

    private func balanceCard(_ points: Int) -> some View {
        let level = RewardLevel(points: points)
        let next = Reward.all.sorted { $0.cost < $1.cost }.first { $0.cost > points }
        // With very large text the ring goes above the balance, so the number keeps its width.
        let top = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                                               : AnyLayout(HStackLayout(alignment: .center, spacing: 16))
        return VStack(alignment: .leading, spacing: 16) {
            top {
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
                        Text(L.t(L.arabicNoun(shownPoints, singular: "نقطة", plural: "نقاط"), shownPoints == 1 ? "point" : "points"))
                            .font(.app(15, .bold)).foregroundStyle(Theme.gold)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.5) // shrinks a little before a number or word would break in two
                    Label(level.title, systemImage: "rosette")
                        .font(.app(12, .bold))
                        .padding(.horizontal, 10).padding(.vertical, 4)
                        .background(.white.opacity(0.16), in: Capsule())
                }
                if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: next == nil ? "checkmark.seal.fill" : "lock.open.fill").foregroundStyle(Theme.gold)
                    if let next {
                        let left = next.cost - points
                        Text(L.t("يتبقى \(L.arabicCount(left, one: "نقطة واحدة", two: "نقطتان", few: "نقاط", many: "نقطة")) لفتح \(next.title)",
                                 "\(L.plural(left, "point", "points")) to unlock \(next.title)"))
                    } else {
                        Text(L.t("كل المكافآت مفتوحة لك!", "Every reward is unlocked for you!"))
                    }
                }
                if let next {
                    ProgressView(value: Double(min(points, next.cost)), total: Double(next.cost))
                        .tint(Theme.gold)
                        .accessibilityHidden(true)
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
            Image(systemName: "gift.fill").font(.system(size: 70)).foregroundStyle(.white.opacity(0.07))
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
                            Text(L.t("اخترها في صفحة الحجز", "Pick it on the booking form")).font(.app(11)).opacity(0.85)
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

    // MARK: Badges

    /// Every level as a badge. The ones reached are gold; the others show the points still needed.
    private func badges(_ points: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(L.t("شاراتك", "Your badges"), icon: "rosette")
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                ForEach(RewardLevel.steps.indices, id: \.self) { index in
                    badge(index, points: points)
                }
            }
        }
    }

    private func badge(_ index: Int, points: Int) -> some View {
        let needed = RewardLevel.steps[index]
        let earned = points >= needed
        return VStack(spacing: 8) {
            Image(systemName: RewardLevel.icons[index])
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(earned ? AnyShapeStyle(Theme.goldGradient) : AnyShapeStyle(Theme.muted))
                .frame(width: 58, height: 58)
                .background(earned ? Theme.gold.opacity(0.16) : Theme.line.opacity(0.6), in: Circle())
                .overlay(Circle().stroke(earned ? Theme.gold : Theme.line, lineWidth: 2))
            Text(RewardLevel.titles[index]).font(.app(14, .bold)).foregroundStyle(earned ? Theme.ink : Theme.muted)
                .lineLimit(1).minimumScaleFactor(0.8)
            // How many points this badge needs, so everyone knows the goal.
            Label(needed == 0 ? L.t("من البداية", "From the start") : L.t("تحتاج \(needed) نقطة", "Needs \(needed) points"),
                  systemImage: "target")
                .font(.app(12, .semibold))
                .foregroundStyle(earned ? Theme.goldText : Theme.ink.opacity(0.75))
                .lineLimit(1).minimumScaleFactor(0.8)
                .padding(.horizontal, 10).padding(.vertical, 4)
                .background((earned ? Theme.gold : Theme.muted).opacity(0.14), in: Capsule())
            if earned {
                Label(L.t("حصلت عليها", "Earned"), systemImage: "checkmark.seal.fill")
                    .font(.app(11, .semibold)).foregroundStyle(Theme.successText)
            } else {
                Label(L.t("النقاط المتبقية: \(needed - points)", "\(needed - points) points to go"), systemImage: "lock.fill")
                    .font(.app(11, .semibold)).foregroundStyle(Theme.muted)
            }
        }
        .frame(maxWidth: .infinity)
        .card()
        .accessibilityElement(children: .combine)
    }

    // MARK: How to earn

    /// The three ways to earn points: booking, a review, and the hobby log.
    private var earnSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(L.t("كيف تجمع النقاط؟", "How to earn points"), icon: "bolt.fill")
            VStack(spacing: 0) {
                earnRow("calendar.badge.checkmark", L.t("احجز تجربة", "Book an outing"), nil,
                        Reward.bookingPoints, Theme.teal)
                Divider().padding(.leading, 54)
                earnRow("star.bubble.fill", L.t("اكتب تقييماً", "Write a review"), L.t("مرة واحدة لكل مكان", "Once for each place"),
                        Reward.reviewPoints, Theme.gold)
                Divider().padding(.leading, 54)
                earnRow("book.pages.fill", L.t("أضف نشاطاً إلى سجل الهوايات", "Add to your hobby log"),
                        L.t("\(HobbyEntry.paidEntriesPerDay) مرات في اليوم كحد أقصى", "Up to \(HobbyEntry.paidEntriesPerDay) times a day"),
                        HobbyEntry.pointsPerEntry, Theme.success)
            }
            .card()
        }
    }

    private func earnRow(_ icon: String, _ title: String, _ note: String?, _ points: Int, _ color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon).font(.system(size: 17, weight: .semibold))
                .foregroundStyle(color)
                .frame(width: 42, height: 42)
                .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                if let note { Text(note).font(.app(12)).foregroundStyle(Theme.muted) }
            }
            Spacer(minLength: 8)
            Text(L.t("\(L.code("+\(points)")) \(L.arabicNoun(points, singular: "نقطة", plural: "نقاط"))", "+\(points) points"))
                .font(.app(16, .heavy)).foregroundStyle(Theme.tealText)
                .lineLimit(1).fixedSize()
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }

    // MARK: Rewards to buy

    /// A reward drawn as a coupon: a coloured stub with the discount, then the details.
    private func coupon(_ reward: Reward, points: Int) -> some View {
        let unlocked = points >= reward.cost
        let have = session.owned(reward)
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
                HStack(alignment: .firstTextBaseline) {
                    Text(reward.title).font(.app(15, .bold)).lineLimit(2)
                    Spacer(minLength: 6)
                    if have > 0 {
                        Text(L.t("عندك ×\(have)", "Owned ×\(have)"))
                            .font(.app(11, .bold))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Theme.gold.opacity(0.18), in: Capsule())
                            .foregroundStyle(Theme.goldText)
                            .fixedSize()
                    }
                }
                if let only = reward.onlyCategory {
                    CategoryTag(text: only.title, color: only.color)
                } else {
                    CategoryTag(text: L.t("كل الأقسام", "Every category"), color: Theme.teal)
                }
                if unlocked {
                    Button { confirming = reward } label: {
                        Label(L.t("استبدل مقابل \(reward.cost) نقطة", "Redeem for \(reward.cost) points"), systemImage: "gift.fill")
                            .font(.app(13, .bold))
                            .padding(.horizontal, 14).frame(height: 36)
                            .background(Theme.goldGradient, in: Capsule())
                            .foregroundStyle(Color(hex: 0x0A3E43))
                    }
                    .buttonStyle(.plain)
                    .disabled(working || session.user?.canAct == false)
                    .opacity(session.user?.canAct == false ? 0.45 : 1)
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(value: Double(max(points, 0)), total: Double(reward.cost)).tint(Theme.gold)
                        Label(L.t("تبقّى \(L.arabicCount(reward.cost - points, one: "نقطة واحدة", two: "نقطتان", few: "نقاط", many: "نقطة")) — عندك \(points) من \(reward.cost)",
                                  "\(L.plural(reward.cost - points, "point", "points")) to go — you have \(points) of \(reward.cost)"),
                              systemImage: "lock.fill")
                            .font(.app(11, .semibold)).foregroundStyle(Theme.muted)
                            .lineLimit(1).minimumScaleFactor(0.8)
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
            Text(L.t("تهانينا! أصبحت المكافأة لك", "It's yours!")).font(.app(22, .bold))
            Text(reward.title).font(.app(16, .semibold)).foregroundStyle(reward.color)
            Text(L.t("اخترها في صفحة حجزك القادم، وسيُطبَّق الخصم مباشرةً.",
                     "Pick it on your next booking form and the discount comes off straight away."))
                .font(.app(14)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            Button(L.t("رائع", "Great")) { dismiss() }.buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .onAppear { withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { appear = true } }
    }
}

/// A level that grows with the points balance. Each level is also a badge on the points page.
private struct RewardLevel {
    let points: Int

    /// The points each level starts at, with its name and icon.
    static let steps = [0, 200, 500, 1000]
    static var titles: [String] {
        [L.t("مستكشف", "Explorer"), L.t("مغامر", "Adventurer"), L.t("ابن الوطن", "Local Hero"), L.t("أسطورة ديرتنا", "Diratna Legend")]
    }
    static let icons = ["figure.walk", "map.fill", "star.fill", "crown.fill"]

    private var index: Int { Self.steps.lastIndex { points >= $0 } ?? 0 }

    var title: String { Self.titles[index] }
    var icon: String { Self.icons[index] }

    /// How far the shown points are between this level and the next (0...1).
    func progress(points shown: Int) -> CGFloat {
        let steps = Self.steps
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

/// About, privacy and contact pages. The terms have their own page, `TermsView`.
struct InfoPageView: View {
    /// Which page to show.
    enum Kind { case about, privacy, contact }
    let kind: Kind

    var body: some View {
        ScrollView {
            if kind == .about {
                aboutPage
            } else {
                Text(text)
                    .font(.app(15))
                    .lineSpacing(6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }
        }
        .background(Theme.bg)
        .navigationTitle(title)
    }

    // MARK: About page

    /// The About page: the logo and tagline, the story, the Bahrain badge, the photo credits and the version.
    private var aboutPage: some View {
        VStack(spacing: 18) {
            VStack(spacing: 10) {
                Image("Logo").resizable().scaledToFit().frame(height: 72)
                    .accessibilityLabel(L.t("ديرتنا", "Diratna"))
                Text(L.t("كل ما يجري في البحرين، في تطبيق واحد", "Everything happening in Bahrain, in one app"))
                    .font(.app(15, .semibold))
                    .foregroundStyle(Theme.tealText)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 10)

            VStack(alignment: .leading, spacing: 12) {
                aboutRow("calendar.badge.checkmark",
                         L.t("فعاليات وأنشطة ودورات وتجمّعات وافتتاحات جديدة — كلها في مكان واحد.",
                             "Events, activities, courses, meetups and new openings — all in one place."))
                Divider().padding(.leading, 46)
                aboutRow("water.waves",
                         L.t("البحرين جزيرة صغيرة مليئة بالحياة: بحر وتراث وأسواق قديمة وفعاليات طوال العام.",
                             "Bahrain is a small island full of life: the sea, heritage, old souqs and events all year round."))
                Divider().padding(.leading, 46)
                aboutRow("ticket.fill",
                         L.t("يساعدك ديرتنا على إيجاد ما يناسبك أنت وعائلتك، وحجزه بسهولة.",
                             "Diratna helps you find what suits you and your family, and book it easily."))
            }
            .card()

            Text(L.t("صُنع في البحرين 🇧🇭", "Made in Bahrain 🇧🇭"))
                .font(.app(14, .bold))
                .foregroundStyle(Theme.goldText)
                .padding(.horizontal, 16).padding(.vertical, 8)
                .background(Theme.gold.opacity(0.15), in: Capsule())

            VStack(alignment: .leading, spacing: 8) {
                Label(L.t("شكراً للمصورين", "Photo credits"), systemImage: "camera.fill")
                    .font(.app(15, .bold))
                    .foregroundStyle(Theme.ink)
                Text(photoCredits)
                    .font(.app(13))
                    .foregroundStyle(Theme.muted)
                    .lineSpacing(4)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()

            Text(versionLine)
                .font(.app(12, .semibold))
                .foregroundStyle(Theme.muted)
                .padding(.bottom, 8)
        }
        .padding(16)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity)
    }

    private func aboutRow(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.app(15, .semibold))
                .foregroundStyle(Theme.tealText)
                .frame(width: 34, height: 34)
                .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .accessibilityHidden(true)
            Text(text)
                .font(.app(14))
                .lineSpacing(4)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var title: String {
        switch kind {
        case .about: L.t("عن التطبيق", "About")
        case .privacy: L.t("سياسة الخصوصية", "Privacy policy")
        case .contact: L.t("تواصل معنا", "Contact us")
        }
    }

    /// The app's version from the bundle, shown at the foot of the About page.
    private var versionLine: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        return L.t("إصدار التطبيق: \(version)", "App version: \(version)")
    }

    /// Credits that the photo licences ask for. The full list with links is in README.md.
    private var photoCredits: String {
        L.t("الصور من Wikimedia Commons:", "Photos from Wikimedia Commons:") + """

        Zairon (CC BY-SA 4.0)
        cassiearmisten (CC BY 2.0)
        Alawadhi3000 (CC BY-SA 3.0)
        Think Heritage / Melanie Münzner (CC BY-SA 1.0)
        Gabby Canonizado (CC BY 2.0)
        Abdulla Al Muhairi (CC BY 2.0)
        Wikiklrsc (CC BY-SA 3.0)
        Ahmed Ali (CC BY 3.0)
        Meshari Alawfi (CC BY 4.0)
        Martin Falbisoner (CC BY-SA 4.0)
        Diego Delso (CC BY-SA 4.0)
        Paolo Gamba (CC BY 2.0)
        Andries Oudshoorn (CC BY-SA 2.0)
        Alhaddadm (CC BY-SA 3.0)
        Geggyboy (CC BY-SA 4.0)
        """ + L.t("\nوبقية الصور من Unsplash وPexels (رخصة مجانية).", "\nOther photos are from Unsplash and Pexels (free licence).")
    }

    private var text: String {
        switch kind {
        case .about:
            "" // The About page is built from views in aboutPage, not from this text.
        case .privacy:
            L.t("نحفظ حسابك وحجوزاتك في Firebase، والصور التي ترفعها في Cloudinary. يظهر اسمك الأول مع تعليقاتك. لا نبيع بياناتك، ونستخدمها فقط لتشغيل التطبيق.",
                "Your account and bookings are stored in Firebase, and photos you upload are stored in Cloudinary. Your first name appears with your reviews. We don't sell your data and only use it to run the app.")
        case .contact:
            L.t("فريق ديرتنا – IT8108 Group 03\nبوليتكنك البحرين، مدينة عيسى\n\nللملاحظات: github.com/7ussaino2005/Diratna/issues",
                "The Diratna team – IT8108 Group 03\nBahrain Polytechnic, Isa Town\n\nFeedback: github.com/7ussaino2005/Diratna/issues")
        }
    }
}
