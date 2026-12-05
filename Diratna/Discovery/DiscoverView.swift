// Shows the adaptive discovery catalogue and its four category filters.
import SwiftUI

struct DiscoverView: View {
    @State private var vm = DiscoverViewModel()
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var textSize

    init(category: ActivityCategory? = nil) {
        _vm = State(initialValue: DiscoverViewModel(category: category))
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14), count: sizeClass == .regular && !textSize.isAccessibilitySize ? 2 : 1)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Spacer()
                    Label("350 XP", systemImage: "star.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(Color.dTeal)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Color.dLightTeal, in: Capsule())
                }
                Text("Discover").font(.largeTitle.bold()).foregroundStyle(Color.dNavy)
                    .accessibilityAddTraits(.isHeader)
                Text("Find things to do across Bahrain").foregroundStyle(.secondary)
                NavigationLink {
                    SearchView()
                } label: {
                    Label("Search activities or places", systemImage: "magnifyingglass")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                        .padding(.horizontal, 12)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Search activities or places")
                ViewThatFits(in: .horizontal) {
                    filters.fixedSize(horizontal: true, vertical: false)
                    ScrollView(.horizontal) { filters }
                        .scrollIndicators(.hidden)
                }
                Label {
                    Text("Popular Activities").font(.headline)
                } icon: {
                    Capsule().fill(Color.dTeal).frame(width: 4, height: 18)
                        .accessibilityHidden(true)
                }
                .accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(vm.activities) { activity in
                        HStack(alignment: .top, spacing: 0) {
                            NavigationLink(value: activity) { ActivityCard(activity: activity) }
                                .buttonStyle(.plain)
                            ActivityBookmarkButton(activityID: activity.id)
                        }
                        .padding(.trailing, 4)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
            .padding(20)
            .padding(.bottom, 140)
            .frame(maxWidth: 950)
            .frame(maxWidth: .infinity)
        }
        .wavesBackground(pageColor: pageColor)
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(for: Activity.self) { ActivityDetailView(activity: $0) }
    }

    private var pageColor: Color {
        let light: UIColor
        switch vm.category {
        case .none: light = UIColor(white: 238/255, alpha: 1)
        case .entertainment: light = .white
        case .heritage: light = UIColor(red: 251/255, green: 232/255, blue: 232/255, alpha: 1)
        case .lifeSkills: light = UIColor(red: 253/255, green: 240/255, blue: 231/255, alpha: 1)
        }
        return Color(UIColor { $0.userInterfaceStyle == .dark ? .systemBackground : light })
    }

    private var filters: some View {
        HStack(spacing: 6) {
            chip("All", category: nil)
            ForEach(ActivityCategory.allCases) { category in
                chip(category == .entertainment ? "Entertainment\n& Events" : category.rawValue,
                     category: category)
            }
        }
    }

    private func chip(_ title: String, category: ActivityCategory?) -> some View {
        let selected = vm.category == category
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) { vm.category = category }
        } label: {
            Text(title).font(.footnote.bold())
                .multilineTextAlignment(.center)
                .padding(.horizontal, 9)
                .frame(minWidth: 44, minHeight: 44)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(selected ? Color.dTeal : Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

#Preview("All") { NavigationStack { DiscoverView() } }
#Preview("Entertainment") { NavigationStack { DiscoverView(category: .entertainment) } }
#Preview("Heritage") { NavigationStack { DiscoverView(category: .heritage) } }
#Preview("Life Skills") { NavigationStack { DiscoverView(category: .lifeSkills) } }
