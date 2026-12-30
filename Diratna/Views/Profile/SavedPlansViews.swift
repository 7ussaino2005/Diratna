// Diratna – Final polish · Profile › My outing plans

import SwiftUI

/// Profile › My outing plans: the plans this account saved from "Plan your outing", newest first.
/// Each one opens with its stops, times and total, and can be shared or deleted.
struct SavedPlansView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var viewModel = SavedPlansViewModel()
    @State private var deleting: SavedPlan?

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                if let problem = viewModel.errorMessage {
                    Label(problem, systemImage: "exclamationmark.triangle")
                        .font(.app(13)).foregroundStyle(Theme.dangerText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                ForEach(viewModel.plans) { plan in
                    NavigationLink {
                        SavedPlanDetailView(plan: plan,
                                            onUpdate: { viewModel.update($0, uid: session.user?.id) },
                                            onDelete: { viewModel.delete(plan, uid: session.user?.id) })
                    } label: {
                        SavedPlanCard(plan: plan)
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        ShareLink(item: plan.shareText) {
                            Label(L.t("شارك الخطة", "Share the plan"), systemImage: "square.and.arrow.up")
                        }
                        Button(role: .destructive) { deleting = plan } label: {
                            Label(L.t("حذف الخطة", "Delete plan"), systemImage: "trash")
                        }
                    }
                }
            }
            .padding(16)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .overlay {
            if viewModel.plans.isEmpty {
                EmptyStateView(icon: "map", title: L.t("لا توجد خطط محفوظة بعد", "No saved plans yet"),
                               message: L.t("في «خطّط نزهتك» من الرئيسية، أعدّ خطة ثم اضغط «احفظ الخطة».",
                                            "In Plan your outing on Home, make a plan, then tap Save plan."))
            }
        }
        .navigationTitle(L.t("خططي للنزهات", "My outing plans"))
        .onAppear { viewModel.load(uid: session.user?.id) }
        .confirmationDialog(L.t("حذف هذه الخطة؟", "Delete this plan?"),
                            isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible, presenting: deleting) { plan in
            Button(L.t("حذف الخطة", "Delete plan"), role: .destructive) { viewModel.delete(plan, uid: session.user?.id) }
        } message: { _ in
            Text(L.t("ستُحذف من هذا الهاتف، ولا يمكن استرجاعها.", "It will be removed from this phone and can't be brought back."))
        }
    }
}

/// One saved plan in the list: its name, day and part of the day, the photos of its stops with their times, and the total.
private struct SavedPlanCard: View {
    let plan: SavedPlan

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(plan.title).font(.app(16, .bold)).lineLimit(2)
                    Text(plan.whenText).font(.app(12)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 8)
                Text(plan.totalText).font(.app(15, .bold)).foregroundStyle(Theme.tealText)
            }
            HStack(spacing: 10) {
                ForEach(plan.stops, id: \.itemId) { stop in
                    VStack(spacing: 4) {
                        SavedStopThumb(stop: stop, size: 64)
                        Text(Fmt.hour(stop.hour)).font(.app(11, .semibold)).foregroundStyle(Theme.tealText)
                    }
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.muted)
            }
            Text(stopNames).font(.app(12)).foregroundStyle(Theme.ink.opacity(0.8)).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.line(plan.title, plan.whenText, plan.groupText, plan.totalText, separator: L.t("، ", ", ")))
        .accessibilityHint(L.t("يفتح الخطة", "Opens the plan"))
    }

    /// The names of the stops in one line. The marks keep each name, in either language, in its own order.
    private var stopNames: String {
        (L.isArabic ? "\u{200F}" : "\u{200E}") + plan.stops.map { "\u{2068}\($0.title)\u{2069}" }.joined(separator: " · ")
    }
}

