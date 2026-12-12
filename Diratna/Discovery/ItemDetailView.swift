// Diratna – F2 · Item page with facts, seats and map

import SwiftUI
import MapKit

/// The same layout for every item: dates, time, price, seats, details and location.
struct ItemDetailView: View {
    let itemID: String

    @Environment(CatalogViewModel.self) private var catalog
    @Environment(SessionViewModel.self) private var session
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var textSize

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
                ItemThumb(item: item, corner: 0)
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

    // MARK: Bottom bar

    /// Price and directions, fixed at the bottom. Booking (F5) adds its button here.
    private func bottomBar(_ item: Item) -> some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                Text(item.category == .gatherings ? L.t("رسوم الباص", "Bus fee") : L.t("السعر", "Price"))
                    .font(.app(11)).foregroundStyle(Theme.muted)
                Text(item.priceText).font(.app(19, .bold)).foregroundStyle(item.category.textColor)
            }
            Button(L.t("افتح في الخريطة", "Open in Maps")) {
                if let url = URL(string: "https://maps.apple.com/?daddr=\(item.latitude),\(item.longitude)") { openURL(url) }
            }
            .buttonStyle(PrimaryButtonStyle(color: item.category.color))
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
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
