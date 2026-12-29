// Diratna – Shared cards, chips and headers

import SwiftUI

/// Item picture: the Cloudinary photo, a photo from the app, or a drawing with the item's symbol.
/// Every screen (Home, Search, Details, Bookings, Saved) uses this view, so an item always shows the
/// same picture everywhere. A photo added to the app as "item_<id>" is picked up by itself.
/// The photo is an overlay, so a wide photo is cropped and never stretches the card.
struct ItemThumb: View {
    let item: Item
    var corner: CGFloat = 14

    var body: some View {
        LinearGradient(colors: [item.category.color.opacity(0.85), item.category.color],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay { Image(item.category.illustration).resizable().scaledToFill().opacity(0.35) }
            .overlay {
                Image(systemName: item.symbol)
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(item.category.tint)
            }
            .overlay { photo }
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            // Clipping only hides the part of a photo outside the frame; SwiftUI would still count taps there.
            // The tap shape keeps taps inside the picture you can see.
            .contentShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .accessibilityHidden(true)
    }

    /// The organizer's photo from the internet, or the photo from the app.
    @ViewBuilder
    private var photo: some View {
        if let urlString = item.imageURL, let url = URL(string: urlString) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image): image.resizable().scaledToFill()
                case .failure: appPhoto // the photo did not load: the app's picture instead of an empty box
                default: ProgressView().tint(item.category.tint)
                }
            }
        } else {
            appPhoto
        }
    }

    /// The item's picture inside the app; with none, the drawing underneath shows.
    @ViewBuilder
    private var appPhoto: some View {
        if let name = Self.appPhotoName(for: item) {
            Image(name).resizable().scaledToFill()
        }
    }

    /// The item's picture inside the app: its own photo, a photo added for it as "item_<id>" (which
    /// replaces a drawing such as "illustration_kayak"), then its drawing. Nil when there is none.
    static func appPhotoName(for item: Item) -> String? {
        if let name = item.photoName, !name.hasPrefix("illustration_"), AppAsset.exists(name) { return name }
        let own = "item_" + item.id
        if AppAsset.exists(own) { return own }
        if let name = item.photoName, AppAsset.exists(name) { return name }
        return nil
    }
}

/// Remembers which photos are in the app's asset catalog, so each name is looked up only once.
enum AppAsset {
    private static var known: [String: Bool] = [:]

    static func exists(_ name: String) -> Bool {
        if let answer = known[name] { return answer }
        let answer = UIImage(named: name) != nil
        known[name] = answer
        return answer
    }
}

/// A photo from the internet that fills its frame, with a grey placeholder while it loads.
struct RemotePhoto: View {
    let urlString: String

    var body: some View {
        Color.clear
            .overlay {
                if let url = URL(string: urlString) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image.resizable().scaledToFill()
                        case .failure:
                            // The photo did not load: show a quiet placeholder instead of spinning forever.
                            Rectangle().fill(Theme.line)
                                .overlay { Image(systemName: "photo").font(.system(size: 22)).foregroundStyle(Theme.muted) }
                        default:
                            Rectangle().fill(Theme.line).overlay { ProgressView() }
                        }
                    }
                }
            }
            .clipped()
            .contentShape(Rectangle())   // taps count only inside the frame, not on the hidden part of the photo
            .accessibilityHidden(true)
    }
}

/// Listing photos the user can swipe through, with a "2 / 5" counter (F8). The first photo is the cover.
struct ListingPhotoGallery: View {
    let urls: [String]
    var showsCoverTag = true
    @State private var page = 0

