// Builds the home dashboard and links into discovery and activity details.
import SwiftUI

struct HomeView: View {
    @State private var vm = HomeViewModel()
    @AppStorage("diratna.interests") private var interests = ""
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var textSize
    var onShowEvents: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                HStack {
                    Image("Logo").resizable().scaledToFit().frame(width: 36)
                        .accessibilityLabel("Diratna")
                    Spacer()
                    Label("\(vm.xp) XP", systemImage: "star.fill")
                        .font(.subheadline.bold()).foregroundStyle(Color.dNavy)
                        .padding(.horizontal, 12).padding(.vertical, 8)
                        .background(Color.dLightTeal, in: Capsule())
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("Marhaba Hussain,").font(.system(.title3, design: .serif)).italic().foregroundStyle(Color.dTeal)
                    Text("Where to today?").font(.system(.largeTitle, design: .serif).bold()).foregroundStyle(Color.dNavy)
                        .accessibilityAddTraits(.isHeader)
                }
                banner
                sectionTitle("Explore Categories")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: textSize.isAccessibilitySize ? 1 : 3)) {
                    ForEach(ActivityCategory.allCases) { category in
                        NavigationLink {
                            DiscoverView(category: category)
                        } label: {
                            VStack(spacing: 8) {
                                Image(category.categoryIcon).resizable().scaledToFit().frame(width: 56, height: 56)
                                    .accessibilityHidden(true)
                                Text(category.rawValue).font(.caption.bold()).foregroundStyle(.primary)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(7)
                            .frame(maxWidth: .infinity, minHeight: 76)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }
                HStack {
                    sectionTitle("Recommended for You")
                    Spacer()
                    Button {
                        // AI planner is Abbas's feature.
                    } label: {
                        Label("Plan with AI", systemImage: "sparkles")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .frame(minHeight: 44)
                            .background(Color.dTeal, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: sizeClass == .regular ? 2 : 1)) {
                    ForEach(vm.recommendations(from: interests)) { activity in
                        NavigationLink {
                            ActivityDetailView(activity: activity)
                        } label: {
                            ZStack(alignment: .bottomLeading) {
                                ActivityPhoto(imageName: activity.imageName,
                                              height: textSize.isAccessibilitySize ? 320 : 220,
                                              symbol: activity.category.symbol)
                                LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .center, endPoint: .bottom)
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(activity.category.rawValue.uppercased())
                                        .font(.caption.bold())
                                        .padding(.horizontal, 10).padding(.vertical, 5)
                                        .background(Color.dTeal, in: Capsule())
                                    Spacer()
                                    HStack {
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(activity.name).font(.title2.bold())
                                            Label(activity.location, systemImage: "mappin").font(.subheadline)
                                        }
                                        Spacer()
                                        Image(systemName: "arrow.right")
                                            .foregroundStyle(Color.dTeal)
                                            .frame(width: 44, height: 44)
                                            .background(.white, in: Circle())
                                            .accessibilityHidden(true)
                                    }
                                }
                                .foregroundStyle(.white)
                                .padding(16)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 24))
                        }
                        .buttonStyle(.plain)
                    }
                }
                HStack {
                    sectionTitle("Upcoming Events")
                    Spacer()
                    Button("See all", action: onShowEvents).font(.subheadline.bold()).frame(minWidth: 44, minHeight: 44)
                }
                ForEach(vm.events) { event in
                    HStack(spacing: 12) {
                        ActivityPhoto(imageName: event.imageName, height: 48, cornerRadius: 10,
                                      symbol: "calendar").frame(width: 48)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(event.title).font(.subheadline.bold())
                            Text(event.venue).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(event.date).font(.caption.bold()).foregroundStyle(Color.dTeal)
                    }
                    .padding(10)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(20)
            .padding(.bottom, 140)
            .frame(maxWidth: 950)
            .frame(maxWidth: .infinity)
        }
        .wavesBackground(pageColor: .dCream)
        .tint(.dTeal)
    }

    private var banner: some View {
        ZStack(alignment: .bottomLeading) {
            ActivityPhoto(imageName: "home_banner_fort", height: textSize.isAccessibilitySize ? 390 : 255,
                          symbol: "building.columns")
            LinearGradient(colors: [.black.opacity(0.66), .clear], startPoint: .leading, endPoint: .trailing)
            VStack(alignment: .leading, spacing: 6) {
                Label("Bahrain Fort", systemImage: "mappin").font(.caption.bold())
                Text("Discover Bahrain").font(.title2.bold())
                Text("Explore activities, heritage, and events across the Kingdom.").font(.subheadline)
                NavigationLink {
                    DiscoverView()
                } label: {
                    Label("Explore Now", systemImage: "arrow.right")
                        .font(.subheadline.bold())
                        .padding(.horizontal, 12)
                        .frame(minHeight: 44)
                        .foregroundStyle(Color.dTeal)
                        .background(.white, in: Capsule())
                }
            }
            .foregroundStyle(.white)
            .padding(20)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func sectionTitle(_ title: String) -> some View {
        HStack(spacing: 8) {
            Capsule().fill(Color.dTeal).frame(width: 4, height: 18).accessibilityHidden(true)
            Text(title).font(.headline).foregroundStyle(Color.dNavy)
        }
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview { NavigationStack { HomeView() } }
