// Diratna – F1, F2 · Extra Home sections (Sprint 3)

import SwiftUI

// MARK: F1 · Shortcut for providers and hosts

/// Activity Providers and Community Hosts get a quick way to add a listing. Explorers don't see it.
struct HostShortcutCard: View {
    @Environment(SessionViewModel.self) private var session

    var body: some View {
        if let type = session.user?.type, type == .provider || type == .host {
            // Final polish: through the gate, so an unverified organizer reads why
            // instead of a form that can never send.
            NavigationLink { AddListingTab() } label: {
                HStack(spacing: 14) {
                    Image(systemName: type.icon)
                        .font(.title3)
                        .foregroundStyle(Theme.tealText)
                        .frame(width: 48, height: 48)
                        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 14))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(type == .host ? L.t("نظّم تجمّعاً جديداً", "Organize a new meetup")
                                           : L.t("أضف نشاطك في ديرتنا", "Add your activity to Diratna"))
                            .font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                        Text(L.t("نراجع الطلب ونبلغك بالنتيجة", "We review it and let you know"))
                            .font(.app(12)).foregroundStyle(Theme.muted)
                    }
                    Spacer()
                    Image(systemName: "plus.circle.fill").font(.title2).foregroundStyle(Theme.teal)
                }
                .padding(14)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 20))
                .overlay(RoundedRectangle(cornerRadius: 20).stroke(Theme.line, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .padding(.horizontal)
        }
    }
}

// MARK: F2 · Audience filter (kids, women, seniors, families)

/// Who an outing is for. Several can be on at once: an item shows if it fits any of them.
enum HomeAudience: String, CaseIterable, Identifiable {
    case kids, women, seniors, families
    var id: String { rawValue }

    var title: String {
        switch self {
        case .kids: L.t("للأطفال", "Kids")
        case .women: L.t("للنساء", "Women")
        case .seniors: L.t("لكبار السن", "Seniors")
        case .families: L.t("للعائلة", "Families")
        }
    }

    var icon: String {
        switch self {
        case .kids: "figure.child"
        case .women: "figure.stand.dress"
        case .seniors: "figure.2"
        case .families: "figure.2.and.child.holdinghands"
        }
    }

    func matches(_ item: Item) -> Bool {
        switch self {
        case .kids: item.audience == .kids
        case .women: item.isForWomen
        case .seniors: item.isForSeniors
        // Open to all ages, not a group meetup and not a shop.
        case .families: item.audience == .all && !item.isForWomen && item.groupEN == nil && item.category != .openings
        }
    }
}

extension Set where Element == HomeAudience {
    /// No filter on, or the item fits at least one chosen audience.
    func allows(_ item: Item) -> Bool { isEmpty || contains { $0.matches(item) } }
}

