// Diratna – Item page with map, summary and reviews

import SwiftUI
import MapKit

/// The same layout for every item: dates, time, price, registration, location,
/// Review summary and comments.
struct ItemDetailView: View {
    let itemID: String

    @Environment(CatalogViewModel.self) private var catalog
    @Environment(SessionViewModel.self) private var session
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var textSize

    @State private var viewModel = ReviewsViewModel()
    @State private var showBooking = false
    @State private var showReview = false
    @State private var showComplaint = false

    private var item: Item? { catalog.item(id: itemID) }

    /// Final polish: organizers explore like everyone else, so saving, booking and reviews are
    /// open to every account — except on the organizer's own listing, which they run, not rate.
    private func ownsItem(_ item: Item) -> Bool {
        item.ownerId != nil && item.ownerId == session.user?.id
    }

    /// Anyone signed in can report an activity, except its own organizer. The admin can too,
    /// so the whole flow can be shown from one account.
    private func mayComplain(_ item: Item) -> Bool {
        guard let user = session.user else { return false }
        return item.ownerId != user.id
    }

    var body: some View {
        if let item {
            content(item)
        } else {
            EmptyStateView(icon: "exclamationmark.triangle", title: L.t("لم يتم العثور على هذه الصفحة", "Item not found"))
        }
    }

