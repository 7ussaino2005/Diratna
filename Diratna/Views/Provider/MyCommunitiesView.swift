// Diratna – Final polish · The community host's own tab: their meetups and who joined

import SwiftUI

/// F9 for community hosts. Providers keep "My listings"; hosts get this instead: live meetups
/// with joined counts up front, requests still in review below, and the same add flow.
/// Payment for an accepted request stays in "All requests", so nothing is lost.
struct MyCommunitiesView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @State private var viewModel: RequestsViewModel
    @State private var query = ""

    /// The default screen loads the host's own requests; previews pass a filled model.
    init(viewModel: RequestsViewModel? = nil) {
        _viewModel = State(initialValue: viewModel ?? RequestsViewModel())
    }

    private var shown: [ListingRequest] {
        viewModel.requests.filter { request in
            query.isEmpty || request.title.localizedCaseInsensitiveContains(query)
                || request.area.localizedCaseInsensitiveContains(query)
        }
    }
    private var live: [ListingRequest] { shown.filter { $0.status == .approved } }
    private var inReview: [ListingRequest] { shown.filter { $0.status == .pending || $0.status == .priced } }
    private var rejected: [ListingRequest] { shown.filter { $0.status == .rejected } }

    /// The catalog only lists visible items, so an approved request whose item is missing
    /// was hidden by Diratna — but only once the catalog has actually loaded.
    private var catalogReady: Bool { !catalog.items.isEmpty }

    /// Stat tiles always count every request, never just the ones matching the search.
    private var allLive: [ListingRequest] { viewModel.requests.filter { $0.status == .approved } }
    private var liveNowCount: Int {
        catalogReady ? allLive.filter { catalog.item(id: $0.itemID) != nil }.count : allLive.count
    }

    /// Everyone who joined the host's published meetups, from the live catalog.
    private var totalJoined: Int {
        allLive.compactMap { catalog.item(id: $0.itemID)?.joined }.reduce(0, +)
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                if !viewModel.requests.isEmpty {
                    statsHeader
                    if let error = viewModel.errorMessage {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.app(12, .semibold)).foregroundStyle(Theme.dangerText)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.danger.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                if !live.isEmpty {
                    sectionTitle(L.t("تجمعاتك المنشورة", "Your live meetups"))
                    ForEach(live) {
                        CommunityCard(request: $0, item: catalog.item(id: $0.itemID), catalogReady: catalogReady)
                    }
                }
                if !inReview.isEmpty {
                    sectionTitle(L.t("قيد المراجعة", "In review"))
                    ForEach(inReview) { ReviewRow(request: $0) }
                }
                if !rejected.isEmpty {
                    sectionTitle(L.t("مرفوضة", "Rejected"))
                    ForEach(rejected) { ReviewRow(request: $0) }
                }
                if !viewModel.requests.isEmpty && shown.isEmpty {
                    EmptyStateView(icon: "magnifyingglass",
                                   title: L.t("لا نتائج تطابق بحثك", "Nothing matches your search"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 20)
                }
                if !viewModel.requests.isEmpty { allRequestsLink }
            }
            .padding(16)
        }
        .background(Theme.bg)
        .overlay { emptyState }
        .navigationTitle(L.t("مجتمعاتي", "My communities"))
        .toolbar {
            if let user = session.user, user.canAct, user.mayAddListings {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink { SubmitRequestView(type: user.type) } label: {
                        Label(L.t("أضف تجمعاً", "Add meetup"), systemImage: "plus")
                    }
                }
            }
        }
        .onAppear { Task { await reload() } }
        .refreshable { await reload() }
        .searchable(text: $query, prompt: L.t("ابحث في تجمعاتك", "Search your meetups"))
    }

    private func reload() async {
        guard let uid = session.user?.id else { return }
        await viewModel.load(ownerId: uid)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(.app(18, .bold)).foregroundStyle(Theme.ink)
            .padding(.top, 2)
            .accessibilityAddTraits(.isHeader)
    }

    /// Three numbers a host cares about: meetups, live now, and people joined.
    private var statsHeader: some View {
        HStack(spacing: 10) {
            statTile(icon: "person.3.fill", tint: Theme.tealText, back: Theme.tealLight,
                     value: "\(viewModel.requests.count)", title: L.t("التجمعات", "Meetups"))
            statTile(icon: "checkmark.seal.fill", tint: Theme.successText, back: Theme.successText.opacity(0.12),
                     value: "\(liveNowCount)", title: L.t("منشورة الآن", "Live now"))
            statTile(icon: "figure.2.arms.open", tint: Theme.goldText, back: Theme.gold.opacity(0.18),
                     value: "\(totalJoined)", title: L.t("المنضمون", "Joined"))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(L.t("\(L.arabicCount(viewModel.requests.count, one: "تجمع واحد", two: "تجمعان", few: "تجمعات", many: "تجمعاً"))، \(L.arabicCount(liveNowCount, one: "واحد منشور", two: "اثنان منشوران", few: "منشورة", many: "منشوراً"))، \(L.arabicCount(totalJoined, one: "منضم واحد", two: "منضمان", few: "منضمين", many: "منضماً"))",
                                "\(viewModel.requests.count) meetups, \(liveNowCount) live, \(totalJoined) joined"))
    }

    private func statTile(icon: String, tint: Color, back: Color, value: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold)).foregroundStyle(tint)
                .frame(width: 34, height: 34)
                .background(back, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            Text(value).font(.app(21, .heavy)).foregroundStyle(Theme.ink)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.app(11, .semibold)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
    }

    /// Fee payment and admin replies live on the request flow, one tap away.
    private var allRequestsLink: some View {
        NavigationLink { MyRequestsView() } label: {
            HStack(spacing: 10) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(Theme.tealText)
                VStack(alignment: .leading, spacing: 1) {
                    Text(L.t("كل الطلبات والتفاصيل", "All requests and details"))
                        .font(.app(14, .bold)).foregroundStyle(Theme.ink)
                    Text(L.t("الدفع، أسباب الرفض والتعديل", "Payment, rejection reasons and edits"))
                        .font(.app(11)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 6)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.bold)).foregroundStyle(Theme.muted)
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var emptyState: some View {
        if viewModel.requests.isEmpty {
            if viewModel.isLoading {
                ProgressView()
            } else if let error = viewModel.errorMessage {
                // A failed load is not "no meetups yet".
                EmptyStateView(icon: "wifi.exclamationmark",
                               title: L.t("تعذّر تحميل تجمعاتك", "Couldn't load your meetups"),
                               message: error)
                    .padding(24)
            } else {
                VStack(spacing: 14) {
                    EmptyStateView(icon: "person.3",
                                   title: L.t("ما عندك تجمعات بعد", "No meetups yet"),
                                   message: L.t("نظّم أول تجمع لمجتمعك: صباحية، طلعة أو يمعة.",
                                                "Host your community's first meetup: a morning, an outing or a get-together."))
                    if let user = session.user, user.canAct, user.mayAddListings {
                        NavigationLink { SubmitRequestView(type: user.type) } label: {
                            Label(L.t("نظّم أول تجمع", "Host your first meetup"), systemImage: "plus")
                                .frame(maxWidth: 260)
                        }
                        .buttonStyle(GoldButtonStyle())
                    }
                }
                .padding(24)
            }
        }
    }
}

