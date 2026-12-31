// Diratna – F3 · Search, sort and filter

import SwiftUI

// MARK: - Categories tab

/// The five categories as photo cards: one wide card, then two in a row.
struct CategoriesView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var query = ""

    /// Two columns, four on iPad, or one when the text is very large.
    private var columns: [GridItem] {
        let count = textSize.isAccessibilitySize ? 1 : (sizeClass == .regular ? 4 : 2)
        return Array(repeating: GridItem(.flexible(), spacing: 12), count: count)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(L.line(L.t("\(ItemCategory.allCases.count) أقسام", "\(ItemCategory.allCases.count) categories"),
                            L.t("\(catalog.items.count) تجربة في البحرين", "\(catalog.items.count) experiences in Bahrain")))
                    .font(.app(13)).foregroundStyle(Theme.muted)

                card(.events, height: sizeClass == .regular ? 280 : 190)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(ItemCategory.allCases.filter { $0 != .events }) { card($0, height: 190) }
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("الأقسام", "Categories"))
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: L.t("عن ماذا تبحث اليوم؟", "What are you looking for today?"))
        .overlay {
            if !query.isEmpty {
                SearchResultsView(query: query)
            }
        }
    }

    /// One card that opens its category.
    private func card(_ category: ItemCategory, height: CGFloat) -> some View {
        NavigationLink(value: category) {
            CategoryCard(category: category, count: catalog.items(in: category).count, height: height)
        }
        .buttonStyle(.plain)
    }
}

/// A category photo with its icon, name and number of items.
struct CategoryCard: View {
    let category: ItemCategory
    let count: Int
    var height: CGFloat = 190

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Image(systemName: category.icon)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(category.tint)
                .frame(width: 42, height: 42)
                .background(category.color, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            Spacer(minLength: 12)
            Text(category.title).font(.app(19, .bold)).minimumScaleFactor(0.8)
            Text(L.line(category.countText(count))).font(.app(12, .medium)).opacity(0.9)
        }
        .foregroundStyle(.white)
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
        .background {
            // The photo is cropped to the card, with a dark fade so the white text is readable.
            Color.clear
                .overlay { Image(category.photo).resizable().scaledToFill() }
                .overlay {
                    LinearGradient(colors: [.clear, category.color.opacity(0.35), .black.opacity(0.8)],
                                   startPoint: .top, endPoint: .bottom)
                }
                .clipped()
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Search results across every category.
struct SearchResultsView: View {
    @Environment(CatalogViewModel.self) private var catalog
    let query: String

    var body: some View {
        let results = catalog.filtered(category: nil, filter: ExploreFilter(query: query))
        List(results) { item in
            NavigationLink(value: item) { ItemRow(item: item) }
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
        }
        .listStyle(.plain)
        .background(Theme.bg)
        .overlay {
            if results.isEmpty {
                EmptyStateView(icon: "magnifyingglass", title: L.t("لا توجد نتائج لـ «\(query)»", "No results for \"\(query)\""),
                               message: L.t("جرّب كلمة أخرى", "Try another word"))
            }
        }
    }
}

// MARK: - Explore (one category or everything)

/// Search, sort, filter and list / grid views (F3).
struct ExploreView: View {
    let category: ItemCategory?

    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var filter = ExploreFilter()
    @State private var showFilters = false
    @State private var gridMode = true // photo cards first; the list stays one tap away
    @State private var pickedItem: Item?

    private var results: [Item] { catalog.filtered(category: category, filter: filter) }

    /// Adaptive grid: 2 columns on iPhone, more on iPad.
    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: sizeClass == .regular ? 220 : 160), spacing: 12)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                if let category {
                    CategoryHeader(category: category, count: catalog.items(in: category).count)
                        .padding(.horizontal)
                    if !category.subTypes.isEmpty { subTypeRow(category) }
                }

                toolbarRow

                if filter.activeCount > 0 { activeFilterChips }

                Text(L.t(L.arabicCount(results.count, one: "نتيجة واحدة", two: "نتيجتان", few: "نتائج", many: "نتيجة"),
                         L.plural(results.count, "result", "results")))
                    .font(.app(17, .bold))
                    .padding(.horizontal)

