// Diratna – F9 · Activity provider dashboard (Sprint 3)

import SwiftUI

/// One place for a provider or host to see their listings:
/// what is live (with booked seats and rating), what is under review and what needs fixing.
struct ProviderDashboardView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @State private var viewModel = RequestsViewModel()

    // MARK: Data

    /// Approved requests paired with the item they published (if it is still in the catalog).
    private var live: [(request: ListingRequest, item: Item)] {
        viewModel.requests.filter { $0.status == .approved }
            .compactMap { request in catalog.item(id: request.itemID).map { (request, $0) } }
    }
    private var pending: [ListingRequest] { viewModel.requests.filter { $0.status == .pending } }
    private var rejected: [ListingRequest] { viewModel.requests.filter { $0.status == .rejected } }

    private var seatsBooked: Int { live.reduce(0) { $0 + $1.item.joined } }

    /// Average rating of the rated listings, or nil if none has a rating yet.
    private var averageRating: Double? {
        let rated = live.map(\.item).filter { $0.reviewCount > 0 }
        guard !rated.isEmpty else { return nil }
        return rated.reduce(0) { $0 + $1.rating } / Double(rated.count)
    }

    // MARK: Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                tiles

                if !live.isEmpty {
                    section(L.t("منشورة في التطبيق", "Live in the app"), icon: "dot.radiowaves.left.and.right") {
                        ForEach(live, id: \.request.id) { entry in
                            NavigationLink(value: entry.item) { LiveListingCard(item: entry.item) }
                                .buttonStyle(.plain)
                        }
                    }
                }

                if !rejected.isEmpty {
                    section(L.t("تحتاج تعديل", "Needs fixing"), icon: "exclamationmark.triangle.fill") {
                        ForEach(rejected) { request in
                            VStack(alignment: .leading, spacing: 10) {
                                RequestRow(request: request)
                                if let type = session.user?.type, type.requestKinds.contains(request.kind) {
                                    NavigationLink { SubmitRequestView(type: type, editing: request) } label: {
                                        Label(L.t("عدّل وأرسل مرة ثانية", "Fix and resubmit"), systemImage: "pencil")
                                            .font(.app(14, .semibold))
                                            .frame(maxWidth: .infinity, minHeight: 44)
                                            .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 12))
                                            .foregroundStyle(Theme.tealText)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .cardStyle()
                        }
                    }
                }

                if !pending.isEmpty {
                    section(L.t("قيد المراجعة", "Under review"), icon: "hourglass") {
                        ForEach(pending) { RequestRow(request: $0).cardStyle() }
                    }
                }

                if viewModel.requests.isEmpty && !viewModel.isLoading {
                    EmptyStateView(icon: viewModel.errorMessage == nil ? "tray" : "wifi.exclamationmark",
                                   title: viewModel.errorMessage == nil ? L.t("ما عندك نشاطات للحين", "No listings yet")
                                                                        : L.t("ما قدرنا نحمّل نشاطاتك", "Couldn't load your listings"),
                                   message: viewModel.errorMessage ?? L.t("أضف أول نشاط لك وفريق ديرتنا يراجعه",
                                                                          "Add your first listing and the Diratna team will review it"))
                }
            }
            .padding(.bottom, 28)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("نشاطاتي", "My listings"))
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { Task { await reload() } } // also runs when coming back from the form
        .refreshable {
            await catalog.load()
            await reload()
        }
    }

    // MARK: Header

    /// Teal card with a greeting and the main "add" button.
    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: session.user?.type.icon ?? "storefront")
                    .font(.title3)
                    .foregroundStyle(Theme.gold)
                    .frame(width: 46, height: 46)
                    .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.t("أهلاً \(session.user?.firstName ?? "")", "Hello, \(session.user?.firstName ?? "")"))
                        .font(.app(20, .bold))
                    Text(L.t("هذي نشاطاتك في ديرتنا", "Here's how your listings are doing"))
                        .font(.app(13)).opacity(0.85)
                }
            }
            if let type = session.user?.type {
                NavigationLink { SubmitRequestView(type: type) } label: {
                    Label(type == .host ? L.t("أضف تجمع جديد", "Add a new meetup") : L.t("أضف نشاط جديد", "Add a new listing"),
                          systemImage: "plus.circle.fill")
                        .font(.app(15, .semibold))
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(.white, in: Capsule())
                        .foregroundStyle(Theme.tealDark)
                }
                .buttonStyle(.plain)
            }
        }
        .foregroundStyle(.white)
        .padding(18)
        .background {
            ZStack(alignment: .bottom) {
                Theme.headerGradient
                WaveShape(start: 0.55, end: 0.3).fill(.white.opacity(0.08)).frame(height: 70)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24))
        }
        .padding(.horizontal)
        .padding(.top, 8)
    }

    // MARK: Summary tiles

    private var tiles: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                tile("checkmark.seal.fill", "\(live.count)", L.t("منشورة", "Live"), Theme.successText)
                tile("hourglass", "\(pending.count)", L.t("قيد المراجعة", "Under review"), Theme.goldText)
            }
            GridRow {
                tile("person.2.fill", "\(seatsBooked)", L.t("مقاعد محجوزة", "Seats booked"), Theme.tealText)
                tile("star.fill", averageRating.map { String(format: "%.1f", $0) } ?? "–",
                     L.t("متوسط التقييم", "Average rating"), Theme.goldText)
            }
        }
        .padding(.horizontal)
    }

    private func tile(_ icon: String, _ value: String, _ label: String, _ color: Color) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.14), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(value).font(.app(22, .bold)).foregroundStyle(Theme.ink)
                Text(label).font(.app(11)).foregroundStyle(Theme.muted).lineLimit(1).minimumScaleFactor(0.8)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Theme.line, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    // MARK: Sections

    private func section<Content: View>(_ title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.app(17, .bold)).foregroundStyle(Theme.ink)
            content()
        }
        .padding(.horizontal)
    }

    private func reload() async {
        guard let uid = session.user?.id else { return }
        await viewModel.load(ownerId: uid)
    }
}

