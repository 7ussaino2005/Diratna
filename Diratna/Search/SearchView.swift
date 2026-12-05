// Search screen: suggestions, results with active filters, the filters sheet and the empty state.
import SwiftUI

struct SearchView: View {
    @State private var vm = SearchViewModel()
    @State private var showsFilters = false
    @FocusState private var focused: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if vm.submitted != nil {
                Button {
                    vm.backToSuggestions()
                    focused = true
                } label: {
                    Image(systemName: "arrow.left").font(.title3.weight(.medium)).foregroundStyle(Color.dNavy)
                        .frame(width: 44, height: 44, alignment: .leading)
                }
                .accessibilityLabel("Back to search")
                .padding(.horizontal, 20)
            }
            searchBar
                .padding(.horizontal, 20)
                .padding(.top, vm.submitted == nil ? 12 : 0)

            ScrollView {
                Group {
                    if let text = vm.submitted {
                        if vm.results.isEmpty { emptyState(text) } else { results(text) }
                    } else {
                        suggestions
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 40)
                .frame(maxWidth: 950)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .wavesBackground(pageColor: .dCream)
        .toolbar(.hidden, for: .navigationBar)
        .preference(key: HideDiscoveryTabs.self, value: true)
        .onAppear { if vm.submitted == nil { focused = true } }
        .sheet(isPresented: $showsFilters) {
            FiltersSheet(category: vm.category, region: vm.region, sort: vm.sort) { category, region, sort in
                vm.applyFilters(category: category, region: region, sort: sort)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .presentationCornerRadius(28)
        }
    }

    // MARK: Search bar

    private var searchBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
                TextField("Search activities or places", text: $vm.query)
                    .focused($focused)
                    .submitLabel(.search)
                    .autocorrectionDisabled()
                    .onSubmit { run(vm.query) }
                if !vm.query.isEmpty {
                    Button {
                        vm.clearQuery()
                        focused = true
                    } label: {
                        Image(systemName: "xmark").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                            .frame(width: 32, height: 44)
                    }
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 48)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12)
                .stroke(focused ? Color.dTeal : Color(.separator), lineWidth: focused ? 1.5 : 1))