    var body: some View {
        TabView(selection: $page) {
            ForEach(Array(urls.enumerated()), id: \.offset) { index, urlString in
                RemotePhoto(urlString: urlString).tag(index)
            }
        }
        .tabViewStyle(.page(indexDisplayMode: .never))
        .overlay(alignment: .topLeading) {
            if showsCoverTag && page == 0 && urls.count > 1 {
                CategoryTag(text: L.t("الغلاف", "Cover"), color: Theme.tealDark).padding(10)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if urls.count > 1 {
                Text(L.code("\(page + 1) / \(urls.count)"))
                    .font(.app(12, .semibold))
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(.black.opacity(0.55), in: Capsule())
                    .foregroundStyle(.white)
                    .padding(10)
            }
        }
        .accessibilityHidden(true)
        // For VoiceOver the gallery is one control: its value is "Photo 2 of 5" and a swipe up or down changes the photo.
        .overlay {
            Color.clear
                .allowsHitTesting(false)   // finger swipes still reach the photos underneath
                .accessibilityElement()
                .accessibilityLabel(L.t("صور الإعلان", "Listing photos"))
                .accessibilityValue(L.t("صورة \(page + 1) من \(urls.count)", "Photo \(page + 1) of \(urls.count)"))
                .accessibilityAdjustableAction { direction in
                    if direction == .increment { page = min(page + 1, urls.count - 1) }
                    if direction == .decrement { page = max(page - 1, 0) }
                }
        }
    }
}

/// Small coloured badge, e.g. "Happening now" or "Only 3 seats left".
struct StatusBadge: View {
    let text: String
    var live: Bool = false

    var body: some View {
        HStack(spacing: 5) {
            if live { Circle().fill(Theme.success).frame(width: 6, height: 6) }
            Text(text)
        }
        .font(.app(11, .semibold))
        .padding(.horizontal, 9).padding(.vertical, 4)
        .background(live ? Theme.success.opacity(0.12) : Theme.gold.opacity(0.18), in: Capsule())
        .foregroundStyle(live ? Theme.successText : Theme.goldText)
    }
}

/// White text on the category colour.
struct CategoryTag: View {
    let text: String
    let color: Color
    var body: some View {
        Text(text)
            .font(.app(11, .semibold))
            .padding(.horizontal, 9).padding(.vertical, 3)
            .background(color, in: Capsule())
            .foregroundStyle(.white)
    }
}

/// Horizontal list row used in Explore, Saved and search results.
struct ItemRow: View {
    let item: Item
    @Environment(\.dynamicTypeSize) private var textSize
    /// Very large text gets extra lines instead of being cut off.
    private var lines: Int { textSize.isAccessibilitySize ? 3 : 1 }

