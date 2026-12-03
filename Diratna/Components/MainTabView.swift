// Presents the prototype’s floating tabs above the discovery backgrounds.
import SwiftUI

struct HideDiscoveryTabs: PreferenceKey {
    static let defaultValue = false

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

struct MainTabView: View {
    private enum Destination: String, CaseIterable {
        case home = "Home"
        case search = "Search"
        case profile = "Profile"

        var symbol: String {
            switch self {
            case .home: "house.fill"
            case .search: "magnifyingglass"
            case .profile: "person"
            }
        }
    }

    @State private var selection = Destination.home
    @State private var showsEvents = false
    @State private var hidesTabs = false

    var body: some View {
        ZStack {
            NavigationStack {
                HomeView { showsEvents = true }
                    .navigationDestination(isPresented: $showsEvents) {
                        ContentUnavailableView("Events", systemImage: "calendar")
                    }
            }
            .opacity(selection == .home ? 1 : 0)
                .allowsHitTesting(selection == .home)
                .accessibilityHidden(selection != .home)
                .transformPreference(HideDiscoveryTabs.self) { if selection != .home { $0 = false } }
            NavigationStack { DiscoverView() }
                .opacity(selection == .search ? 1 : 0)
                .allowsHitTesting(selection == .search)
                .accessibilityHidden(selection != .search)
                .transformPreference(HideDiscoveryTabs.self) { if selection != .search { $0 = false } }
            NavigationStack {
                ContentUnavailableView("Profile", systemImage: "person.crop.circle")
            }
            .opacity(selection == .profile ? 1 : 0)
                .allowsHitTesting(selection == .profile)
                .accessibilityHidden(selection != .profile)
                .transformPreference(HideDiscoveryTabs.self) { if selection != .profile { $0 = false } }
        }
        .onPreferenceChange(HideDiscoveryTabs.self) { hidesTabs = $0 }
        .overlay(alignment: .bottom) {
            if !hidesTabs { tabBar }
        }
        .tint(.dTeal)
    }

    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(Destination.allCases, id: \.self) { tab in
                Button {
                    selection = tab
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.symbol).font(.system(size: 20, weight: .semibold))
                        Text(tab.rawValue).font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(selection == tab ? Color.dTeal : Color.secondary)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(selection == tab ? Color.dLightTeal : .clear, in: Capsule())
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tab.rawValue)
                .accessibilityAddTraits(selection == tab ? .isSelected : [])
            }
        }
        .padding(5)
        .background(Color(.systemBackground), in: Capsule())
        .shadow(color: .black.opacity(0.12), radius: 10, y: 3)
        .frame(maxWidth: 500)
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
    }
}

#Preview { MainTabView() }