    /// The whole page for a loaded item.
    private func content(_ item: Item) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Group {
                    if item.imageURLs.count > 1 {
                        ListingPhotoGallery(urls: item.imageURLs, showsCoverTag: false) // F8: all the listing's photos
                    } else if bundledGallery(item).count > 1 {
                        BundledPhotoGallery(names: bundledGallery(item)) // seed courses with several bundled photos
                    } else {
                        ItemThumb(item: item, corner: 0)
                    }
                }
                .frame(height: 260)
                .overlay(alignment: .bottomLeading) {
                    HStack(spacing: 6) {
                        CategoryTag(text: item.group ?? item.category.title, color: item.category.color)
                        if let status = item.status { StatusBadge(text: status.text, live: status.live).background(Theme.card, in: Capsule()) }
                        if item.isSample { CategoryTag(text: L.t("تجريبي", "Sample"), color: .gray) }
                    }
                    .padding()
                }

                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.title).font(.app(26, .bold))
                        Label(item.place, systemImage: "mappin.and.ellipse").font(.app(13)).foregroundStyle(Theme.muted)
                        if item.rating > 0 {
                            HStack(spacing: 6) {
                                StarsView(rating: item.rating)
                                Text(String(format: "%.1f", item.rating)).font(.app(13, .bold))
                                Text(L.t("(\(L.arabicCount(item.reviewCount, one: "تقييم واحد", two: "تقييمان", few: "تقييمات", many: "تقييماً")))",
                                         "(\(L.plural(item.reviewCount, "review", "reviews")))")).font(.app(12)).foregroundStyle(Theme.muted)
                            }
                        }
                        if item.level != nil || item.certificate {
                            HStack(spacing: 6) {
                                if let level = item.level { CategoryTag(text: level, color: Theme.teal) }
                                if item.certificate {
                                    Label(L.t("الشهادة مضمّنة", "Certificate included"), systemImage: "checkmark.seal.fill")
                                        .font(.app(11, .bold))
                                        .foregroundStyle(Theme.goldText)
                                        .padding(.horizontal, 10).padding(.vertical, 5)
                                        .background(Theme.gold.opacity(0.15), in: Capsule())
                                }
                            }
                            .padding(.top, 2)
                        }
                    }

                    infoGrid(item)

                    // Sprint 4: where to park, for the places that have it written down.
                    if let parking = item.parkingNote {
                        Label {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(L.t("المواقف", "Parking")).font(.app(15, .bold))
                                Text(parking).font(.app(13)).foregroundStyle(Theme.ink.opacity(0.85))
                                    .fixedSize(horizontal: false, vertical: true)
                                // Final polish: private parking is booked ahead on the official site.
                                if let parkingURL = item.parkingURL {
                                    Link(destination: parkingURL) {
                                        Label(L.t("احجز موقف خاص من الموقع الرسمي", "Book private parking on the official site"),
                                              systemImage: "arrow.up.right.square")
                                            .font(.app(13, .semibold))
                                            .foregroundStyle(Theme.tealText)
                                    }
                                    .padding(.top, 2)
                                }
                            }
                        } icon: {
                            Image(systemName: "car.fill").foregroundStyle(item.category.textColor)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                    }

                    if let offer = item.offer {
                        Label(offer, systemImage: "gift").font(.app(13)).padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.gold.opacity(0.15), in: RoundedRectangle(cornerRadius: 14))
                    }

                    if item.hasSeatLimit { seats(item) }

                    VStack(alignment: .leading, spacing: 8) {
                        Text(L.t("التفاصيل", "About")).font(.app(17, .bold))
                        Text(item.about).font(.app(14)).foregroundStyle(Theme.ink.opacity(0.85)).lineSpacing(5)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()

                    if !item.includes.isEmpty { includesCard(item) }
                    if !item.requirements.isEmpty { requirementsCard(item) }
                    if let organizer = item.organizer { OrganizerCard(item: item, name: organizer) }
                    mapCard(item)
                    aiCard
                    reviewsCard(item)
                    if mayComplain(item) { complaintRow }
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 100)
        }
        .background(Theme.bg)
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Final polish: everyone saves listings — except their own, like booking and reviews.
            if !ownsItem(item) {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await session.toggleSaved(item) }
                    } label: {
                        Image(systemName: session.isSaved(item) ? "bookmark.fill" : "bookmark")
                    }
                    .accessibilityLabel(session.isSaved(item) ? L.t("إزالة من المحفوظات", "Remove from saved") : L.t("حفظ", "Save"))
                }
            }
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: "\(item.title) – \(item.place)") { Label(L.t("مشاركة", "Share"), systemImage: "square.and.arrow.up") }
            }
        }
        .sheet(isPresented: $showComplaint) { ActivityComplaintSheet(item: item) }
        .safeAreaInset(edge: .bottom) { bottomBar(item) }
        .sheet(isPresented: $showBooking) { BookingSheet(item: item).appLayoutDirection() }
        .sheet(isPresented: $showReview) {
            WriteReviewSheet(item: item, viewModel: viewModel).appLayoutDirection()
        }
        .task(id: item.id) { await viewModel.load(item) }
    }

    // MARK: Complaint

    /// The last thing on the page: a quiet card that opens the report form, which sends the
    /// report to the admin with this activity's name.
    private var complaintRow: some View {
        Button {
            showComplaint = true
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "flag")
                    .font(.app(16))
                    .foregroundStyle(Theme.muted)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.t("الإبلاغ عن هذا النشاط", "Report this activity"))
                        .font(.app(15, .semibold))
                        .foregroundStyle(Theme.ink)
                    Text(L.t("في شي غلط؟ بلّغنا، بلاغك سرّي.", "Something wrong? Let us know, your report is confidential."))
                        .font(.app(12))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.forward")
                    .font(.app(13, .semibold))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .card()
            .contentShape(Rectangle()) // the whole card can be tapped, its padding too
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L.t("الإبلاغ عن هذا النشاط", "Report this activity"))
        .accessibilityHint(L.t("بلاغك سري، ويرد عليك المشرف في الشكاوى والمقترحات", "Your report is confidential; the admin replies in Complaints and suggestions"))
    }

    // MARK: Info grid (date, time, price, ages, registration)

    /// Date, time, price, ages and registration tiles.
    private func infoGrid(_ item: Item) -> some View {
        let dateText: String = {
            if item.category == .gatherings, let next = item.nextMeetupDate {
                return L.t("الموعد القادم: \(Fmt.day(next))", "Next: \(Fmt.day(next))")
            }
            if item.category == .openings, let start = item.start { return L.t("افتُتح في \(Fmt.day(start))", "Opened \(Fmt.day(start))") }
            return Fmt.range(item.start, item.end)
        }()
        // Two columns, or one column when the user chose a very large text size.
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: textSize.isAccessibilitySize ? 1 : 2)
        return LazyVGrid(columns: columns, spacing: 10) {
            InfoTile(icon: "calendar", title: item.category == .openings ? L.t("الافتتاح", "Opening") : L.t("التاريخ", "Date"), value: dateText, color: item.category.textColor)
            InfoTile(icon: "clock", title: item.category == .openings ? L.t("ساعات العمل", "Hours") : L.t("الوقت", "Time"), value: item.time, color: item.category.textColor)
            InfoTile(icon: "banknote", title: item.category == .gatherings ? L.t("رسوم الحافلة", "Bus fee") : L.t("السعر", "Price"), value: item.priceText, color: item.category.textColor)
            InfoTile(icon: "person.2", title: L.t("الأعمار", "Ages"), value: L.line(item.ages, item.audience.title), color: item.category.textColor)
            if item.hasPrivateParking {
                // Sprint 4: private parking, added while booking.
                InfoTile(icon: "parkingsign.circle", title: L.t("موقف خاص", "Private parking"),
                         value: L.t("\(Fmt.price(item.parkingPrice)) · يمكنك إضافته عند الحجز", "\(Fmt.price(item.parkingPrice)) · add it while booking"),
                         color: item.category.textColor)
            }
            if let meet = item.meetPoint {
                InfoTile(icon: "bus", title: L.t("نقطة التجمع والحافلة", "Meeting point & bus"), value: meet, color: item.category.textColor)
            }
            InfoTile(icon: "pencil.and.list.clipboard", title: L.t("التسجيل", "Registration"),
                     value: item.bookable ? L.t("احجز من التطبيق", "Book in the app") : L.t("دخول مباشر", "Walk in"), color: item.category.textColor)
        }
    }

    /// Seats taken and seats left.
    private func seats(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L.t("\(item.joined) مسجّل من \(item.capacity) · المقاعد المتبقية: \(item.seatsLeft)",
                     "\(item.joined) of \(item.capacity) registered · \(L.plural(item.seatsLeft, "seat", "seats")) left"))
                .font(.app(14, .semibold))
            ProgressView(value: Double(item.joined), total: Double(max(item.capacity, 1)))
                .tint(item.seatsLeft <= 5 ? .orange : Theme.success)
                .accessibilityHidden(true)
        }
        .card()
    }

    // MARK: Map

    /// Map preview with a Directions button.
    /// Bundled gallery photos that really exist in the asset catalog.
    private func bundledGallery(_ item: Item) -> [String] {
        item.photoNames.filter { AppAsset.exists($0) }
    }

    /// What a course includes, with a check for every line.
    private func includesCard(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L.t("ماذا تشمل الدورة؟", "What's included")).font(.app(17, .bold))
            VStack(alignment: .leading, spacing: 8) {
                ForEach(item.includes, id: \.self) { line in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.app(14, .semibold)).foregroundStyle(Theme.successText)
                            .accessibilityHidden(true)
                        Text(line).font(.app(14)).foregroundStyle(Theme.ink.opacity(0.9))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }

    /// Entry requirements for a course.
    private func requirementsCard(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(L.t("الشروط", "Requirements")).font(.app(17, .bold))
            VStack(alignment: .leading, spacing: 8) {
                ForEach(item.requirements, id: \.self) { line in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .font(.app(14, .semibold)).foregroundStyle(Theme.tealText)
                            .accessibilityHidden(true)
                        Text(line).font(.app(14)).foregroundStyle(Theme.ink.opacity(0.9))
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }

    private func mapCard(_ item: Item) -> some View {
        let coordinate = CLLocationCoordinate2D(latitude: item.latitude, longitude: item.longitude)
        return VStack(alignment: .leading, spacing: 10) {
            Text(L.t("الموقع", "Location")).font(.app(17, .bold))
            Map(initialPosition: .region(MKCoordinateRegion(center: coordinate, span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)))) {
                Marker(item.title, coordinate: coordinate).tint(item.category.color)
            }
            .frame(height: 170)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .allowsHitTesting(false)
            HStack {
                VStack(alignment: .leading) {
                    Text(item.place).font(.app(14, .semibold))
                    // Sprint 4: the place falls back to the area, so the area is not written twice.
                    if item.area != item.place {
                        Text(item.area).font(.app(12)).foregroundStyle(Theme.muted)
                    }
                }
                Spacer()
                Button {
                    // Sprint 4: directions open in Google Maps (the organizer's own map link when there is one).
                    if let url = item.googleMapsURL(directions: true) { openURL(url) }
                } label: {
                    Label(L.t("افتح الخريطة", "Open the map"), systemImage: "arrow.triangle.turn.up.right.diamond")
                        .font(.app(13, .semibold))
                }
                .buttonStyle(.bordered)
                .tint(item.category.textColor)
            }
        }
        .card()
    }

    // MARK: Review summary

    private var aiCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "text.quote")
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Theme.teal, in: RoundedRectangle(cornerRadius: 9))
                VStack(alignment: .leading) {
                    Text(L.t("خلاصة التقييمات", "Review highlights")).font(.app(15, .bold))
                    Text(L.t("من تقييمات الزوّار", "From visitors' reviews"))
                        .font(.app(11)).foregroundStyle(Theme.muted)
                }
            }
            if let summary = viewModel.summary {
                Text(summary).font(.app(14)).lineSpacing(4)
            } else {
                ProgressView().frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 18))
    }

    // MARK: Reviews

    /// List of reviews and the "Write a review" button.
    private func reviewsCard(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L.t("التعليقات والتقييمات", "Ratings & reviews")).font(.app(17, .bold))
            if viewModel.reviews.isEmpty && viewModel.loadFailed {
                // A failed read is not "no reviews yet".
                VStack(spacing: 6) {
                    Image(systemName: "wifi.exclamationmark").font(.system(size: 30)).foregroundStyle(Theme.muted)
                    Text(L.t("تعذّر تحميل التقييمات", "Couldn't load the reviews")).font(.app(14, .semibold))
                    Text(L.t("تحقق من اتصالك وحاول مرة أخرى.", "Check your connection and try again."))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } else if viewModel.reviews.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "star.bubble").font(.system(size: 30)).foregroundStyle(Theme.gold)
                    Text(L.t("لا توجد تقييمات بعد", "No reviews yet")).font(.app(14, .semibold))
                    Text(L.t("كن أول من يشارك تجربته!", "Be the first to share your experience!"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } else {
                ratingSummary
            }
            if ownsItem(item) {
                EmptyView() // the organizer reads the reviews of their own listing, but doesn't write one
            } else if !viewModel.hasReview(by: session.user?.id), session.user?.canAct == false { // F10
                RestrictedNotice(text: L.t("حسابك مقيّد، فكتابة التقييم موقوفة", "Your account is restricted, so you can't write a review"))
            } else if !viewModel.hasReview(by: session.user?.id) {
                Button { showReview = true } label: {
                    Label(L.t("اكتب رأيك", "Write a review"), systemImage: "square.and.pencil")
                        .font(.app(14, .semibold))
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .foregroundStyle(Theme.tealText)
                }
                .buttonStyle(.plain)
            }
            ForEach(viewModel.reviews) { review in
                reviewRow(review, color: item.category.color)
            }
        }
        .card()
    }

    /// Big average score on one side, and a bar for each number of stars on the other.
    private var ratingSummary: some View {
        let reviews = viewModel.reviews
        let average = Double(reviews.map(\.rating).reduce(0, +)) / Double(max(reviews.count, 1))
        return HStack(spacing: 18) {
            VStack(spacing: 4) {
                Text(String(format: "%.1f", average)).font(.app(40, .bold))
                StarsView(rating: average, size: 12)
                Text(L.t(L.arabicCount(reviews.count, one: "تقييم واحد", two: "تقييمان", few: "تقييمات", many: "تقييماً"),
                         L.plural(reviews.count, "review", "reviews")))
                    .font(.app(11)).foregroundStyle(Theme.muted)
            }
            .frame(minWidth: 90)
            VStack(spacing: 5) {
                ForEach((1...5).reversed(), id: \.self) { star in
                    let count = reviews.filter { $0.rating == star }.count
                    HStack(spacing: 8) {
                        Text("\(star)").font(.app(11, .semibold)).foregroundStyle(Theme.muted).frame(width: 10)
                        GeometryReader { geo in
                            Capsule().fill(Theme.line)
                                .overlay(alignment: .leading) {
                                    Capsule().fill(Theme.gold)
                                        .frame(width: geo.size.width * CGFloat(count) / CGFloat(max(reviews.count, 1)))
                                }
                        }
                        .frame(height: 7)
                    }
                }
            }
        }
        .padding(14)
        .background(Theme.bg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.t("المعدل \(String(format: "%.1f", average)) من 5", "Average \(String(format: "%.1f", average)) out of 5"))
    }

    /// One review as a small card: initial, name, stars, time and the comment.
    private func reviewRow(_ review: Review, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Text(String(review.userName.prefix(1)))
                    .font(.app(15, .bold)).foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(color.gradient, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(review.userName).font(.app(14, .semibold))
                    Text(Fmt.relative(review.createdAt)).font(.app(11)).foregroundStyle(Theme.muted)
                }
                Spacer()
                HStack(spacing: 3) {
                    Image(systemName: "star.fill").font(.system(size: 11))
                    Text("\(review.rating)").font(.app(12, .bold))
                }
                .padding(.horizontal, 9).padding(.vertical, 4)
                .background(Theme.gold.opacity(0.18), in: Capsule())
                .foregroundStyle(Theme.goldText)
            }
            Text(review.text).font(.app(14)).foregroundStyle(Theme.ink.opacity(0.85))
        }
        .padding(12)
        .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    // MARK: Bottom bar

    /// Price and the main button, fixed at the bottom.
    private func bottomBar(_ item: Item) -> some View {
        VStack(spacing: 8) {
            if item.bookable, session.user?.canAct == false { // F10
                RestrictedNotice(text: L.t("حسابك مقيّد، فالحجز موقوف", "Your account is restricted, so booking is switched off"))
            }
            if item.bookable, ownsItem(item) {
                Text(L.t("هذا إعلانك، فلا يُحجز أو يُقيّم من حسابك.", "This is your listing, so it can't be booked or reviewed from your account."))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(item.category == .gatherings ? L.t("رسوم الحافلة", "Bus fee") : L.t("السعر", "Price"))
                        .font(.app(11)).foregroundStyle(Theme.muted)
                    Text(item.priceText).font(.app(19, .bold)).foregroundStyle(item.category.textColor)
                }
                Button {
                    if item.bookable {
                        showBooking = true
                    } else if let url = item.googleMapsURL(directions: false) {
                        openURL(url) // Sprint 4: the place in Google Maps
                    }
                } label: {
                    Text(ctaTitle(item))
                }
                .buttonStyle(PrimaryButtonStyle(color: item.category.color, enabled: canOpen(item)))
                .disabled(!canOpen(item))
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }

    /// Full or finished items cannot be booked, and a restricted account cannot book at all (F10).
    /// Final polish: an organizer books like anyone else, just not their own listing.
    private func canOpen(_ item: Item) -> Bool {
        !item.bookable || !(item.isFull || item.hasEnded || session.user?.canAct == false || ownsItem(item))
    }

    /// Text of the main button.
    private func ctaTitle(_ item: Item) -> String {
        if item.bookable && ownsItem(item) { return L.t("إعلانك", "Your listing") }
        if item.bookable && item.hasEnded { return L.t("غير متاح للحجز", "Not open for booking") }
        if item.bookable && item.isFull { return L.t("مكتمل", "Full") }
        if item.category == .gatherings { return L.t("سجّل في التجمّع", "Join the meetup") }
        if item.bookable { return item.category == .courses ? L.t("سجّل الآن", "Register now") : L.t("احجز الآن", "Book now") }
        return L.t("افتح في خرائط Google", "Open in Google Maps")
    }
}