                if results.isEmpty {
                    EmptyStateView(icon: "line.3.horizontal.decrease.circle", title: L.t("لا يوجد ما يطابق خيارات التصفية", "Nothing matches these filters"),
                                   message: L.t("جرّب يوماً آخر أو امسح خيارات التصفية", "Try another day or clear the filters"),
                                   illustration: "illustration_pottery")
                } else if gridMode {
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(results) { item in
                            NavigationLink(value: item) { ItemCard(item: item, width: nil) }.buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                } else {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 12)], spacing: 10) {
                        ForEach(results) { item in
                            NavigationLink(value: item) { ItemRow(item: item) }.buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .background(Theme.bg)
        .navigationTitle(category?.title ?? L.t("استكشف", "Explore"))
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $filter.query, prompt: L.t("مثال: خيل، كيك، المحرق...", "e.g. horses, cake, Muharraq..."))
        .refreshable { await catalog.load() }
        .sheet(isPresented: $showFilters) {
            FilterSheet(category: category, filter: $filter)
                .presentationDetents([.large])
                .presentationBackground(Theme.bg)
        }
        .sheet(item: $pickedItem) { item in
            NavigationStack {
                ItemDetailView(itemID: item.id)
                    .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L.t("إغلاق", "Close")) { pickedItem = nil } } }
            }
        }
    }

    // Sub-types (football, tennis...) as a horizontal row
    private func subTypeRow(_ category: ItemCategory) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Chip(title: L.t("كل الأنواع", "All types"), selected: filter.subType == nil, color: category.color) { filter.subType = nil }
                ForEach(category.subTypes) { sub in
                    Chip(title: sub.title, icon: sub.icon, selected: filter.subType == sub.id, color: category.color) {
                        filter.subType = filter.subType == sub.id ? nil : sub.id
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    // Sort, filter, smart pick and list/grid toggle
    private var toolbarRow: some View {
        HStack(spacing: 8) {
            Menu {
                Picker(L.t("ترتيب حسب", "Sort by"), selection: $filter.sort) {
                    ForEach(ExploreFilter.Sort.allCases) { Text($0.title).tag($0) }
                }
            } label: {
                toolIcon("arrow.up.arrow.down", active: filter.sort != .standard)
            }
            .accessibilityLabel(L.t("ترتيب", "Sort"))

            Button { showFilters = true } label: {
                toolIcon("slider.horizontal.3", active: filter.activeCount > 0)
                    .overlay(alignment: .topTrailing) {
                        if filter.activeCount > 0 {
                            Text("\(filter.activeCount)").font(.app(10, .bold))
                                .frame(minWidth: 18, minHeight: 18)
                                .background(Theme.gold, in: Circle())
                                .foregroundStyle(Color(hex: 0x0A3E43))
                                .offset(x: 6, y: -6)
                        }
                    }
            }
            .accessibilityLabel(L.t("تصفية", "Filter"))

            if results.count > 1 {
                Button {
                    pickedItem = results.randomElement()
                } label: {
                    Label(L.t("اختر لي", "Pick for me"), systemImage: "dice")
                        .font(.app(12, .semibold))
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .padding(.horizontal, 12).frame(height: 44)
                        .background(category?.color ?? Theme.teal, in: RoundedRectangle(cornerRadius: 13))
                        .foregroundStyle(.white)
                }
            }

            Spacer()

            Button { gridMode = false } label: { toolIcon("list.bullet", active: !gridMode) }
                .accessibilityLabel(L.t("قائمة", "List"))
                .accessibilityAddTraits(gridMode ? [] : .isSelected)
            Button { gridMode = true } label: { toolIcon("square.grid.2x2", active: gridMode) }
                .accessibilityLabel(L.t("شبكة", "Grid"))
                .accessibilityAddTraits(gridMode ? .isSelected : [])
        }
        .buttonStyle(.plain)
        .padding(.horizontal)
    }

    /// A square icon button; coloured when active.
    private func toolIcon(_ name: String, active: Bool) -> some View {
        Image(systemName: name)
            .font(.system(size: 17, weight: .medium))
            .frame(width: 44, height: 44)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 13))
            .overlay(RoundedRectangle(cornerRadius: 13).stroke(active ? (category?.textColor ?? Theme.tealText) : Theme.line, lineWidth: 1.5))
            .foregroundStyle(active ? (category?.textColor ?? Theme.tealText) : Theme.muted)
    }

    private var activeFilterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if let sub = category?.subTypes.first(where: { $0.id == filter.subType }) { removable(sub.title) { filter.subType = nil } }
                if filter.audience != .all { removable(filter.audience.title) { filter.audience = .all } }
                if let g = filter.group { removable(MeetupGroup.allCases.first { $0.ar == g }?.title ?? g) { filter.group = nil } }
                if filter.when != .any { removable(filter.when.title) { filter.when = .any } }
                if filter.price != .any { removable(filter.price.title) { filter.price = .any } }
            }
            .padding(.horizontal)
        }
    }

    /// A chip that removes one active filter.
    private func removable(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: "xmark")
                .font(.app(12, .medium))
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(category?.color ?? Theme.teal, in: Capsule())
                .foregroundStyle(.white)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Filter sheet

