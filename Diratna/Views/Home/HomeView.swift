// Diratna – F2 · Home screen

import SwiftUI

/// Home screen: photo header, points, categories, featured carousel and one section per category (F2).
struct HomeView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
                MeetupWeekLink().padding(.horizontal)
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
                EmptyStateView(icon: "wifi.exclamationmark", title: L.t("تعذّر تحميل البيانات", "Couldn't load the data"), message: error)
                Button(L.t("حاول مرة أخرى", "Try again")) { Task { await catalog.load() } }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                EmptyStateView(icon: "tray", title: L.t("لا يوجد شيء هنا بعد", "Nothing here yet"),
                               message: L.t("يُرجى العودة لاحقاً", "Please check back later"))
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

    // MARK: Smart cards

    /// The cards that open the planner and "Pick for me": side by side, or one above the other
    /// at the largest text sizes, so the titles never squeeze.
    private var aiCards: some View {
        let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 12))
                                                         : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Button { showPlanner = true } label: {
                FeatureCard(title: L.t("خطّط نزهتك", "Plan your outing"),
                            subtitle: L.t("نرتّب لك يومك كاملاً", "We'll plan your day"),
                            colors: [Theme.teal, Theme.tealDark]) { PlanRouteArt() }
            }
            NavigationLink { LuckyPickView() } label: {
                FeatureCard(title: L.t("محتار؟ نختار لك", "Can't decide? We'll pick"),
                            subtitle: L.t("مع السبب", "And tell you why"),
                            colors: [Color(hex: 0x1F3B40), Color(hex: 0x15282B)]) { PickDeckArt() }
            }
        }
        .buttonStyle(PressableCardStyle())
        .fixedSize(horizontal: false, vertical: true) // Both cards get the same height
        .padding(.horizontal)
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

// MARK: - Planner and "Pick for me" cards

/// One of the two Home cards: a picture made of real photos on top, then the title, the subtitle and an arrow.
/// The text sits on the darker bottom of the card, so it stays easy to read.
private struct FeatureCard<Art: View>: View {
    let title: String
    let subtitle: String
    /// Top and bottom colour of the card.
    let colors: [Color]
    @ViewBuilder let art: Art

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            art
                .frame(maxWidth: .infinity)
                .frame(height: 88)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            HStack(alignment: .bottom, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.app(15, .bold))
                    Text(subtitle).font(.app(12)).opacity(0.85)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "arrow.forward") // Points the other way in Arabic
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color(hex: 0x0A3E43))
                    .frame(width: 30, height: 30)
                    .background(Theme.gold, in: Circle())
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(.white)
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom),
                    in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        // A faint edge keeps the dark card apart from the dark background in Dark mode.
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(.white.opacity(0.08), lineWidth: 1))
        .compositingGroup() // one shadow around the card, not one for each photo and label
        .shadow(color: .black.opacity(0.14), radius: 8, y: 4)
        .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Planner card: three stops of a day out (a fort, a café, an evening in Muharraq) on a dashed route.
/// The route is the same from both sides, so it also reads well right to left in Arabic.
private struct PlanRouteArt: View {
    private let photos = ["arad_fort", "fereej_cafe", "muharraq_nights"]
    /// The outer photos are smaller, which leaves room to see the route between them.
    private let outerSize: CGFloat = 38
    private let middleSize: CGFloat = 46

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(photos.enumerated()), id: \.offset) { index, name in
                if index > 0 { Spacer(minLength: 4) }
                stop(name, isMiddle: index == 1)
            }
        }
        .padding(.horizontal, 2)
        .frame(maxHeight: .infinity)
        .background { route }
    }

    /// One round photo. The middle one sits higher and carries the destination pin.
    private func stop(_ name: String, isMiddle: Bool) -> some View {
        Image(name).resizable().scaledToFill()
            .frame(width: isMiddle ? middleSize : outerSize, height: isMiddle ? middleSize : outerSize)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.25), radius: 4, y: 2)
            .overlay(alignment: .topTrailing) {
                if isMiddle {
                    Image(systemName: "mappin")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: 0x0A3E43))
                        .frame(width: 20, height: 20)
                        .background(Theme.gold, in: Circle())
                        .padding(.top, -4).padding(.trailing, -4)
                }
            }
            .offset(y: isMiddle ? -14 : 8)
    }

    /// The dashed line under the photos: it starts and ends at the outer photos and peaks at the middle one.
    private var route: some View {
        GeometryReader { proxy in
            let width = proxy.size.width, middle = proxy.size.height / 2
            let edge = 2 + outerSize / 2
            Path { path in
                path.move(to: CGPoint(x: edge, y: middle + 8))
                // A curve's middle point is halfway between its ends and its control point: here 14 points up.
                path.addQuadCurve(to: CGPoint(x: width - edge, y: middle + 8),
                                  control: CGPoint(x: width / 2, y: middle - 36))
            }
            .stroke(.white.opacity(0.7), style: StrokeStyle(lineWidth: 2, lineCap: .round, dash: [3, 4]))
        }
    }
}

/// "Pick for me" card: three photo cards fanned out like a deck, with the dice on the one in front.
private struct PickDeckArt: View {
    var body: some View {
        ZStack {
            card("horse_riding_detail").rotationEffect(.degrees(-13)).offset(x: -36, y: 8)
            card("kids_waterpark").rotationEffect(.degrees(13)).offset(x: 36, y: 8)
            card("food_festival")
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "dice.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(hex: 0x0A3E43))
                        .frame(width: 26, height: 26)
                        .background(Theme.gold, in: Circle())
                        .overlay(Circle().strokeBorder(Color(hex: 0x15282B), lineWidth: 2))
                        .padding(.bottom, -8).padding(.trailing, -8)
                }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func card(_ name: String) -> some View {
        Image(name).resizable().scaledToFill()
            .frame(width: 56, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.3), radius: 5, y: 3)
    }
}

/// The cards shrink a little while pressed, like the app's buttons.
private struct PressableCardStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
