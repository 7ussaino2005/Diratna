// Diratna – F2 · Categories and the items of one category

import SwiftUI

/// The five categories as photo cards: one wide card, then two in a row.
struct CategoriesView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var textSize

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
            Text(L.line("\(count) \(category.unit)")).font(.app(12, .medium)).opacity(0.9)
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

/// Every item of one category. Sorting and filters belong to F3.
struct CategoryItemsView: View {
    let category: ItemCategory
    @Environment(CatalogViewModel.self) private var catalog

    var body: some View {
        let items = catalog.items(in: category)
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                CategoryHeader(category: category, count: items.count)
                ForEach(items) { item in
                    NavigationLink(value: item) { ItemRow(item: item) }.buttonStyle(.plain)
                }
                if items.isEmpty {
                    EmptyStateView(icon: category.icon, title: L.t("ما في شي للحين", "Nothing here yet"))
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Theme.bg)
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}