/// Audience, time and price filters, with the number of results for each option.
struct FilterSheet: View {
    let category: ItemCategory?
    @Binding var filter: ExploreFilter
    @Environment(\.dismiss) private var dismiss
    @Environment(CatalogViewModel.self) private var catalog

    private var tint: Color { category?.color ?? Theme.teal }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if category == .activities || category == .courses || category == nil {
                        section(L.t("لمن؟", "Who is it for?"), icon: "person.2") {
                            ForEach(Audience.allCases) { a in
                                chip(a == .all ? L.t("الكل", "All") : a.title, selected: filter.audience == a) { $0.audience = a }
                            }
                        }
                    }
                    if category == .gatherings {
                        section(L.t("التجمع", "Meetup"), icon: "person.3") {
                            chip(L.t("الكل", "All"), selected: filter.group == nil) { $0.group = nil }
                            ForEach(MeetupGroup.allCases) { g in
                                chip(g.title, selected: filter.group == g.ar) { $0.group = g.ar }
                            }
                        }
                    }
                    section(L.t("متى؟", "When?"), icon: "calendar") {
                        ForEach(ExploreFilter.When.allCases) { w in
                            chip(w.title, selected: filter.when == w) { $0.when = w }
                        }
                    }
                    section(L.t("السعر", "Price"), icon: "banknote") {
                        ForEach(ExploreFilter.Price.allCases) { p in
                            chip(p.title, selected: filter.price == p) { $0.price = p }
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.bg)
            .navigationTitle(L.t("تصفية", "Filter"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.t("مسح الكل", "Clear all")) {
                        withAnimation { filter.audience = .all; filter.subType = nil; filter.group = nil; filter.when = .any; filter.price = .any }
                    }
                    .disabled(filter.activeCount == 0)
                }
            }
            .safeAreaInset(edge: .bottom) {
                let total = count { _ in }
                Button { dismiss() } label: {
                    Text(total == 0 ? L.t("لا توجد نتائج", "No results")
                                    : L.t("عرض \(L.arabicCount(total, one: "نتيجة واحدة", two: "نتيجتين", few: "نتائج", many: "نتيجة"))",
                                          "Show \(L.plural(total, "result", "results"))"))
                        .contentTransition(.numericText())
                }
                .buttonStyle(PrimaryButtonStyle(color: tint, enabled: total > 0))
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.bar)
                .animation(.snappy, value: total)
            }
        }
    }

    /// A card with a title and wrapping chips.
    private func section<Content: View>(_ title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon).font(.app(15, .bold))
            WrapLayout(spacing: 8) { content() }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    /// One option as a chip with how many results it would give. Options with none are faded.
    private func chip(_ title: String, selected: Bool, _ change: @escaping (inout ExploreFilter) -> Void) -> some View {
        let n = count(change)
        return Button {
            withAnimation(.snappy) { change(&filter) }
        } label: {
            HStack(spacing: 6) {
                Text(title).font(.app(13, .semibold))
                Text("\(n)")
                    .font(.app(11, .bold))
                    .padding(.horizontal, 6).padding(.vertical, 1)
                    .background(selected ? .white.opacity(0.25) : Theme.line, in: Capsule())
            }
            .fixedSize()
            .padding(.horizontal, 14).frame(minHeight: 40)
            .background(selected ? tint : Theme.bg, in: Capsule())
            .overlay(Capsule().stroke(selected ? tint : Theme.line))
            .foregroundStyle(selected ? .white : Theme.ink)
            .opacity(n == 0 && !selected ? 0.45 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(title), \(L.t(L.arabicCount(n, one: "نتيجة واحدة", two: "نتيجتان", few: "نتائج", many: "نتيجة"), L.plural(n, "result", "results")))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// How many results this option would give (shown next to each option).
    private func count(_ change: (inout ExploreFilter) -> Void) -> Int {
        var f = filter
        change(&f)
        return catalog.filtered(category: category, filter: f).count
    }
}
