// Diratna – Tabs and shared navigation

import SwiftUI

/// The tabs of the app. Sprint 4: organizers have their own tabs. Visitors and the admin share the
/// visitor's tabs; the admin panel is on the admin's Profile. iPad can also show the tabs as a sidebar.
struct MainTabView: View {
    @Environment(SessionViewModel.self) private var session

    var body: some View {
        Group {
            switch session.appMode {
            case .visitor: VisitorTabs()
            case .organizer: OrganizerTabs()
            }
        }
        // Another account type starts on its first tab.
        .id(session.appMode)
    }
}

/// Visitors and the admin: browse, pick, book and keep points.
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

/// Organizers: their dashboard, a new listing, their listings and their account.
/// Final polish: a community host's third tab is "My communities", not the provider's "My listings".
private struct OrganizerTabs: View {
    enum TabID: Hashable { case dashboard, add, listings, profile }
    @Environment(SessionViewModel.self) private var session
    @State private var selection: TabID = .dashboard

    private var isHost: Bool { session.user?.type == .host }

    var body: some View {
        TabView(selection: $selection) {
            Tab(L.t("لوحتي", "Dashboard"), systemImage: "chart.bar", value: TabID.dashboard) {
                NavigationStack { ProviderDashboardView().appDestinations() }
            }
            Tab(isHost ? L.t("أضف تجمعاً", "Add meetup") : L.t("أضف إعلاناً", "Add listing"),
                systemImage: "plus.circle", value: TabID.add) {
                NavigationStack { AddListingTab { selection = .listings }.appDestinations() }
            }
            Tab(isHost ? L.t("مجتمعاتي", "My communities") : L.t("إعلاناتي", "My listings"),
                systemImage: isHost ? "person.3" : "doc.text", value: TabID.listings) {
                NavigationStack {
                    Group {
                        if isHost { MyCommunitiesView() } else { MyRequestsView() }
                    }
                    .appDestinations()
                }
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
