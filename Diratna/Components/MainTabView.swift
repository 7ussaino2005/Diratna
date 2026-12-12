// Diratna – Tabs and shared navigation

import SwiftUI

/// Lets a screen hide the tab bar. Used by the Search and Discover screens.
struct HideDiscoveryTabs: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// The tabs of the app. iPad can also show them as a sidebar.
struct MainTabView: View {
    /// Identifies each tab.
    enum TabID: Hashable { case home, categories, search, profile }
    @State private var selection: TabID = .home
    @State private var hidesTabs = false

    var body: some View {
        TabView(selection: $selection) {
            Tab(L.t("الرئيسية", "Home"), systemImage: "house", value: TabID.home) {
                NavigationStack { HomeView().appDestinations() }
            }
            Tab(L.t("الأقسام", "Categories"), systemImage: "square.grid.2x2", value: TabID.categories) {
                NavigationStack { CategoriesView().appDestinations() }
            }
            Tab(L.t("بحث", "Search"), systemImage: "magnifyingglass", value: TabID.search) {
                NavigationStack { DiscoverView() } // opens SearchView (F3)
                    .onPreferenceChange(HideDiscoveryTabs.self) { hidesTabs = $0 }
                    .toolbarVisibility(hidesTabs ? .hidden : .automatic, for: .tabBar)
            }
            Tab(L.t("حسابي", "Profile"), systemImage: "person", value: TabID.profile) {
                ProfileView() // F6
            }
        }
        .tabViewStyle(.sidebarAdaptable)
    }
}

/// Registers the navigation destinations used everywhere.
struct AppDestinations: ViewModifier {
    /// Adds the item and category destinations.
    func body(content: Content) -> some View {
        content
            .navigationDestination(for: Item.self) { ItemDetailView(itemID: $0.id) }
            .navigationDestination(for: ItemCategory.self) { CategoryItemsView(category: $0) }
    }
}

extension View {
    /// Lets any screen in this stack open an item or a category.
    func appDestinations() -> some View { modifier(AppDestinations()) }
}
