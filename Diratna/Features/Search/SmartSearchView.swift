// Diratna – F3 · Smart search & extended filters screen (Sprint 4)

import SwiftUI

/// Entry card linking to the Sprint 4 smart search screen (drop into `ExploreViews.swift` or `HomeView.swift`).
struct SmartSearchLink: View {
    var body: some View {
        NavigationLink {
            SmartSearchView()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass.circle.fill")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(Theme.tealText)
                    .frame(width: 46, height: 46)
                    .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.t("بحث متقدم وفلاتر ذكية", "Smart search & filters"))
                        .font(.app(15, .bold)).foregroundStyle(Theme.ink)
                    Text(L.t("فلتر بالمنطقة، التقييم، السعر الأقصى والمقاعد المتاحة", "Filter by area, rating, max price and open seats"))
                        .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.muted)
            }
            .card(padding: 12)
        }
        .buttonStyle(.plain)
    }
}

/// Advanced search screen with relevance ranking, recent searches, area filter, rating and price caps.
struct SmartSearchView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @State private var viewModel = SmartSearchViewModel()
    @State private var showFilterSheet = false

    private var results: [Item] {
        viewModel.results(in: catalog.items)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                toolbar

                if viewModel.trimmedQuery.isEmpty && viewModel.activeFilterCount == 0 {
                    if !viewModel.recentQueries.isEmpty { recentSection }
                    suggestionsSection
                    areaStrip
                }

                if viewModel.activeFilterCount > 0 {
                    activeChips
                }

                HStack {
                    Text(L.t("\(results.count) نتيجة", L.plural(results.count, "result", "results")))
                        .font(.app(17, .bold))
                    Spacer()
                    if viewModel.activeFilterCount > 0 {
                        Button(L.t("مسح الفلاتر", "Clear filters")) {
                            withAnimation(.snappy) { viewModel.resetFilters() }
                        }
                        .font(.app(13, .semibold))
                        .foregroundStyle(Theme.tealText)
                    }
                }
                .padding(.horizontal)

                if results.isEmpty {
                    EmptyStateView(
                        icon: "magnifyingglass",
                        title: L.t("ما لقينا نتائج مطابقة", "No matching results"),
                        message: L.t("جرّب تغيير المنطقة أو رفع الحد الأقصى للسعر", "Try another area or raising the max price")
                    )
                    .padding(.top, 20)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 10) {
                        ForEach(results) { item in
                            NavigationLink(value: item) {
                                ItemRow(item: item)
                            }
                            .buttonStyle(.plain)
                            .simultaneousGesture(TapGesture().onEnded {
                                viewModel.commitQuery()
                            })
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("بحث ذكي", "Smart Search"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(
            text: $viewModel.criteria.query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: L.t("ابحث بالاسم، المنطقة، المكان أو الوصف...", "Search title, area, place or details...")
        )
        .onSubmit(of: .search) {
            viewModel.commitQuery()
        }
        .sheet(isPresented: $showFilterSheet) {
            SmartFilterSheet(viewModel: viewModel)
                .presentationDetents([.large])
                .presentationBackground(Theme.bg)
                .appLayoutDirection()
        }
    }

    // MARK: Toolbar

    private var toolbar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button { showFilterSheet = true } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "slider.horizontal.3")
                        Text(L.t("الفلاتر", "Filters"))
                        if viewModel.activeFilterCount > 0 {
                            Text("\(viewModel.activeFilterCount)")
                                .font(.app(11, .bold))
                                .padding(.horizontal, 6).padding(.vertical, 2)
                                .background(Theme.gold, in: Capsule())
                                .foregroundStyle(Color(hex: 0x0A3E43))
                        }
                    }
                    .font(.app(13, .semibold))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 40)
                    .background(viewModel.activeFilterCount > 0 ? Theme.teal : Theme.card, in: Capsule())
                    .overlay(Capsule().stroke(viewModel.activeFilterCount > 0 ? Theme.teal : Theme.line))
                    .foregroundStyle(viewModel.activeFilterCount > 0 ? .white : Theme.ink)
                }
                .buttonStyle(.plain)

                Menu {
                    Picker(L.t("ترتيب حسب", "Sort by"), selection: $viewModel.criteria.sort) {
                        ForEach(ExploreFilter.Sort.allCases) { option in
                            Text(option.title).tag(option)
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.arrow.down")
                        Text(viewModel.criteria.sort.title)
                    }
                    .font(.app(13, .medium))
                    .padding(.horizontal, 14)
                    .frame(minHeight: 40)
                    .background(Theme.card, in: Capsule())
                    .overlay(Capsule().stroke(Theme.line))
                    .foregroundStyle(Theme.ink)
                }

                Chip(
                    title: L.t("متاح للحجز", "Bookable"),
                    icon: "checkmark.circle",
                    selected: viewModel.criteria.bookableOnly
                ) {
                    withAnimation(.snappy) { viewModel.criteria.bookableOnly.toggle() }
                }

                Chip(
                    title: L.t("مقاعد متاحة", "Open seats"),
                    icon: "person.badge.plus",
                    selected: viewModel.criteria.openSeatsOnly
                ) {
                    withAnimation(.snappy) { viewModel.criteria.openSeatsOnly.toggle() }
                }

                Chip(
                    title: L.t("مجاني فقط", "Free only"),
                    icon: "gift",
                    selected: viewModel.criteria.maxPrice == 0
                ) {
                    withAnimation(.snappy) {
                        viewModel.criteria.maxPrice = viewModel.criteria.maxPrice == 0 ? nil : 0
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: Empty-query discovery sections

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(L.t("عمليات البحث الأخيرة", "Recent searches"), systemImage: "clock.arrow.circlepath")
                    .font(.app(15, .bold))
                Spacer()
                Button(L.t("مسح", "Clear")) {
                    withAnimation(.snappy) { viewModel.recentStore.clearAll() }
                }
                .font(.app(12, .semibold))
                .foregroundStyle(Theme.muted)
            }
            WrapLayout(spacing: 8) {
                ForEach(viewModel.recentQueries, id: \.self) { term in
                    HStack(spacing: 6) {
                        Button {
                            withAnimation(.snappy) { viewModel.applyQuery(term) }
                        } label: {
                            Text(term).font(.app(13, .medium))
                        }
                        .buttonStyle(.plain)

                        Button {
                            withAnimation(.snappy) { viewModel.recentStore.remove(term) }
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Theme.muted)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.t("حذف \(term)", "Remove \(term)"))
                    }
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Theme.card, in: Capsule())
                    .overlay(Capsule().stroke(Theme.line))
                }
            }
        }
        .padding(.horizontal)
    }

    private var suggestionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L.t("اقتراحات سريعة", "Popular searches"), systemImage: "sparkle.magnifyingglass")
                .font(.app(15, .bold))
            WrapLayout(spacing: 8) {
                ForEach(SearchSuggestion.defaults) { suggestion in
                    Chip(title: suggestion.title, icon: suggestion.icon, selected: false) {
                        withAnimation(.snappy) { viewModel.applyQuery(suggestion.title) }
                    }
                }
            }
        }
        .padding(.horizontal)
    }

    private var areaStrip: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L.t("تصفح حسب المنطقة", "Browse by area"), systemImage: "map")
                .font(.app(15, .bold))
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Area.all) { area in
                        Chip(
                            title: area.title,
                            selected: viewModel.criteria.areaID == area.id
                        ) {
                            withAnimation(.snappy) {
                                viewModel.criteria.areaID = viewModel.criteria.areaID == area.id ? nil : area.id
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    // MARK: Active filter chips

    private var activeChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let category = viewModel.criteria.category {
                    removableChip(category.title) { viewModel.criteria.category = nil }
                }
                if let areaID = viewModel.criteria.areaID {
                    removableChip(Area.title(for: areaID)) { viewModel.criteria.areaID = nil }
                }
                if viewModel.criteria.audience != .all {
                    removableChip(viewModel.criteria.audience.title) { viewModel.criteria.audience = .all }
                }
                if viewModel.criteria.when != .any {
                    removableChip(viewModel.criteria.when.title) { viewModel.criteria.when = .any }
                }
                if viewModel.criteria.minRating != .any {
                    removableChip(L.t("تقييم \(viewModel.criteria.minRating.title)", "Rated \(viewModel.criteria.minRating.title)")) {
                        viewModel.criteria.minRating = .any
                    }
                }
                if let maxPrice = viewModel.criteria.maxPrice {
                    removableChip(viewModel.priceLabel(maxPrice)) { viewModel.criteria.maxPrice = nil }
                }
                if viewModel.criteria.bookableOnly {
                    removableChip(L.t("متاح للحجز", "Bookable")) { viewModel.criteria.bookableOnly = false }
                }
                if viewModel.criteria.openSeatsOnly {
                    removableChip(L.t("مقاعد متاحة", "Open seats")) { viewModel.criteria.openSeatsOnly = false }
                }
                if viewModel.criteria.womenOnly {
                    removableChip(L.t("للنساء فقط", "Women only")) { viewModel.criteria.womenOnly = false }
                }
                if viewModel.criteria.seniorFriendly {
                    removableChip(L.t("مناسب لكبار السن", "Senior friendly")) { viewModel.criteria.seniorFriendly = false }
                }
            }
            .padding(.horizontal)
        }
    }

    private func removableChip(_ title: String, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.snappy) { action() }
        } label: {
            Label(title, systemImage: "xmark")
                .font(.app(12, .medium))
                .padding(.horizontal, 12)
                .frame(minHeight: 38)
                .background(Theme.teal, in: Capsule())
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Extended filter sheet

private struct SmartFilterSheet: View {
    @Bindable var viewModel: SmartSearchViewModel
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    section(L.t("القسم", "Category"), icon: "square.grid.2x2") {
                        optionChip(L.t("الكل", "All"), selected: viewModel.criteria.category == nil) { $0.category = nil }
                        ForEach(ItemCategory.allCases) { category in
                            optionChip(category.title, selected: viewModel.criteria.category == category) { $0.category = category }
                        }
                    }

                    section(L.t("المنطقة", "Area"), icon: "mappin.and.ellipse") {
                        optionChip(L.t("كل البحرين", "All Bahrain"), selected: viewModel.criteria.areaID == nil) { $0.areaID = nil }
                        ForEach(Area.all) { area in
                            optionChip(area.title, selected: viewModel.criteria.areaID == area.id) { $0.areaID = area.id }
                        }
                    }

                    section(L.t("الحد الأقصى للسعر", "Max price"), icon: "banknote") {
                        optionChip(L.t("أي سعر", "Any price"), selected: viewModel.criteria.maxPrice == nil) { $0.maxPrice = nil }
                        ForEach(viewModel.pricePresets, id: \.self) { cap in
                            optionChip(viewModel.priceLabel(cap), selected: viewModel.criteria.maxPrice == cap) { $0.maxPrice = cap }
                        }
                    }

                    section(L.t("الحد الأدنى للتقييم", "Minimum rating"), icon: "star.fill") {
                        ForEach(RatingThreshold.allCases) { threshold in
                            optionChip(threshold.title, selected: viewModel.criteria.minRating == threshold) { $0.minRating = threshold }
                        }
                    }

                    section(L.t("متى؟", "When?"), icon: "calendar") {
                        ForEach(ExploreFilter.When.allCases) { when in
                            optionChip(when.title, selected: viewModel.criteria.when == when) { $0.when = when }
                        }
                    }

                    section(L.t("لمنو؟", "Who is it for?"), icon: "person.2") {
                        ForEach(Audience.allCases) { audience in
                            optionChip(audience.title, selected: viewModel.criteria.audience == audience) { $0.audience = audience }
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Label(L.t("خيارات إضافية", "More options"), systemImage: "switch.2")
                            .font(.app(15, .bold))
                        Toggle(L.t("متاح للحجز فقط", "Bookable only"), isOn: $viewModel.criteria.bookableOnly)
                        Toggle(L.t("مقاعد متاحة فقط", "Open seats only"), isOn: $viewModel.criteria.openSeatsOnly)
                        Toggle(L.t("للنساء فقط", "Women only"), isOn: $viewModel.criteria.womenOnly)
                        Toggle(L.t("مناسب لكبار السن", "Senior friendly"), isOn: $viewModel.criteria.seniorFriendly)
                    }
                    .font(.app(14))
                    .tint(Theme.teal)
                    .card()
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle(L.t("فلاتر ذكية", "Smart Filters"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.t("مسح الكل", "Clear all")) {
                        withAnimation(.snappy) { viewModel.resetFilters() }
                    }
                    .disabled(viewModel.activeFilterCount == 0)
                }
            }
            .safeAreaInset(edge: .bottom) {
                let total = viewModel.count(in: catalog.items) { _ in }
                Button { dismiss() } label: {
                    Text(total == 0
                         ? L.t("ما في نتائج", "No results")
                         : L.t("عرض \(total) نتيجة", "Show \(L.plural(total, "result", "results"))"))
                        .contentTransition(.numericText())
                }
                .buttonStyle(PrimaryButtonStyle(color: Theme.teal, enabled: total > 0))
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.bar)
            }
        }
    }

    private func section<Content: View>(_ title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon).font(.app(15, .bold))
            WrapLayout(spacing: 8) { content() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func optionChip(_ title: String, selected: Bool, _ change: @escaping (inout SearchFilterCriteria) -> Void) -> some View {
        let count = viewModel.count(in: catalog.items, changing: change)
        return Button {
            withAnimation(.snappy) { change(&viewModel.criteria) }
        } label: {
            HStack(spacing: 6) {
                Text(title).font(.app(13, .semibold))
                Text("\(count)")
                    .font(.app(11, .bold))
                    .padding(.horizontal, 6).padding(.vertical, 1)
                    .background(selected ? .white.opacity(0.25) : Theme.line, in: Capsule())
            }
            .fixedSize()
            .padding(.horizontal, 13).frame(minHeight: 38)
            .background(selected ? Theme.teal : Theme.bg, in: Capsule())
            .overlay(Capsule().stroke(selected ? Theme.teal : Theme.line))
            .foregroundStyle(selected ? .white : Theme.ink)
            .opacity(count == 0 && !selected ? 0.45 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(L.plural(count, L.t("نتيجة", "result"), L.t("نتيجة", "results")))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