/// A published meetup: photo, who it is for, where it meets, and how full it is.
/// A meetup Diratna hid (after a complaint) is missing from the catalog: the card then
/// says so instead of claiming it is live.
private struct CommunityCard: View {
    let request: ListingRequest
    let item: Item?
    var catalogReady = true

    private var group: String? { request.group.flatMap { MeetupGroup(rawValue: $0)?.title } }
    private var hidden: Bool { item == nil && catalogReady }

    var body: some View {
        if let item {
            NavigationLink(value: item) { card }.buttonStyle(.plain)
        } else {
            card
        }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                if let item {
                    ItemThumb(item: item, corner: 13).frame(width: 56, height: 56)
                } else {
                    Image(systemName: "person.3.fill")
                        .font(.system(size: 18, weight: .semibold)).foregroundStyle(Theme.tealText)
                        .frame(width: 56, height: 56)
                        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(request.title).font(.app(15, .bold)).foregroundStyle(Theme.ink).lineLimit(2)
                    HStack(spacing: 6) {
                        if let group { CategoryTag(text: group, color: Theme.teal) }
                        if hidden {
                            Text(L.t("غير معروض", "Hidden"))
                                .font(.app(10, .heavy)).foregroundStyle(Theme.goldText)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Theme.gold.opacity(0.16), in: Capsule())
                        } else {
                            Text(L.t("منشور", "Live"))
                                .font(.app(10, .heavy)).foregroundStyle(Theme.successText)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Theme.successText.opacity(0.12), in: Capsule())
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            if hidden {
                Text(L.t("أخفت دِرتنا هذا التجمع بعد مراجعة. تفاصيله في «كل الطلبات» تحت.",
                         "Diratna has hidden this meetup after a review. Its details are under “All requests” below."))
                    .font(.app(11)).foregroundStyle(Theme.muted)
            }
            if !request.meetPoint.isEmpty {
                Label(L.line(request.area, request.meetPoint), systemImage: "mappin.and.ellipse")
                    .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
            }
            if let item, item.capacity > 0 {
                VStack(alignment: .leading, spacing: 5) {
                    ProgressView(value: Double(item.joined), total: Double(item.capacity))
                        .tint(Theme.teal)
                    Text(L.t("\(item.joined) من \(item.capacity) \(Self.joinedVerb(item.joined))",
                             "\(item.joined) of \(item.capacity) joined"))
                        .font(.app(11, .semibold)).foregroundStyle(Theme.muted)
                }
            } else if let item, item.joined > 0 {
                Label(L.t("\(item.joined) \(Self.joinedVerb(item.joined))", "\(item.joined) joined"),
                      systemImage: "person.2.fill")
                    .font(.app(11, .semibold)).foregroundStyle(Theme.muted)
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }

    /// The Arabic verb follows the count: one joined, two joined (dual), more joined (plural).
    private static func joinedVerb(_ n: Int) -> String {
        guard L.isArabic else { return "joined" }
        return n == 1 ? "انضم" : n == 2 ? "انضما" : "انضموا"
    }
}

/// A request that is not live: its state in plain words, and the reason when it was rejected.
private struct ReviewRow: View {
    let request: ListingRequest

    private var tint: Color {
        switch request.status {
        case .pending: Theme.goldText
        case .priced: Theme.tealText
        case .rejected: Theme.dangerText
        case .approved: Theme.successText
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                Image(systemName: request.kind.icon)
                    .font(.system(size: 15, weight: .semibold)).foregroundStyle(tint)
                    .frame(width: 44, height: 44)
                    .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(request.title).font(.app(14, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
                    Text(request.status.title).font(.app(11, .semibold)).foregroundStyle(tint)
                }
                Spacer(minLength: 0)
            }
            if request.status == .priced {
                Text(L.t("مقبول — ادفع رسوم النشر من «كل الطلبات» تحت.", "Accepted — pay the listing fee from “All requests” below."))
                    .font(.app(11)).foregroundStyle(Theme.muted)
            }
            if let reason = request.reason, !reason.isEmpty, request.status == .rejected {
                Text(reason).font(.app(11)).foregroundStyle(Theme.muted).lineLimit(3)
            }
        }
        .padding(14)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}