            if vm.submitted != nil && !vm.results.isEmpty {
                Button { showsFilters = true } label: {
                    Image(systemName: "slider.horizontal.3").font(.headline).foregroundStyle(.white)
                        .frame(width: 48, height: 48)
                        .background(Color.dTeal, in: RoundedRectangle(cornerRadius: 12))
                }
                .accessibilityLabel("Filters")
            } else {
                Button("Cancel") { dismiss() }
                    .font(.subheadline).foregroundStyle(Color.dTeal)
                    .frame(minHeight: 44)
            }
        }
    }

    private func run(_ text: String) {
        vm.search(text)
        focused = false
    }

    // MARK: Suggestions (screen 1)

    private var suggestions: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !vm.recentSearches.isEmpty {
                HStack {
                    sectionTitle("Recent searches")
                    Spacer()
                    Button("Clear") { withAnimation { vm.clearRecents() } }
                        .font(.footnote).foregroundStyle(Color.dTeal)
                        .frame(minHeight: 44)
                }
                VStack(spacing: 0) {
                    ForEach(vm.recentSearches, id: \.self) { text in
                        HStack {
                            Button { run(text) } label: {
                                Label(text, systemImage: "clock")
                                    .foregroundStyle(Color.dNavy)
                                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Button { withAnimation { vm.removeRecent(text) } } label: {
                                Image(systemName: "xmark").font(.caption).foregroundStyle(.secondary)
                                    .frame(width: 44, height: 44)
                            }
                            .accessibilityLabel("Remove \(text)")
                        }
                        Divider()
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                sectionTitle("Popular in Bahrain")
                Text("Explore local experiences and places.").font(.footnote).foregroundStyle(.secondary)
            }
            .padding(.top, 6)
            SuggestionGrid(items: vm.popularSearches) { run($0) }

            sectionTitle("Browse by category").padding(.top, 10)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 14),
                                     count: textSize.isAccessibilitySize ? 1 : 3), spacing: 14) {
                ForEach(ActivityCategory.allCases) { category in
                    NavigationLink {
                        DiscoverView(category: category)
                    } label: {
                        VStack(spacing: 10) {
                            Image(category.categoryIcon).resizable().scaledToFit().frame(width: 48, height: 48)
                                .accessibilityHidden(true)
                            Text(category == .entertainment ? "Entertainment\n& Events" : category.rawValue)
                                .font(.caption.bold()).multilineTextAlignment(.center).foregroundStyle(Color.dNavy)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, minHeight: 100)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Results (screen 2)

    private func results(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            activeFilters
            Text("\(vm.results.count) result\(vm.results.count == 1 ? "" : "s") for \u{201C}\(text)\u{201D}")
                .font(.footnote).foregroundStyle(.secondary)
            ForEach(vm.results) { activity in
                NavigationLink {
                    ActivityDetailView(activity: activity)
                } label: {
                    ActivityCard(activity: activity)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var activeFilters: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                if let category = vm.category {
                    FilterChip(title: category.rawValue) { vm.category = nil }
                }
                if let region = vm.region {
                    FilterChip(title: region.rawValue) { vm.region = nil }
                }
                Button { showsFilters = true } label: {
                    Text("Sort: \(vm.sort.rawValue)").font(.caption.weight(.medium)).foregroundStyle(Color.dNavy)
                        .padding(.horizontal, 12).frame(minHeight: 36)
                        .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                        .overlay(Capsule().stroke(Color(.separator)))
                        .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens filters")
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: Empty state (screen 4)

    private func emptyState(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            if vm.hasFilters { activeFilters }
            VStack(spacing: 12) {
                Image(systemName: "location.slash").font(.title2).foregroundStyle(Color.dTeal)
                    .frame(width: 56, height: 56)
                    .background(Color.dLightTeal, in: Circle())
                    .accessibilityHidden(true)
                Text("No results found").font(.title2.bold()).foregroundStyle(Color.dNavy)
                    .accessibilityAddTraits(.isHeader)
                Text("We couldn\u{2019}t find \u{201C}\(text)\u{201D}. Try another word or remove some filters.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                Button("Clear filters") {
                    let hadFilters = vm.hasFilters
                    vm.clearFilters()
                    if !hadFilters { focused = true }
                }
                .font(.subheadline.bold()).foregroundStyle(.white)
                .padding(.horizontal, 26).frame(minHeight: 44)
                .background(Color.dTeal, in: RoundedRectangle(cornerRadius: 10))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)

            sectionTitle("Try searching for")
            SuggestionGrid(items: vm.emptySuggestions) { run($0) }
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title).font(.headline).foregroundStyle(Color.dNavy).accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Components

private struct FilterChip: View {
    let title: String
    let remove: () -> Void

    var body: some View {
        Button(action: remove) {
            HStack(spacing: 8) {
                Text(title)
                Image(systemName: "xmark").font(.caption2.bold())
            }
            .font(.caption.weight(.medium)).foregroundStyle(.white)
            .padding(.horizontal, 12).frame(minHeight: 36)
            .background(Color.dTeal, in: Capsule())
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Remove filter \(title)")
    }
}

private struct SuggestionGrid: View {
    let items: [String]
    let action: (String) -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: textSize.isAccessibilitySize ? 1 : 2),
                  alignment: .leading, spacing: 10) {
            ForEach(items, id: \.self) { text in
                Button { action(text) } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "chart.line.uptrend.xyaxis").font(.caption2).foregroundStyle(Color.dTeal)
                            .accessibilityHidden(true)
                        Text(text).font(.footnote.weight(.medium)).foregroundStyle(Color.dNavy).lineLimit(1)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12).frame(minHeight: 44)
                    .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                    .overlay(Capsule().stroke(Color(.separator)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Search for \(text)")
            }
        }
    }
}

// MARK: - Filters sheet (screen 3)

struct FiltersSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var category: ActivityCategory?
    @State private var region: Region?
    @State private var sort: SearchSort
    let apply: (ActivityCategory?, Region?, SearchSort) -> Void

    init(category: ActivityCategory?, region: Region?, sort: SearchSort,
         apply: @escaping (ActivityCategory?, Region?, SearchSort) -> Void) {
        _category = State(initialValue: category)
        _region = State(initialValue: region)
        _sort = State(initialValue: sort)
        self.apply = apply
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Filters").font(.title2.bold()).foregroundStyle(Color.dNavy).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Reset") { category = nil; region = nil; sort = .nearest }
                    .font(.subheadline).foregroundStyle(Color.dTeal).frame(minHeight: 44)
            }
            .padding(.top, 28)

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    heading("Category").padding(.top, 18)
                    ViewThatFits(in: .horizontal) {
                        categoryChips
                        ScrollView(.horizontal) { categoryChips }.scrollIndicators(.hidden)
                    }

                    heading("Region").padding(.top, 6)
                    VStack(spacing: 0) {
                        radioRow("All regions", selected: region == nil) { region = nil }
                        ForEach(Region.allCases) { option in
                            radioRow(option.rawValue, selected: region == option) { region = option }
                        }
                    }

                    heading("Sort by").padding(.top, 6)
                    HStack(spacing: 8) {
                        ForEach(SearchSort.allCases) { option in
                            Button { sort = option } label: {
                                Text(option.rawValue).font(.footnote.weight(.medium))
                                    .foregroundStyle(sort == option ? Color.white : Color.dNavy)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                                    .background(sort == option ? Color.dTeal : Color(.secondarySystemGroupedBackground),
                                                in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(sort == option ? .isSelected : [])
                        }
                    }
                }
            }

            Button {
                apply(category, region, sort)
                dismiss()
            } label: {
                Text("Show Results").font(.headline).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(Color.dTeal, in: RoundedRectangle(cornerRadius: 12))
            }
            .buttonStyle(.plain)
            .padding(.vertical, 12)
        }
        .padding(.horizontal, 22)
    }

    private var categoryChips: some View {
        HStack(spacing: 8) {
            chip("All", selected: category == nil) { category = nil }
            ForEach(ActivityCategory.allCases) { option in
                chip(option.rawValue, selected: category == option) { category = option }
            }
        }
    }

    private func heading(_ title: String) -> some View {
        Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Color.dNavy)
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.footnote.weight(.medium))
                .foregroundStyle(selected ? Color.white : Color.dNavy)
                .padding(.horizontal, 14).frame(minHeight: 44)
                .background(selected ? Color.dTeal : Color(.secondarySystemGroupedBackground), in: Capsule())
                .overlay(Capsule().stroke(selected ? Color.clear : Color(.separator)))
        }
        .buttonStyle(.plain)
        .fixedSize()
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func radioRow(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                HStack {
                    Text(title).font(.subheadline).foregroundStyle(Color.dNavy)
                    Spacer()
                    ZStack {
                        Circle().stroke(selected ? Color.dTeal : Color(.separator), lineWidth: 1.5)
                            .frame(width: 20, height: 20)
                        if selected { Circle().fill(Color.dTeal).frame(width: 10, height: 10) }
                    }
                    .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                Divider()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview("Search") { NavigationStack { SearchView() } }
#Preview("Filters") { FiltersSheet(category: .entertainment, region: .southern, sort: .nearest) { _, _, _ in } }