    var body: some View {
        HStack(spacing: 12) {
            ItemThumb(item: item)
                .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    CategoryTag(text: item.group ?? item.category.title, color: item.category.color)
                    if let status = item.status { StatusBadge(text: status.text, live: status.live) }
                }
                Text(item.title)
                    .font(.app(15, .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(lines)
                Label(item.place, systemImage: "mappin")
                    .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(lines)
                HStack {
                    Text(item.priceText).font(.app(14, .bold)).foregroundStyle(item.category.textColor)
                    Spacer()
                    if item.rating > 0 {
                        Label(String(format: "%.1f", item.rating), systemImage: "star.fill")
                            .font(.app(12)).foregroundStyle(Theme.muted)
                            .labelStyle(.titleAndIcon)
                    }
                }
            }
        }
        .padding(10)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// Vertical card used in horizontal carousels and grid view.
struct ItemCard: View {
    let item: Item
    var width: CGFloat? = 220
    @Environment(\.dynamicTypeSize) private var textSize
    /// Very large text gets extra lines instead of being cut off.
    private var lines: Int { textSize.isAccessibilitySize ? 3 : 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ItemThumb(item: item, corner: 0)
                .frame(height: 120)
                .overlay(alignment: .topLeading) {
                    if let status = item.status {
                        StatusBadge(text: status.text, live: status.live)
                            .background(Theme.card, in: Capsule())
                            .padding(8)
                    }
                }
            VStack(alignment: .leading, spacing: 5) {
                CategoryTag(text: item.group ?? item.category.title, color: item.category.color)
                Text(item.title).font(.app(14, .semibold)).foregroundStyle(Theme.ink).lineLimit(lines)
                Label(item.area, systemImage: "mappin").font(.app(12)).foregroundStyle(Theme.muted).lineLimit(lines)
                HStack {
                    Text(item.priceText).font(.app(13, .bold)).foregroundStyle(item.category.textColor)
                    Spacer()
                    if item.rating > 0 {
                        Label(String(format: "%.1f", item.rating), systemImage: "star.fill").font(.app(11)).foregroundStyle(Theme.muted)
                    }
                }
            }
            .padding([.horizontal, .bottom], 11)
        }
        .frame(width: width)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// Section title with an optional "See all" link.
struct SectionHeader<Destination: View>: View {
    let title: String
    @ViewBuilder var destination: () -> Destination

    var body: some View {
        HStack {
            Text(title).font(.app(18, .bold)).foregroundStyle(Theme.ink)
            Spacer()
            NavigationLink(destination: destination) {
                Text(L.t("عرض الكل", "See all"))
                    .font(.app(13))
                    .underline()
                    .frame(minHeight: 44)
                    .foregroundStyle(Theme.muted)
            }
        }
        .padding(.horizontal)
    }
}

/// Square category tile like the reference design (deep colour + light icon).
struct CategoryTile: View {
    let category: ItemCategory
    /// Grows with the text size, so long names are not split.
    @ScaledMetric private var labelWidth = 80.0
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: category.icon)
                .font(.system(size: 26, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 80, height: 80)
                .background {
                    Image(category.photo).resizable().scaledToFill()
                        .overlay { category.color.opacity(0.62) }
                }
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .shadow(color: .black.opacity(0.15), radius: 6, y: 4)
            Text(category.title)
                .font(.app(12, .medium))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(width: labelWidth)
        }
    }
}

/// Five stars filled up to the rating.
struct StarsView: View {
    let rating: Double
    var size: CGFloat = 12
    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { i in
                Image(systemName: Double(i) <= rating.rounded() ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(Theme.gold)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.t("\(String(format: "%.1f", rating)) من 5", "\(String(format: "%.1f", rating)) out of 5"))
    }
}

/// Pill-shaped selectable chip.
struct Chip: View {
    let title: String
    var icon: String? = nil
    let selected: Bool
    var color: Color = Theme.teal
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon { Image(systemName: icon).font(.system(size: 13)) }
                Text(title).font(.app(13, .medium))
            }
            .padding(.horizontal, 14).padding(.vertical, 8)
            .frame(minHeight: 44)
            .background(selected ? color : Theme.card, in: Capsule())
            .overlay(Capsule().stroke(selected ? color : Theme.line, lineWidth: 1.2))
            .foregroundStyle(selected ? .white : Theme.ink)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Coloured page header used for category screens.
struct CategoryHeader: View {
    let category: ItemCategory
    let count: Int

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: category.icon)
                .font(.system(size: 24))
                .foregroundStyle(category.tint)
                .frame(width: 52, height: 52)
                .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 15))
            VStack(alignment: .leading, spacing: 3) {
                Text(category.title).font(.app(24, .bold))
                Text(L.line("\(count) \(category.unit)", category.subtitle)).font(.app(12)).opacity(0.85)
            }
            Spacer()
        }
        .foregroundStyle(.white)
        .padding(18)
        .background(alignment: .bottomTrailing) {
            Image(systemName: category.icon)
                .font(.system(size: 130, weight: .ultraLight))
                .foregroundStyle(category.tint.opacity(0.15))
                .offset(x: 20, y: 30)
        }
        .background(category.color)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    }
}

/// Message shown when a list is empty.
struct EmptyStateView: View {
    let icon: String
    let title: String
    var message: String? = nil
    /// A drawing shown instead of the icon.
    var illustration: String? = nil
    var body: some View {
        ContentUnavailableView {
            if let illustration {
                VStack(spacing: 14) {
                    Image(illustration).resizable().scaledToFill()
                        .frame(width: 220, height: 143)
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .accessibilityHidden(true)
                    Text(title)
                }
            } else {
                Label(title, systemImage: icon)
            }
        } description: {
            if let message { Text(message) }
        }
        .font(.app(15))
    }
}

/// Lays children in rows and starts a new row when there is no room left.
struct WrapLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            widest = max(widest, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(widest, width), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

extension View {
    /// A sheet does not take the app's right-to-left direction from the screen that opens it,
    /// so each sheet sets the direction again on its own content.
    func appLayoutDirection() -> some View {
        environment(\.layoutDirection, L.isArabic ? .rightToLeft : .leftToRight)
    }
}
