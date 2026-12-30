// Diratna – Tabs and shared navigation

import SwiftUI

/// The tabs of the app. Final polish: everyone explores with the same tabs — visitors, the admin
/// and organizers alike. An organizer's work tools (listings, dashboard) live on their Profile,
/// and the admin panel on the admin's Profile. iPad can also show the tabs as a sidebar.
struct MainTabView: View {
    @Environment(SessionViewModel.self) private var session

    var body: some View {
        VisitorTabs()
            // Another account starts on its first tab.
            .id(session.user?.id)
    }
}

/// Everyone: browse, pick, book and keep points.
private struct VisitorTabs: View {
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
            Tab(L.t("اختر لي", "Pick for me"), systemImage: "dice", value: TabID.pick) {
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
