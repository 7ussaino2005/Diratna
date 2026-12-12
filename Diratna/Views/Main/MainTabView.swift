// Diratna – Tabs and shared navigation

import SwiftUI

/// The five tabs of the app. iPad can also show them as a sidebar.
struct MainTabView: View {
    /// Identifies each tab.
    enum TabID: Hashable { case home, categories, pick, bookings, profile }
    @State private var selection: TabID = .home

    var body: some View {
        TabView(selection: $selection) {
            Tab(L.t("الرئيسية", "Home"), systemImage: "house", value: TabID.home) {
                NavigationStack { HomeView().appDestinations() }
            }
            Tab(L.t("الأقسام", "Categories"), systemImage: "square.grid.2x2", value: TabID.categories) {
                NavigationStack { CategoriesView().appDestinations() }
            }
            Tab(L.t("اختار لي", "Pick for me"), systemImage: "dice", value: TabID.pick) {
                NavigationStack { LuckyPickView().appDestinations() }
            }
            Tab(L.t("حجوزاتي", "Bookings"), systemImage: "calendar", value: TabID.bookings) {
                NavigationStack { MyBookingsView().appDestinations() }
            }
            Tab(L.t("حسابي", "Profile"), systemImage: "person", value: TabID.profile) {
                NavigationStack { ProfileView().appDestinations() }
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
            .navigationDestination(for: ItemCategory.self) { ExploreView(category: $0) }
    }
}

extension View {
    /// Lets any screen in this stack open an item or a category.
    func appDestinations() -> some View { modifier(AppDestinations()) }
}
