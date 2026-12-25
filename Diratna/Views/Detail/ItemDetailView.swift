// Diratna – Item page with map, summary and reviews

import SwiftUI
import MapKit

/// The same layout for every item: dates, time, price, registration, location,
/// AI review summary and comments.
struct ItemDetailView: View {
    let itemID: String

    @Environment(CatalogViewModel.self) private var catalog
    @Environment(SessionViewModel.self) private var session
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var textSize

    @State private var viewModel = ReviewsViewModel()
    @State private var showBooking = false
    @State private var showReview = false

    private var item: Item? { catalog.item(id: itemID) }

    var body: some View {
        if let item {
            content(item)
        } else {
            EmptyStateView(icon: "exclamationmark.triangle", title: L.t("ما لقينا هالصفحة", "Item not found"))
        }
    }

    /// The whole page for a loaded item.
    private func content(_ item: Item) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Group {
                    if item.imageURLs.count > 1 {
                        ListingPhotoGallery(urls: item.imageURLs, showsCoverTag: false) // F8: all the listing's photos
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
                                Text(L.t("(\(item.reviewCount) تقييم)", "(\(L.plural(item.reviewCount, "review", "reviews")))")).font(.app(12)).foregroundStyle(Theme.muted)
                            }
                        }
                    }

                    infoGrid(item)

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

                    mapCard(item)
                    aiCard
                    reviewsCard(item)
                }
                .padding(.horizontal)
            }
            .padding(.bottom, 100)
        }
        .background(Theme.bg)
        .ignoresSafeArea(edges: .top)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task { await session.toggleSaved(item) }
                } label: {
                    Image(systemName: session.isSaved(item) ? "bookmark.fill" : "bookmark")
                }
                .accessibilityLabel(session.isSaved(item) ? L.t("إزالة من المحفوظات", "Remove from saved") : L.t("حفظ", "Save"))
            }
            ToolbarItem(placement: .primaryAction) {
                ShareLink(item: "\(item.title) – \(item.place)") { Label(L.t("مشاركة", "Share"), systemImage: "square.and.arrow.up") }
            }
        }
        .safeAreaInset(edge: .bottom) { bottomBar(item) }
        .sheet(isPresented: $showBooking) { BookingSheet(item: item) }
        .sheet(isPresented: $showReview) {
            WriteReviewSheet(item: item, viewModel: viewModel)
        }
        .task(id: item.id) { await viewModel.load(item) }
    }

    // MARK: Info grid (date, time, price, ages, registration)

    /// Date, time, price, ages and registration tiles.
    private func infoGrid(_ item: Item) -> some View {
        let dateText: String = {
            if item.category == .gatherings, let next = item.nextMeetupDate {
                return L.t("الجاية \(Fmt.day(next))", "Next: \(Fmt.day(next))")
            }
            if item.category == .openings, let start = item.start { return L.t("افتتح \(Fmt.day(start))", "Opened \(Fmt.day(start))") }
            return Fmt.range(item.start, item.end)
        }()
        // Two columns, or one column when the user chose a very large text size.
        let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: textSize.isAccessibilitySize ? 1 : 2)
        return LazyVGrid(columns: columns, spacing: 10) {
            InfoTile(icon: "calendar", title: item.category == .openings ? L.t("الافتتاح", "Opening") : L.t("التاريخ", "Date"), value: dateText, color: item.category.textColor)
            InfoTile(icon: "clock", title: item.category == .openings ? L.t("ساعات العمل", "Hours") : L.t("الوقت", "Time"), value: item.time, color: item.category.textColor)
            InfoTile(icon: "banknote", title: item.category == .gatherings ? L.t("رسوم الباص", "Bus fee") : L.t("السعر", "Price"), value: item.priceText, color: item.category.textColor)
            InfoTile(icon: "person.2", title: L.t("الأعمار", "Ages"), value: L.line(item.ages, item.audience.title), color: item.category.textColor)
            if let meet = item.meetPoint {
                InfoTile(icon: "bus", title: L.t("نقطة التجمع والباص", "Meeting point & bus"), value: meet, color: item.category.textColor)
            }
            InfoTile(icon: "pencil.and.list.clipboard", title: L.t("التسجيل", "Registration"),
                     value: item.bookable ? L.t("احجز من التطبيق", "Book in the app") : L.t("دخول مباشر", "Walk in"), color: item.category.textColor)
        }
    }

    /// Seats taken and seats left.
    private func seats(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L.t("\(item.joined) مسجّل من \(item.capacity) · باقي \(item.seatsLeft) مقعد",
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
                    Text(item.area).font(.app(12)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Button {
                    let name = item.title.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
                    if let url = URL(string: "https://maps.apple.com/?daddr=\(item.latitude),\(item.longitude)&q=\(name)") { openURL(url) }
                } label: {
                    Label(L.t("الاتجاهات", "Directions"), systemImage: "arrow.triangle.turn.up.right.diamond")
                        .font(.app(13, .semibold))
                }
                .buttonStyle(.bordered)
                .tint(item.category.textColor)
            }
        }
        .card()
    }

    // MARK: AI summary

    private var aiCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles")
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(LinearGradient(colors: [Theme.teal, Color(hex: 0x7B5BC4)], startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: RoundedRectangle(cornerRadius: 9))
                VStack(alignment: .leading) {
                    Text(L.t("ملخص الآراء بالذكاء الاصطناعي", "AI review summary")).font(.app(15, .bold))
                    Text(AISummaryService.isModelAvailable ? "Apple Intelligence" : L.t("ملخص تلقائي", "Automatic summary"))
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
            if viewModel.reviews.isEmpty {
                VStack(spacing: 6) {
                    Image(systemName: "star.bubble").font(.system(size: 30)).foregroundStyle(Theme.gold)
                    Text(L.t("ما في تقييمات للحين", "No reviews yet")).font(.app(14, .semibold))
                    Text(L.t("كون أول واحد يشارك تجربته!", "Be the first to share your experience!"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } else {
                ratingSummary
            }
            if !viewModel.hasReview(by: session.user?.id), session.user?.canAct == false { // F10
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
                Text(L.plural(reviews.count, L.t("تقييم", "review"), L.t("تقييم", "reviews")))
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
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(item.category == .gatherings ? L.t("رسوم الباص", "Bus fee") : L.t("السعر", "Price"))
                        .font(.app(11)).foregroundStyle(Theme.muted)
                    Text(item.priceText).font(.app(19, .bold)).foregroundStyle(item.category.textColor)
                }
                Button {
                    if item.bookable {
                        showBooking = true
                    } else if let url = URL(string: "https://maps.apple.com/?daddr=\(item.latitude),\(item.longitude)") {
                        openURL(url)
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
    private func canOpen(_ item: Item) -> Bool {
        !item.bookable || !(item.isFull || item.hasEnded || session.user?.canAct == false)
    }

    /// Text of the main button.
    private func ctaTitle(_ item: Item) -> String {
        if item.bookable && item.hasEnded { return L.t("انتهى", "Ended") }
        if item.bookable && item.isFull { return L.t("مكتمل", "Full") }
        if item.category == .gatherings { return L.t("سجّل في اليمعة", "Join the meetup") }
        if item.bookable { return item.category == .courses ? L.t("سجّل الحين", "Register now") : L.t("احجز الحين", "Book now") }
        return L.t("افتح في الخريطة", "Open in Maps")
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
