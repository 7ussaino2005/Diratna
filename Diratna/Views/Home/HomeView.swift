// Diratna – F2 · Home screen

import SwiftUI

/// Home screen: photo header, points, categories, featured carousel and one section per category (F2).
struct HomeView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var heroIndex = 0
    @State private var showPlanner = false
    /// F2: who the outings are for (kids, women, seniors, families). Empty = everything.
    @State private var audience: Set<HomeAudience> = []

    /// Height of the status bar.
    @State private var topInset: CGFloat = 0
    /// True when the header has been scrolled away.
    @State private var scrolled = false

    /// Events and activities that are on right now.
    private var liveCount: Int {
        catalog.items.filter { $0.category != .openings && $0.status?.live == true }.count
    }

    /// The carousel follows the women-only filter too (F2).
    private var heroItems: [Item] { catalog.featured.filter { audience.allows($0) } }

    /// True when a filter is on and nothing matches (F2).
    private var nothingMatches: Bool {
        !audience.isEmpty && !catalog.items.contains { audience.allows($0) && !$0.hasEnded }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HomeHeader(firstName: session.user?.firstName ?? "", points: session.user?.points ?? 0,
                           liveCount: liveCount, topInset: topInset)

                // Categories
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(L.t("الأقسام", "Categories")).font(.app(18, .bold))
                        Spacer()
                    }
                    .padding(.horizontal)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(alignment: .top, spacing: 14) {
                            ForEach(ItemCategory.allCases) { category in
                                NavigationLink(value: category) { CategoryTile(category: category) }
                                    .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal)
                    }
                }

                if !heroItems.isEmpty { hero }

                aiCards

                HostShortcutCard()

                if catalog.items.isEmpty { emptyState }

                if !catalog.items.isEmpty { AudienceFilter(selected: $audience) }

                if nothingMatches { AudienceEmpty() }

                RecommendedRow(filter: audience)

                if audience.isEmpty { SeniorsCorner() }

                section(.openings)
                section(.events)
                section(.activities)
                section(.courses)
                section(.gatherings)
            }
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { topInset = $0 }
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 260 } action: { _, new in
            withAnimation(.easeInOut(duration: 0.2)) { scrolled = new }
        }
        .overlay(alignment: .top) {
            // Keeps the clock readable after the photo has scrolled away.
            Color.clear.frame(height: 0).background(Theme.tealDark).opacity(scrolled ? 1 : 0)
        }
        .onChange(of: audience) { heroIndex = 0 } // The carousel list changed
        .refreshable { await catalog.load() }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showPlanner) { NavigationStack { PlannerView() }.appLayoutDirection() }
    }

    /// Shown while loading, after an error or when Firestore is empty. Only admins can add the demo data.
    private var emptyState: some View {
        VStack(spacing: 12) {
            if catalog.isLoading {
                ProgressView().frame(maxWidth: .infinity, minHeight: 160)
            } else if let error = catalog.errorMessage {
                EmptyStateView(icon: "wifi.exclamationmark", title: L.t("ما قدرنا نحمّل البيانات", "Couldn't load the data"), message: error)
                Button(L.t("حاول مرة ثانية", "Try again")) { Task { await catalog.load() } }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                EmptyStateView(icon: "tray", title: L.t("ما في شي للحين", "Nothing here yet"),
                               message: L.t("ارجع لنا بعدين", "Please check back later"))
                if session.user?.isAdmin == true {
                    Button(L.t("تحميل البيانات التجريبية", "Load demo data")) { Task { await catalog.seedDemoData() } }
                        .buttonStyle(PrimaryButtonStyle())
                }
            }
        }
        .padding(.horizontal)
    }

    // MARK: Featured carousel

    private var hero: some View {
        TabView(selection: $heroIndex) {
            ForEach(Array(heroItems.enumerated()), id: \.element.id) { index, item in
                NavigationLink(value: item) {
                    ZStack(alignment: .bottomLeading) {
                        ItemThumb(item: item, corner: 22)
                        LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.adPlacement == nil ? item.category.title : L.t("إعلان", "Ad"))
                                .font(.app(11, .semibold))
                                .padding(.horizontal, 9).padding(.vertical, 4)
                                .background(.ultraThinMaterial, in: Capsule())
                            Text(item.title).font(.app(21, .bold))
                            Text(item.place).font(.app(12)).opacity(0.9)
                        }
                        .foregroundStyle(.white)
                        .padding(16)
                        .padding(.bottom, 18) // Room for the page dots
                    }
                }
                .buttonStyle(.plain)
                .tag(index)
                .padding(.horizontal)
            }
        }
        .tabViewStyle(.page)
        .frame(height: sizeClass == .regular ? 300 : 200)
        .task {
            // Auto-advance the carousel
            while !Task.isCancelled && !reduceMotion {
                try? await Task.sleep(for: .seconds(4))
                withAnimation { heroIndex = (heroIndex + 1) % max(heroItems.count, 1) }
            }
        }
    }

    // MARK: AI cards

    private var aiCards: some View {
        HStack(spacing: 12) {
            Button { showPlanner = true } label: {
                aiCard(icon: "sparkles", title: L.t("خطط طلعتك", "Plan your outing"),
                       subtitle: L.t("نرتب لك اليوم كامل", "We'll plan your day"), color: Theme.tealDark)
            }
            NavigationLink { LuckyPickView() } label: {
                aiCard(icon: "dice", title: L.t("محتار؟ نختار لك", "Can't decide? We'll pick"),
                       subtitle: L.t("مع السبب", "And tell you why"), color: Color(hex: 0x15282B))
            }
        }
        .buttonStyle(.plain)
        .fixedSize(horizontal: false, vertical: true) // Both cards get the same height
        .padding(.horizontal)
    }

    /// One of the two cards that open the planner and "Pick for me".
    private func aiCard(icon: String, title: String, subtitle: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(Theme.gold)
                .frame(width: 40, height: 40)
                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
            Text(title).font(.app(14, .semibold)).multilineTextAlignment(.leading)
            Text(subtitle).font(.app(11)).opacity(0.75)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, minHeight: 130, maxHeight: .infinity, alignment: .topLeading)
        .padding(14)
        .background(color, in: RoundedRectangle(cornerRadius: 20))
    }

    // MARK: Category sections

    /// A horizontal list of one category.
    @ViewBuilder
    private func section(_ category: ItemCategory) -> some View {
        let items = catalog.items(in: category).filter { !$0.hasEnded && audience.allows($0) }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: category == .openings ? L.t("جديد في ديرتنا", "New on Diratna") : category.title) {
                    ExploreView(category: category)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 12) {
                        ForEach(items) { item in
                            NavigationLink(value: item) { ItemCard(item: item) }
                                .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
}
