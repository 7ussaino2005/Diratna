// Presents the selected activity using the prototype’s photo and overlapping detail sheet.
import SwiftUI

struct ActivityDetailView: View {
    let activity: Activity

    private struct Detail {
        let photo: String
        let region: String
        let reviews: String
        let facts: [(String, String)]
        let description: String
    }

    private var detail: Detail? {
        switch activity.imageName {
        case "home_horse_riding":
            Detail(photo: "horse_riding_detail", region: "Southern Governorate", reviews: "4.7 (126 reviews)",
                   facts: [("Best time", "Evenings"), ("Suitable ages", "9 years & up"), ("Region", "Southern")],
                   description: "Ride along Bahrain’s coast with trained guides and calm horses. A relaxing outdoor experience for beginners and experienced riders.")
        case "plumbing_basics":
            Detail(photo: "plumbing_basics_detail", region: "Northern Governorate", reviews: "No reviews yet",
                   facts: [("Duration", "2 hours"), ("Suitable ages", "16 years & up"), ("When", "Weekends")],
                   description: "Learn how to fix common problems at home, like leaking taps, blocked sinks and running toilets. A certified plumber guides you step by step, and all tools are provided. Perfect for beginners who want to save time and money.")
        default:
            nil
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: -24) {
                ActivityPhoto(imageName: detail?.photo ?? activity.imageName, height: 380,
                              cornerRadius: 0, symbol: activity.category.symbol)
                VStack(alignment: .leading, spacing: 16) {
                    HStack(alignment: .top) {
                        Text(activity.category.rawValue.uppercased())
                            .font(.caption.bold()).foregroundStyle(activity.category.accent)
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(activity.category.accent.opacity(0.12), in: Capsule())
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text(activity.formattedPrice).font(.title2.bold()).foregroundStyle(Color.dTeal)
                            Text("per person").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Text(activity.name).font(.largeTitle.bold()).foregroundStyle(Color.dNavy)
                        .accessibilityAddTraits(.isHeader)
                    ViewThatFits(in: .horizontal) {
                        HStack { location; Spacer(); rating }
                        VStack(alignment: .leading, spacing: 8) { location; rating }
                    }
                    if let detail {
                        ViewThatFits(in: .horizontal) {
                            HStack(spacing: 8) { facts(detail) }
                            VStack(spacing: 8) { facts(detail) }
                        }
                    }
                    Text("About").font(.title3.bold()).accessibilityAddTraits(.isHeader)
                    Text(detail?.description ?? activity.description).foregroundStyle(.secondary)
                    if let detail {
                        Text("Location").font(.headline).accessibilityAddTraits(.isHeader)
                        HStack(spacing: 12) {
                            ActivityPhoto(imageName: "map_thumbnail", height: 60, cornerRadius: 10)
                                .frame(width: 70)
                            VStack(alignment: .leading) {
                                Text(activity.location).font(.subheadline.bold())
                                Text(detail.region).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(Color(.separator)) }
                    }
                }
                .padding(20)
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .background(Color(.systemBackground), in: UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32))
            }
        }
        .background(Color(.systemBackground))
        .overlay(alignment: .topLeading) { AuthBackButton().padding(.leading, 16).padding(.top, 8) }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 12) {
                ActivityBookmarkButton(activityID: activity.id)
                Button("Book Now") {
                    // Booking is Ali's feature.
                }
                .buttonStyle(DiratnaButtonStyle())
            }
            .padding(.horizontal, 20).padding(.vertical, 8)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
            .background(Color(.systemBackground))
        }
        .toolbar(.hidden, for: .navigationBar)
        .preference(key: HideDiscoveryTabs.self, value: true)
    }

    private var location: some View {
        Label(activity.location, systemImage: "mappin").font(.subheadline).foregroundStyle(.secondary)
    }

    private var rating: some View {
        Label(detail?.reviews ?? activity.rating.formatted(.number.precision(.fractionLength(1))),
              systemImage: "star.fill")
            .font(.caption.bold()).foregroundStyle(Color.dTeal)
    }

    private func facts(_ detail: Detail) -> some View {
        ForEach(detail.facts, id: \.0) { label, value in
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.caption).foregroundStyle(.secondary)
                Text(value).font(.caption.bold())
            }
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .padding(10)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
        }
    }
}

#Preview("Horse Riding") { NavigationStack { ActivityDetailView(activity: Activity.samples[0]) } }
#Preview("Plumbing Basics") {
    NavigationStack {
        if let plumbing = Activity.samples.first(where: { $0.imageName == "plumbing_basics" }) {
            ActivityDetailView(activity: plumbing)
        }
    }
}
