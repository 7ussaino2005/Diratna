// Diratna – F3 · Search, sort and filter

import SwiftUI

// MARK: - Categories tab

/// List of the five categories (like the reference design), each with its count.
struct CategoriesView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @State private var query = ""

    var body: some View {
        List {
            Section {
                ForEach(ItemCategory.allCases) { category in
                    NavigationLink(value: category) {
                        CategoryRow(icon: category.icon, title: category.title,
                                    subtitle: "\(catalog.items(in: category).count) \(category.unit)",
                                    color: category.color, tint: category.tint)
                    }
                }
            } header: {
                Text(L.t("\(ItemCategory.allCases.count) أقسام · \(catalog.items.count) تجربة في البحرين",
                         "\(ItemCategory.allCases.count) categories · \(catalog.items.count) experiences in Bahrain"))
                    .font(.app(12))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L.t("الأقسام", "Categories"))
        .searchable(text: $query, prompt: L.t("عن ماذا تبحث اليوم؟", "What are you looking for today?"))
        .overlay {
            if !query.isEmpty {
                SearchResultsView(query: query)
            }
        }
    }
}

/// One category in the list.
struct CategoryRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let tint: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundStyle(tint)
                .frame(width: 48, height: 48)
                .background(color, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(15, .semibold))
                Text(subtitle).font(.app(12)).foregroundStyle(Theme.muted)
            }
        }
        .padding(.vertical, 4)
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
                EmptyStateView(icon: "magnifyingglass", title: L.t("ما لقينا \"\(query)\"", "No results for \"\(query)\""),
                               message: L.t("جرّب كلمة ثانية", "Try another word"))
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
    @State private var gridMode = false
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

                Text(L.t("\(results.count) نتيجة", L.plural(results.count, "result", "results")))
                    .font(.app(17, .bold))
                    .padding(.horizontal)

                if results.isEmpty {
                    EmptyStateView(icon: "line.3.horizontal.decrease.circle", title: L.t("ما في شي بهالفلتر", "Nothing matches these filters"),
                                   message: L.t("جرّب يوم ثاني أو امسح الفلاتر", "Try another day or clear the filters"),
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
        .sheet(isPresented: $showFilters) {
            FilterSheet(category: category, filter: $filter)
                .presentationDetents([.medium, .large])
                .presentationBackground(Color(uiColor: .systemGroupedBackground))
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

    // Sort, filter, AI pick and list/grid toggle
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
                    Label(L.t("اختار لي", "Pick for me"), systemImage: "dice")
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

    var body: some View {
        NavigationStack {
            Form {
                if category == .activities || category == .courses || category == nil {
                    Section(L.t("الفئة", "Group")) {
                        Picker(L.t("الفئة", "Group"), selection: $filter.audience) {
                            ForEach(Audience.allCases) { a in
                                Text(option(a == .all ? L.t("الكل", "All") : a.title) { $0.audience = a }).tag(a)
                            }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    }
                }
                if category == .gatherings {
                    Section(L.t("التجمع", "Meetup")) {
                        Picker(L.t("التجمع", "Meetup"), selection: $filter.group) {
                            Text(L.t("الكل", "All")).tag(String?.none)
                            ForEach(MeetupGroup.allCases) { g in Text(option(g.title) { $0.group = g.ar }).tag(String?.some(g.ar)) }
                        }
                        .pickerStyle(.inline)
                        .labelsHidden()
                    }
                }
                Section(L.t("الوقت", "Time")) {
                    Picker(L.t("الوقت", "Time"), selection: $filter.when) {
                        ForEach(ExploreFilter.When.allCases) { w in
                            Text(option(w.title) { $0.when = w }).tag(w)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section(L.t("السعر", "Price")) {
                    Picker(L.t("السعر", "Price"), selection: $filter.price) {
                        ForEach(ExploreFilter.Price.allCases) { p in
                            Text(option(p.title) { $0.price = p }).tag(p)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("تصفية", "Filter"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.t("مسح الكل", "Clear all")) {
                        filter.audience = .all; filter.subType = nil; filter.group = nil; filter.when = .any; filter.price = .any
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(option(L.t("عرض النتائج", "Show results")) { _ in }) { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    /// "Title (count)" for an option.
    private func option(_ title: String, _ change: (inout ExploreFilter) -> Void) -> String {
        "\(title) (\(count(change)))"
    }

    /// How many results this option would give (shown next to each option).
    private func count(_ change: (inout ExploreFilter) -> Void) -> Int {
        var f = filter
        change(&f)
        return catalog.filtered(category: category, filter: f).count
    }
}