/// One fact about an item, such as its date or price.
struct InfoTile: View {
    let icon: String
    let title: String
    let value: String
    let color: Color

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(color)
                .frame(width: 34, height: 34)
                .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(11)).foregroundStyle(Theme.muted)
                Text(value).font(.app(13, .semibold)).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .frame(maxWidth: .infinity, minHeight: 70, maxHeight: .infinity, alignment: .topLeading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line))
        .accessibilityElement(children: .combine)
    }
}

/// Sprint 4: who runs the listing (activity provider or community host), and a link to their
/// Instagram account when they have one.
private struct OrganizerCard: View {
    let item: Item
    let name: String

    private var isHost: Bool { item.category == .gatherings }
    /// The organizer tile and the Instagram logo share one column, so both texts start on the same line.
    private let iconColumn: CGFloat = 44

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: isHost ? "person.2.fill" : "building.2.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: iconColumn, height: iconColumn)
                    .background(item.category.color, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(isHost ? L.t("المستضيف", "Hosted by") : L.t("الجهة المنظِّمة", "Organized by"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                    Text(name).font(.app(16, .bold)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .accessibilityElement(children: .combine)

            if let handle = item.instagramHandle {
                Rectangle()
                    .fill(Theme.line)
                    .frame(height: 1)
                    .padding(.leading, iconColumn + 12)
                    .padding(.vertical, 12)
                if let url = item.instagramURL {
                    Link(destination: url) { instagramRow(handle, opens: true) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.t("حساب إنستغرام: \(handle)", "Instagram account: \(handle)"))
                        .accessibilityHint(L.t("يفتح الحساب في إنستغرام", "Opens it in Instagram"))
                } else { // a made-up demo account: shown, never opened
                    instagramRow(handle, opens: false)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(L.t("حساب إنستغرام: \(handle)", "Instagram account: \(handle)"))
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func instagramRow(_ handle: String, opens: Bool) -> some View {
        HStack(spacing: 12) {
            InstagramLogo(size: 34)
                .frame(width: iconColumn)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: "\u{2066}@\(handle)\u{2069}") // stays left to right inside Arabic text
                    .font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                    .lineLimit(1)
                Text(L.t("إنستغرام", "Instagram"))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 8)
            if opens {
                Image(systemName: "arrow.up.forward")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.ink.opacity(0.7))
                    .frame(width: 30, height: 30)
                    .background(Theme.bg, in: Circle())
            }
        }
        .contentShape(Rectangle())
    }
}

/// The Instagram logo: the white glyph on Instagram's gradient, drawn with shapes in the proportions
/// of the official icon, so it stays sharp at every size. Used only to link to an Instagram account.
struct InstagramLogo: View {
    let size: CGFloat

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: size * 0.2237, style: .continuous)
        let line = size * 0.0655
        tile
            // Yellow from the bottom left, through orange and pink, to magenta at the top right…
            .fill(RadialGradient(stops: [
                .init(color: Color(hex: 0xFFDD55), location: 0),
                .init(color: Color(hex: 0xFFDD55), location: 0.1),
                .init(color: Color(hex: 0xFF543E), location: 0.5),
                .init(color: Color(hex: 0xC837AB), location: 1)
            ], center: UnitPoint(x: 0.26, y: 1.06), startRadius: 0, endRadius: size * 0.94))
            // …with the blue-purple glow along the top left.
            .overlay {
                EllipticalGradient(stops: [
                    .init(color: Color(hex: 0x3771C8), location: 0),
                    .init(color: Color(hex: 0x3771C8), location: 0.128),
                    .init(color: Color(hex: 0x4F39E4).opacity(0.5), location: 0.564),
                    .init(color: Color(hex: 0x6600FF).opacity(0), location: 1)
                ], center: .center, startRadiusFraction: 0, endRadiusFraction: 0.5)
                .frame(width: size * 3.6, height: size * 0.87)
                .rotationEffect(.degrees(-11.3))
                .offset(x: size * -0.665, y: size * -0.429)
            }
            .overlay { // the camera body
                RoundedRectangle(cornerRadius: size * 0.212, style: .circular)
                    .strokeBorder(.white, lineWidth: line)
                    .frame(width: size * 0.727, height: size * 0.727)
            }
            .overlay { // the lens
                Circle()
                    .strokeBorder(.white, lineWidth: line)
                    .frame(width: size * 0.3735, height: size * 0.3735)
            }
            .overlay { // the flash
                Circle()
                    .fill(.white)
                    .frame(width: size * 0.0873, height: size * 0.0873)
                    .offset(x: size * 0.194, y: size * -0.194)
            }
            .clipShape(tile)
            .frame(width: size, height: size)
            .environment(\.layoutDirection, .leftToRight) // a logo is never mirrored
            .accessibilityHidden(true)
    }
}

/// A swipeable gallery of photos bundled with the app (seed courses with several photos).
private struct BundledPhotoGallery: View {
    let names: [String]
    @State private var page = 0

    var body: some View {
        TabView(selection: $page) {
            ForEach(Array(names.enumerated()), id: \.offset) { index, name in
                Color.clear
                    .overlay { Image(name).resizable().scaledToFill() }
                    .clipped()
                    .tag(index)
                    .accessibilityLabel(L.t("صورة \(index + 1) من \(names.count)",
                                            "Photo \(index + 1) of \(names.count)"))
            }
        }
        .tabViewStyle(.page)
        .indexViewStyle(.page(backgroundDisplayMode: .always))
    }
}