/// One saved plan: its stops on a timeline with their times and prices, the total, and Share and Delete.
/// Final polish: a paid stop that is still open can be booked and paid right here, and any stop
/// can be swapped for another place — the plan is saved again with its new total.
struct SavedPlanDetailView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var plan: SavedPlan
    let onUpdate: (SavedPlan) -> Void
    let onDelete: () -> Void
    @State private var confirmDelete = false
    @State private var booking: Item?
    @State private var swapping: SavedPlan.Stop?

    init(plan: SavedPlan, onUpdate: @escaping (SavedPlan) -> Void, onDelete: @escaping () -> Void) {
        _plan = State(initialValue: plan)
        self.onUpdate = onUpdate
        self.onDelete = onDelete
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                VStack(spacing: 0) {
                    ForEach(Array(plan.stops.enumerated()), id: \.element.itemId) { index, stop in
                        stopRow(stop, isLast: index == plan.stops.count - 1)
                    }
                }
                .card(padding: 16)
                totalBox
                ShareLink(item: plan.shareText) {
                    Label(L.t("شارك الخطة", "Share the plan"), systemImage: "square.and.arrow.up")
                        .font(.app(15, .semibold))
                        .foregroundStyle(Theme.tealText)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                Button { confirmDelete = true } label: {
                    Label(L.t("حذف الخطة", "Delete plan"), systemImage: "trash")
                        .font(.app(15, .semibold))
                        .foregroundStyle(Theme.dangerText)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(Theme.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                Text(L.t("حُفظت يوم \(Fmt.fullDay(plan.savedAt))، والأسعار كما كانت يومها.",
                         "Saved on \(Fmt.fullDay(plan.savedAt)), with the prices of that day."))
                    .font(.app(11)).foregroundStyle(Theme.muted)
            }
            .padding(16)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("الخطة", "Plan"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $booking) { item in BookingSheet(item: item).appLayoutDirection() }
        .sheet(item: $swapping) { stop in
            SwapStopSheet(plan: plan, stop: stop) { item in
                plan = plan.swapping(stopAt: stop.hour, with: item)
                onUpdate(plan)
            }
            .appLayoutDirection()
        }
        .confirmationDialog(L.t("حذف هذه الخطة؟", "Delete this plan?"), isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(L.t("حذف الخطة", "Delete plan"), role: .destructive) {
                onDelete()
                dismiss()
            }
        } message: {
            Text(L.t("ستُحذف من هذا الهاتف، ولا يمكن استرجاعها.", "It will be removed from this phone and can't be brought back."))
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(plan.title).font(.app(22, .bold))
            Label(plan.whenText, systemImage: "calendar")
                .font(.app(13, .semibold)).foregroundStyle(Theme.tealText)
            Label(plan.groupText, systemImage: "person.2")
                .font(.app(13)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// One stop on the timeline: time, a dot and line, then the place. It opens while the place is in the app.
    private func stopRow(_ stop: SavedPlan.Stop, isLast: Bool) -> some View {
        let item = catalog.item(id: stop.itemId)
        return HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Text(Fmt.hour(stop.hour)).font(.app(11, .bold)).foregroundStyle(Theme.tealText)
                    .frame(width: 58)
                Circle().fill(item?.category.color ?? Theme.teal).frame(width: 12, height: 12)
                    .overlay(Circle().stroke(.white, lineWidth: 2)).padding(.top, 6)
                if !isLast {
                    Rectangle().fill(Theme.line).frame(width: 2).frame(maxHeight: .infinity)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                if let item {
                    NavigationLink { ItemDetailView(itemID: item.id) } label: { stopCard(stop, item: item) }
                        .buttonStyle(.plain)
                } else {
                    stopCard(stop, item: nil)
                }
                // Final polish: pay for a paid stop right here, or swap the stop for another place.
                HStack(spacing: 8) {
                    if let item, canBook(item) {
                        actionPill(L.t("احجز وادفع", "Book and pay"), icon: "calendar.badge.plus",
                                   fill: item.category.color, text: .white) { booking = item }
                    }
                    actionPill(L.t("بدّل النشاط", "Swap activity"), icon: "arrow.triangle.2.circlepath",
                               fill: Theme.tealLight, text: Theme.tealText) { swapping = stop }
                }
            }
            .padding(.bottom, isLast ? 0 : 12)
        }
    }

    /// A stop that is bookable, still open, and not this account's own listing.
    private func canBook(_ item: Item) -> Bool {
        item.bookable && !item.hasEnded && !item.isFull
            && item.ownerId != session.user?.id && session.user?.canAct != false
    }

    private func actionPill(_ title: String, icon: String, fill: Color, text: Color,
                            action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.app(12, .semibold))
                .foregroundStyle(text)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(fill, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private func stopCard(_ stop: SavedPlan.Stop, item: Item?) -> some View {
        HStack(spacing: 12) {
            SavedStopThumb(stop: stop, size: 64)
            VStack(alignment: .leading, spacing: 4) {
                if let item { CategoryTag(text: item.category.title, color: item.category.color) }
                Text(stop.title).font(.app(14, .bold)).lineLimit(2).multilineTextAlignment(.leading)
                Text(stop.area).font(.app(12)).foregroundStyle(Theme.muted)
                Text(stop.priceText).font(.app(12, .bold)).foregroundStyle(item?.category.textColor ?? Theme.tealText)
                if item == nil {
                    Text(L.t("هذا النشاط غير معروض في التطبيق الآن.", "This activity isn't shown in the app now."))
                        .font(.app(11)).foregroundStyle(Theme.muted)
                }
            }
            Spacer(minLength: 0)
            if item != nil {
                Image(systemName: "chevron.forward").font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.muted)
            }
        }
        .padding(10)
        .background(Theme.bg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var totalBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text(L.t("المجموع لـ \(plan.groupSize)", "Total for \(plan.groupSize)")).font(.app(14, .semibold))
                Spacer()
                Text(plan.totalText).font(.app(22, .bold)).foregroundStyle(Theme.tealText)
            }
            if plan.hasUnknownPrices {
                Text(L.t("أسعار بعض الأماكن متغيرة، لذلك لم تُحتسب في المجموع.", "Some places have prices that vary, so they are not in the total."))
                    .font(.app(11)).foregroundStyle(Theme.muted)
            }
        }
        .padding(14)
        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Final polish: pick another place for one stop of a saved plan. The list is the catalogue
/// without the plan's current stops; search narrows it. Picking saves the plan with a new total.
private struct SwapStopSheet: View {
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    let plan: SavedPlan
    let stop: SavedPlan.Stop
    let onPick: (Item) -> Void
    @State private var search = ""

    private var choices: [Item] {
        let used = Set(plan.stops.map(\.itemId))
        let base = catalog.items.filter { !used.contains($0.id) && !$0.hidden && !$0.awaitingPayment }
        let text = search.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return base }
        return base.filter { $0.title.localizedCaseInsensitiveContains(text)
            || $0.area.localizedCaseInsensitiveContains(text) }
    }

    var body: some View {
        NavigationStack {
            List(choices) { item in
                Button {
                    onPick(item)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        ItemThumb(item: item, corner: 10).frame(width: 48, height: 48)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title).font(.app(14, .semibold)).foregroundStyle(Theme.ink).lineLimit(1)
                            Text(L.line(item.category.title, item.area))
                                .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
                        }
                        Spacer(minLength: 8)
                        Text(item.priceText).font(.app(13, .bold)).foregroundStyle(item.category.textColor)
                    }
                }
                .accessibilityHint(L.t("يحل محل «\(stop.title)»", "Takes the place of \(stop.title)"))
            }
            .listStyle(.plain)
            .searchable(text: $search, prompt: L.t("ابحث عن نشاط أو منطقة", "Search for an activity or area"))
            .navigationTitle(L.t("بدّل «\(stop.title)»", "Swap \(stop.title)"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.t("إلغاء", "Cancel")) { dismiss() }
                }
            }
            .overlay {
                if choices.isEmpty {
                    EmptyStateView(icon: "magnifyingglass", title: L.t("لا توجد نتائج", "No results"),
                                   message: L.t("جرّب اسماً أو منطقة أخرى.", "Try another name or area."))
                }
            }
        }
    }
}

/// A stop's photo: the place's own photo while it is in the app, otherwise a plain tile with a pin.
private struct SavedStopThumb: View {
    @Environment(CatalogViewModel.self) private var catalog
    let stop: SavedPlan.Stop
    let size: CGFloat

    var body: some View {
        Group {
            if let item = catalog.item(id: stop.itemId) {
                ItemThumb(item: item, corner: 12)
            } else {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Theme.tealLight)
                    .overlay { Image(systemName: "mappin.and.ellipse").foregroundStyle(Theme.tealText) }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
