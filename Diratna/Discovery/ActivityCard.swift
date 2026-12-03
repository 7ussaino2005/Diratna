// Shows a discovery card and keeps activity photography proportional.
import SwiftUI

struct ActivityPhoto: View {
    let imageName: String
    let height: CGFloat
    var cornerRadius: CGFloat = 16
    var symbol = "photo"

    var body: some View {
        GeometryReader { geometry in
            if let image = UIImage(named: imageName) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: geometry.size.width, height: height)
            } else {
                Color.dLightTeal.overlay {
                    Image(systemName: symbol).font(.largeTitle).foregroundStyle(Color.dTeal)
                }
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .accessibilityHidden(true)
    }
}

struct ActivityCard: View {
    let activity: Activity

    var body: some View {
        HStack(spacing: 12) {
            ActivityPhoto(imageName: activity.imageName, height: 88, cornerRadius: 12,
                          symbol: activity.category.symbol)
                .frame(width: 88)
            VStack(alignment: .leading, spacing: 5) {
                Text(activity.category.rawValue.uppercased())
                    .font(.caption2.bold())
                    .foregroundStyle(Color.dNavy)
                    .padding(.horizontal, 6).padding(.vertical, 3)
                    .background(activity.category.accent.opacity(0.16), in: Capsule())
                Text(activity.name).font(.headline).foregroundStyle(Color.dNavy)
                Label(activity.location, systemImage: "mappin")
                    .font(.caption).foregroundStyle(.secondary)
                Text(activity.formattedPrice).font(.caption.bold()).foregroundStyle(Color.dTeal)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.footnote).foregroundStyle(.secondary)
                .accessibilityHidden(true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct ActivityBookmarkButton: View {
    let activityID: Activity.ID
    @AppStorage("diratna.savedActivities") private var savedActivities = ""

    private var savedIDs: Set<String> { Set(savedActivities.split(separator: "|").map(String.init)) }
    private var isSaved: Bool { savedIDs.contains(activityID) }

    var body: some View {
        Button {
            var updated = savedIDs
            if isSaved { updated.remove(activityID) }
            else { updated.insert(activityID) }
            savedActivities = updated.sorted().joined(separator: "|")
        } label: {
            Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.dNavy)
                .frame(width: 28, height: 28)
                .background(Color.dLightTeal, in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isSaved ? "Remove saved activity" : "Save activity")
        .accessibilityAddTraits(isSaved ? .isSelected : [])
    }
}

#Preview("Activity card") { ActivityCard(activity: Activity.samples[0]).padding() }
