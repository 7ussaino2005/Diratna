// Diratna – F6 · The user's bookings

import SwiftUI

/// The user's bookings, newest first.
struct MyBookingsView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog

    var body: some View {
        List(session.bookings) { booking in
            if let item = catalog.item(id: booking.itemId) {
                NavigationLink(value: item) { bookingRow(booking, item: item) }
            } else {
                bookingRow(booking, item: nil)
            }
        }
        .listStyle(.insetGrouped)
        .overlay {
            if session.bookings.isEmpty {
                EmptyStateView(icon: "calendar", title: L.t("ما عندك حجوزات للحين", "No bookings yet"),
                               message: L.t("احجز نشاط أو سجّل في دورة وبتطلع هني", "Book an activity or join a course and it will show here"),
                               illustration: "illustration_kayak")
            }
        }
        .navigationTitle(L.t("حجوزاتي", "My bookings"))
        .refreshable { await session.loadBookings() }
    }

    /// One booking with its date, people, ID and price.
    private func bookingRow(_ booking: Booking, item: Item?) -> some View {
        HStack(spacing: 12) {
            if let item { ItemThumb(item: item).frame(width: 64, height: 64) }
            VStack(alignment: .leading, spacing: 4) {
                Text(booking.itemTitle).font(.app(15, .semibold))
                Label(Fmt.fullDay(booking.date), systemImage: "calendar").font(.app(12)).foregroundStyle(Theme.muted)
                HStack {
                    Label(booking.time, systemImage: "clock")
                    Label("\(booking.people)", systemImage: "person.2")
                }
                .font(.app(12)).foregroundStyle(Theme.muted)
                HStack {
                    Text(L.code("#\(booking.code)")).font(.app(11)).foregroundStyle(Theme.muted)
                    Spacer()
                    Text(Fmt.price(booking.total)).font(.app(14, .bold)).foregroundStyle(Theme.tealText)
                }
            }
        }
    }
}