/// A row of chips: "All" clears the filter, the others can be mixed.
struct AudienceFilter: View {
    @Binding var selected: Set<HomeAudience>

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(L.t("الكل", "All"), icon: "square.grid.2x2", on: selected.isEmpty) { selected.removeAll() }
                ForEach(HomeAudience.allCases) { audience in
                    chip(audience.title, icon: audience.icon, on: selected.contains(audience)) {
                        if selected.contains(audience) { selected.remove(audience) } else { selected.insert(audience) }
                    }
                }
            }
            .padding(.horizontal)
        }
        .sensoryFeedback(.selection, trigger: selected)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(L.t("لمن النزهة", "Who is it for"))
    }

    private func chip(_ title: String, icon: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.2)) { action() }
        } label: {
            Label(title, systemImage: icon)
                .font(.app(13, .semibold))
                .padding(.horizontal, 14).frame(minHeight: 44) // Apple's minimum tap size
                .foregroundStyle(on ? .white : Theme.ink)
                .background(on ? Theme.teal : Theme.card, in: Capsule())
                .overlay(Capsule().stroke(on ? Theme.teal : Theme.line, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Shown when the chosen filters match nothing.
struct AudienceEmpty: View {
    var body: some View {
        EmptyStateView(icon: "line.3.horizontal.decrease.circle",
                       title: L.t("لا يوجد ما يطابق اختيارك حالياً", "Nothing matches right now"),
                       message: L.t("جرّب تغيير خيارات التصفية", "Try a different filter"))
            .padding(.horizontal)
    }
}

// MARK: F2 · Recommended for you

/// Items from the categories the user chose at sign up, best rated first.
/// When nothing matches those interests (or none are saved), it shows the best rated items instead,
/// so the row never just disappears.
struct RecommendedRow: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    let filter: Set<HomeAudience>

    private var interests: Set<String> { Set(session.user?.interests ?? []) }

    /// Items that are live, not ads and allowed by the audience filter.
    private var candidates: [Item] {
        catalog.items.filter { !$0.hasEnded && $0.adPlacement == nil && filter.allows($0) }
    }

    /// The items that match the person's interests, best rated first (empty when none match).
    private var matches: [Item] {
        candidates.filter { interests.contains($0.category.rawValue) }.sorted { $0.rating > $1.rating }
    }

    /// Fallback: the best rated items, used when there are no interests or no matches.
    private var topRated: [Item] {
        candidates.filter { $0.rating > 0 }.sorted { $0.rating > $1.rating }
    }

    var body: some View {
        let matches = matches
        let showTopRated = matches.isEmpty
        let items = Array((showTopRated ? topRated : matches).prefix(8))
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Label(showTopRated ? L.t("الأعلى تقييماً", "Top rated") : L.t("مقترحة لك", "Recommended for you"),
                          systemImage: showTopRated ? "star.square" : "heart.text.square")
                        .font(.app(18, .bold)).foregroundStyle(Theme.ink)
                    Text(showTopRated ? L.t("ما أعجب الناس أكثر", "What people liked most")
                                      : L.t("من الأشياء التي تحبها", "Based on what you enjoy"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                .padding(.horizontal)
                HomeCardRow(items: items)
            }
        }
    }
}

// MARK: F2 · Seniors' Corner

/// Calm, easy outings for older people, in a warm gold box.
struct SeniorsCorner: View {
    @Environment(CatalogViewModel.self) private var catalog

    var body: some View {
        let items = catalog.items.filter { $0.isForSeniors && !$0.hasEnded }
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "figure.2")
                        .font(.title3)
                        .foregroundStyle(Theme.goldText)
                        .frame(width: 44, height: 44)
                        .background(Theme.gold.opacity(0.25), in: RoundedRectangle(cornerRadius: 13))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L.t("ركن كبار السن", "Seniors' Corner")).font(.app(18, .bold)).foregroundStyle(Theme.ink)
                        Text(L.t("نزهات هادئة وسهلة لكبارنا", "Calm, easy outings for our elders"))
                            .font(.app(12)).foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 8)
                    EasyReadToggle()
                }
                .padding(.horizontal)
                HomeCardRow(items: items)
            }
            .padding(.vertical, 16)
            .background(Theme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal, 8)
        }
    }
}

// MARK: Sprint 4 · Easy Read

/// One tap makes the text bigger on every screen, for people who find small text hard.
/// The choice is remembered, and `DiratnaApp` applies it through Dynamic Type.
struct EasyReadToggle: View {
    @AppStorage("easyRead") private var easyRead = false

    var body: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) { easyRead.toggle() }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "textformat.size")
                Text(easyRead ? L.t("خط عادي", "Normal text") : L.t("كبّر الخط", "Bigger text"))
                    .lineLimit(1)
                    .fixedSize() // the pill never wraps; the title next to it wraps instead
            }
            .font(.app(12, .semibold))
            .padding(.horizontal, 12)
            .frame(minHeight: 36)
            .background(easyRead ? Theme.gold : Theme.gold.opacity(0.25), in: Capsule())
            .foregroundStyle(easyRead ? Color.white : Theme.goldText)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L.t("خط أكبر", "Bigger text"))
        .accessibilityValue(easyRead ? L.t("مفعّل", "On") : L.t("غير مفعّل", "Off"))
        .accessibilityHint(L.t("يكبّر الخط في التطبيق كله", "Makes text bigger across the app"))
    }
}

// MARK: Shared row

/// A horizontal row of item cards that open the item page.
private struct HomeCardRow: View {
    let items: [Item]

    var body: some View {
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

#Preview("No results") {
    AudienceEmpty()
}
