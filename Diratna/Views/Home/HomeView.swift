// Diratna – F2 · Home screen

import SwiftUI

/// Home screen: greeting, points, categories, featured carousel and one section per category (F2).
struct HomeView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var heroIndex = 0
    @State private var showPlanner = false

    private var greeting: String {
        Calendar.current.component(.hour, from: Date()) < 12 ? L.t("صباح الخير", "Good morning") : L.t("مساء الخير", "Good evening")
    }

    private var heroItems: [Item] { catalog.featured }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header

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

                if catalog.items.isEmpty { emptyState }

                section(.openings)
                section(.events)
                section(.activities)
                section(.courses)
                section(.gatherings)
            }
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .safeAreaInset(edge: .top, spacing: 0) {
            // Colours the area behind the status bar like the header.
            Color.clear.frame(height: 0).background(Theme.tealDark)
        }
        .refreshable { await catalog.load() }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showPlanner) { NavigationStack { PlannerView() } }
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

    // MARK: Header with brand, greeting and points

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 10) {
                    Image("LaunchLogo").resizable().scaledToFit().frame(height: 44)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("ديرتنا").font(.app(24, .bold))
                        Text("DIRATNA").font(.app(10, .medium)).tracking(2).foregroundStyle(Theme.gold)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Diratna")
                Spacer()
                NavigationLink {
                    ExploreView(category: nil)
                } label: {
                    Image(systemName: "magnifyingglass")
                        .frame(width: 44, height: 44)
                        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
                }
                .accessibilityLabel(L.t("بحث", "Search"))
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(greeting + L.t("، ", ", ") + (session.user?.firstName ?? "")).font(.app(21, .bold))
                Text(L.t("وين بتروح اليوم؟", "Where to today?")).font(.app(14)).opacity(0.8)
            }
            NavigationLink { RewardsView() } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.t("رصيدك", "Your balance")).font(.app(12)).opacity(0.75)
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            Text("\(session.user?.points ?? 0)").font(.app(30, .heavy))
                            Text(L.t("نقطة", "points")).font(.app(13, .semibold)).foregroundStyle(Theme.gold)
                        }
                        .fixedSize()
                    }
                    Spacer()
                    Label(L.t("المكافآت", "Rewards"), systemImage: "star.fill")
                        .font(.app(13, .semibold))
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .foregroundStyle(Theme.gold)
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
                }
                .padding(16)
                .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 22))
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(.white)
        .padding(.horizontal)
        .padding(.top, 14)
        .padding(.bottom, 22)
        .background(Theme.headerGradient)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: 30, bottomTrailingRadius: 30))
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
        let items = catalog.items(in: category).filter { !$0.hasEnded }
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
