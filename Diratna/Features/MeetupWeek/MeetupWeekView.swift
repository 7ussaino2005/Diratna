// Diratna – F10 · Meetups this week: days, groups, seats left and reminders (Sprint 4)

import SwiftUI
import UIKit

/// The weekly meetups as a calendar week. Seniors, girls and youth can find their next meetup,
/// where the bus picks them up, how many seats are left, and ask for a reminder.
struct MeetupWeekView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.openURL) private var openURL
    @State private var viewModel = MeetupWeekViewModel()

    var body: some View {
        let days = viewModel.days(in: catalog.items)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                weekStrip
                filters
                if days.isEmpty {
                    emptyState
                }
                ForEach(days, id: \.day) { group in
                    VStack(alignment: .leading, spacing: 10) {
                        Text(title(of: group.day)).font(.app(17, .bold))
                            .accessibilityAddTraits(.isHeader)
                        ForEach(group.meetups) { meetup in
                            MeetupWeekCard(meetup: meetup, hasReminder: viewModel.reminderIDs.contains(meetup.id)) {
                                Task { await viewModel.toggleReminder(for: meetup) }
                            }
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("تجمعات الأسبوع", "Meetups this week"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.loadReminders() }
        .refreshable { await catalog.load() }
        .alert(L.t("التذكير", "Reminder"), isPresented: showsMessage) {
            if viewModel.needsSettings {
                Button(L.t("افتح الإعدادات", "Open Settings")) {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
            Button(L.t("حسناً", "OK"), role: .cancel) {}
        } message: {
            Text(viewModel.message ?? "")
        }
    }

    private var showsMessage: Binding<Bool> {
        Binding { viewModel.message != nil } set: { if !$0 { viewModel.message = nil } }
    }

    // MARK: Parts

    /// Seven days. Tapping one shows only that day; tapping it again shows the week.
    private var weekStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(viewModel.week, id: \.self) { day in
                    let selected = viewModel.selectedDay == day
                    let count = viewModel.count(on: day, in: catalog.items)
                    Button {
                        viewModel.selectedDay = selected ? nil : day
                    } label: {
                        VStack(spacing: 4) {
                            Text(Fmt.weekdayShort(day)).font(.app(11))
                            Text(day, format: .dateTime.day()).font(.app(18, .bold))
                            Circle().frame(width: 6, height: 6).opacity(count > 0 ? 1 : 0)
                        }
                        .frame(minWidth: 52, minHeight: 72)
                        .padding(.horizontal, 4)
                        .background(selected ? ItemCategory.gatherings.color : Theme.card, in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(selected ? .clear : Theme.line))
                        .foregroundStyle(selected ? .white : (count > 0 ? Theme.ink : Theme.muted))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L.line(Fmt.fullDay(day), L.t("\(count) تجمعات", L.plural(count, "meetup", "meetups"))))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
            .padding(.horizontal)
        }
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Chip(title: L.t("الكل", "All"), selected: viewModel.group == nil) { viewModel.group = nil }
                    ForEach(MeetupGroup.allCases) { group in
                        Chip(title: group.title, selected: viewModel.group == group) { viewModel.group = group }
                    }
                }
                .padding(.horizontal)
            }
            Toggle(L.t("التجمعات التي بها مقاعد فقط", "Only with seats left"), isOn: $viewModel.onlyWithSeats)
                .font(.app(14))
                .padding(.horizontal)
        }
    }

    @ViewBuilder private var emptyState: some View {
        if catalog.isLoading {
            ProgressView().frame(maxWidth: .infinity, minHeight: 200)
        } else if let error = catalog.errorMessage, catalog.items.isEmpty {
            EmptyStateView(icon: "wifi.exclamationmark", title: L.t("تعذّر تحميل التجمعات", "Couldn't load meetups"), message: error)
        } else {
            EmptyStateView(icon: "person.3", title: L.t("لا توجد تجمعات هنا", "No meetups here"),
                           message: L.t("جرّب يوماً آخر أو فئة أخرى", "Try another day or group"))
        }
    }

    /// "Today", "Tomorrow" or "Sunday 27 December".
    private func title(of day: Date) -> String {
        if Calendar.current.isDateInToday(day) { return L.line(L.t("اليوم", "Today"), Fmt.day(day)) }
        if Calendar.current.isDateInTomorrow(day) { return L.line(L.t("غداً", "Tomorrow"), Fmt.day(day)) }
        return Fmt.fullDay(day)
    }
}

/// One meetup: tap the card to open it, or the bell for a reminder.
private struct MeetupWeekCard: View {
    let meetup: UpcomingMeetup
    let hasReminder: Bool
    let onBell: () -> Void

    private var item: Item { meetup.item }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                NavigationLink { ItemDetailView(itemID: item.id) } label: {
                    HStack(alignment: .top, spacing: 12) {
                        ItemThumb(item: item).frame(width: 72, height: 72)
                        VStack(alignment: .leading, spacing: 4) {
                            if let group = item.group { Text(group).font(.app(11, .semibold)).foregroundStyle(item.category.textColor) }
                            Text(item.title).font(.app(16, .bold)).foregroundStyle(Theme.ink)
                            Text(meetup.hasTime ? MeetupReminderService.clockText(meetup.date) : item.time)
                                .font(.app(13)).foregroundStyle(Theme.muted)
                        }
                        .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Button(action: onBell) {
                    Image(systemName: hasReminder ? "bell.fill" : "bell")
                        .foregroundStyle(hasReminder ? Theme.goldText : Theme.muted)
                        .frame(width: 44, height: 44)
                        .background(Theme.bg, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.t("تذكير: \(item.title)", "Reminder: \(item.title)"))
                .accessibilityAddTraits(hasReminder ? .isSelected : [])
            }
            if let point = item.meetPoint {
                Label(point, systemImage: "bus").font(.app(13)).foregroundStyle(Theme.ink)
            }
            Label(L.line(L.t("رسوم الحافلة", "Bus fee"), item.priceText), systemImage: "banknote")
                .font(.app(13)).foregroundStyle(Theme.ink)
            if item.hasSeatLimit { seats }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private var seats: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(item.isFull ? L.t("مكتمل", "Full")
                 : L.t("المقاعد المتبقية: \(item.seatsLeft) من \(item.capacity)", "\(item.seatsLeft) of \(item.capacity) seats left"))
                .font(.app(12, .semibold))
                .foregroundStyle(item.isFull ? Theme.dangerText : (item.seatsLeft <= 5 ? Theme.goldText : Theme.successText))
            // `min` keeps the bar valid even if the saved number is higher than the capacity.
            ProgressView(value: Double(min(item.joined, item.capacity)), total: Double(item.capacity))
                .tint(item.isFull ? Theme.danger : (item.seatsLeft <= 5 ? Theme.gold : Theme.success))
                .accessibilityHidden(true)
        }
    }
}

/// The card that opens the screen. Put it anywhere inside a NavigationStack.
struct MeetupWeekLink: View {
    var body: some View {
        NavigationLink { MeetupWeekView() } label: {
            HStack(spacing: 12) {
                Image(systemName: "calendar.badge.clock").font(.system(size: 20))
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.t("تجمعات الأسبوع", "Meetups this week")).font(.app(15, .bold))
                    Text(L.t("اطّلع على الأيام والمقاعد واحصل على تذكير", "See days, seats and get a reminder")).font(.app(12)).opacity(0.85)
                }
                .multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.forward")
            }
            .foregroundStyle(.white)
            .padding(16)
            .background(ItemCategory.gatherings.color, in: RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
    }
}