// MARK: - Parts

/// A live listing: photo, title, place, seats taken and rating.
private struct LiveListingCard: View {
    let item: Item

    var body: some View {
        HStack(spacing: 14) {
            ItemThumb(item: item, corner: 14)
                .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .top) {
                    Text(item.title).font(.app(15, .semibold)).foregroundStyle(Theme.ink).lineLimit(2)
                    Spacer(minLength: 6)
                    Text(item.hasEnded ? L.t("انتهى", "Ended") : item.isFull ? L.t("مكتمل", "Full") : L.t("منشور", "Live"))
                        .font(.app(10, .bold))
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .foregroundStyle(item.hasEnded ? Theme.muted : item.isFull ? Theme.dangerText : Theme.successText)
                        .background((item.hasEnded ? Theme.muted : item.isFull ? Theme.danger : Theme.success).opacity(0.12), in: Capsule())
                }
                Label(item.place, systemImage: "mappin").font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
                if item.hasSeatLimit {
                    ProgressView(value: Double(item.joined), total: Double(max(item.capacity, 1)))
                        .tint(item.isFull ? Theme.danger : Theme.teal)
                    Text(L.t("\(item.joined) من \(item.capacity) مقعد محجوز", "\(item.joined) of \(item.capacity) seats booked"))
                        .font(.app(11)).foregroundStyle(Theme.muted)
                }
                HStack(spacing: 4) {
                    Image(systemName: "star.fill").foregroundStyle(Theme.gold)
                    Text(item.reviewCount > 0
                         ? L.line(String(format: "%.1f", item.rating), L.t("\(item.reviewCount) تقييم", L.plural(item.reviewCount, "review", "reviews")))
                         : L.t("ما في تقييمات للحين", "No reviews yet"))
                }
                .font(.app(11)).foregroundStyle(Theme.muted)
            }
        }
        .cardStyle()
    }
}

private extension View {
    /// White rounded card with a thin border, as on Home.
    func cardStyle() -> some View {
        padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
            .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
    }
}
