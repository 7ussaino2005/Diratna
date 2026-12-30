// Diratna – F10 · Booking payments for the admin

import SwiftUI

/// Every booking payment: who paid, for what, how, and under which reference.
/// Live data needs the published rules to let admins read bookings; until he
/// publishes them, Firestore refuses the read and the screen explains itself.
struct AdminPaymentsView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @State private var bookings: [Booking] = []
    @State private var loaded = false
    @State private var errorMessage: String?
    @State private var query = ""
    /// nil = every payment method.
    @State private var method: PaymentMethod?

    /// How a booking was paid, from the stored raw value.
    enum PaymentMethod: String, CaseIterable, Identifiable {
        case applePay, benefitPay, card
        var id: String { rawValue }
        var title: String {
            switch self {
            case .applePay: "Apple Pay"
            case .benefitPay: "BenefitPay"
            case .card: L.t("بطاقة", "Card") // no card digits are stored, so none are invented here
            }
        }
        var icon: String {
            switch self {
            case .applePay: "apple.logo"
            case .benefitPay: "qrcode"
            case .card: "creditcard.fill"
            }
        }
    }

    private var shown: [Booking] {
        bookings.filter { booking in
            (method == nil || booking.payment == method?.rawValue)
            && (query.isEmpty
                || booking.userName.localizedCaseInsensitiveContains(query)
                || booking.itemTitle.localizedCaseInsensitiveContains(query)
                || booking.reference.localizedCaseInsensitiveContains(query))
        }
    }

    /// Paid amounts over the last `days` calendar days, today included (0 or 1 = today), Bahrain time.
    private func revenue(lastDays days: Int) -> Double {
        let calendar = PrayerTime.calendar
        let start = calendar.date(byAdding: .day, value: -max(days - 1, 0), to: calendar.startOfDay(for: Date()))
            ?? calendar.startOfDay(for: Date())
        return bookings.filter { $0.createdAt >= start }.reduce(0) { $0 + $1.total }
    }

    var body: some View {
        List {
            if !bookings.isEmpty {
                Section {
                    HStack(spacing: 10) {
                        revenueTile(L.t("اليوم", "Today"), revenue(lastDays: 0))
                        revenueTile(L.t("٧ أيام", "7 days"), revenue(lastDays: 7))
                        revenueTile(L.t("٣٠ يوماً", "30 days"), revenue(lastDays: 30))
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                } header: {
                    Text(L.t("الإيرادات", "Revenue"))
                }
            }

            Section {
                if let errorMessage {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                            .font(.app(13)).foregroundStyle(Theme.dangerText)
                        // The rules hint only fits a refused read, not network or other errors.
                        if errorMessage.localizedCaseInsensitiveContains("permission") {
                            Text(L.t("قراءة كل الحجوزات تحتاج نشر قواعد قاعدة البيانات المحدّثة.",
                                     "Reading every booking needs the updated database rules to be published."))
                                .font(.app(12)).foregroundStyle(Theme.muted)
                        }
                    }
                }
                if loaded && bookings.isEmpty && errorMessage == nil {
                    EmptyStateView(icon: "creditcard",
                                   title: L.t("لا مدفوعات بعد", "No payments yet"),
                                   message: L.t("أول حجز مدفوع سيظهر هنا بمرجعه.",
                                                "The first paid booking shows up here with its reference."))
                }
                if !shown.isEmpty && shown.count != bookings.count {
                    Text(L.t("\(shown.count) من \(bookings.count)", "\(shown.count) of \(bookings.count)"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                ForEach(shown) { booking in
                    NavigationLink { AdminPaymentDetailView(booking: booking) } label: {
                        paymentRow(booking)
                    }
                }
                if loaded && !bookings.isEmpty && shown.isEmpty {
                    Text(L.t("لا نتائج لهذا البحث", "Nothing matches this search"))
                        .foregroundStyle(Theme.muted)
                }
            } header: {
                if !bookings.isEmpty { Text(L.t("المدفوعات", "Payments")) }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("المدفوعات", "Payments"))
        .searchable(text: $query, prompt: L.t("اسم، نشاط أو مرجع", "Name, activity or reference"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Picker(L.t("طريقة الدفع", "Payment method"), selection: $method) {
                        Text(L.t("كل الطرق", "Every method")).tag(PaymentMethod?.none)
                        ForEach(PaymentMethod.allCases) { option in
                            Label(option.title, systemImage: option.icon).tag(PaymentMethod?.some(option))
                        }
                    }
                } label: {
                    Label(L.t("تصفية", "Filter"),
                          systemImage: method == nil ? "line.3.horizontal.decrease.circle"
                                                     : "line.3.horizontal.decrease.circle.fill")
                }
            }
        }
        .task { await load() }
        .refreshable { await load() }
    }

    private func load() async {
        errorMessage = nil
        do { bookings = try await FirestoreService.shared.fetchAllBookings() }
        catch { errorMessage = error.localizedDescription }
        loaded = true
    }

    // MARK: Parts

    private func revenueTile(_ title: String, _ amount: Double) -> some View {
        VStack(spacing: 4) {
            Text(Fmt.money(amount)).font(.app(15, .heavy)).foregroundStyle(Theme.successText)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(title).font(.app(11)).foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private func paymentRow(_ booking: Booking) -> some View {
        HStack(spacing: 10) {
            if let item = catalog.item(id: booking.itemId) {
                ItemThumb(item: item, corner: 10).frame(width: 46, height: 46).clipped()
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(booking.itemTitle).font(.app(14, .semibold)).lineLimit(1)
                Text(booking.userName.isEmpty ? L.t("بدون اسم", "No name") : booking.userName)
                    .font(.app(12)).foregroundStyle(Theme.muted)
                HStack(spacing: 6) {
                    if let method = PaymentMethod(rawValue: booking.payment) {
                        Label(method.title, systemImage: method.icon).font(.app(11)).foregroundStyle(Theme.muted)
                    }
                    Text(L.code(booking.reference)).font(.app(11)).foregroundStyle(Theme.tealText)
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text(Fmt.price(booking.total)).font(.app(14, .bold)).foregroundStyle(Theme.ink)
                // A points-covered booking costs nothing, so its chip says confirmed, not paid.
                Text(booking.total > 0 ? L.t("مدفوع", "Paid") : L.t("مؤكد", "Confirmed"))
                    .font(.app(10, .bold)).foregroundStyle(Theme.successText)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Theme.success.opacity(0.14), in: Capsule())
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

/// One payment in full, with a copyable reference and a link to the activity.
struct AdminPaymentDetailView: View {
    let booking: Booking
    @Environment(CatalogViewModel.self) private var catalog
    @State private var copied = false

    var body: some View {
        List {
            Section {
                LabeledContent(L.t("المرجع", "Reference")) {
                    Text(L.code(booking.reference)).font(.app(14, .semibold)).monospacedDigit()
                }
                Button {
                    UIPasteboard.general.string = booking.reference
                    copied = true
                } label: {
                    Label(copied ? L.t("نُسخ", "Copied") : L.t("نسخ المرجع", "Copy reference"),
                          systemImage: copied ? "checkmark" : "doc.on.doc")
                }
            }
            Section(L.t("الدفعة", "Payment")) {
                LabeledContent(L.t("المبلغ", "Amount"), value: Fmt.price(booking.total))
                if booking.discount > 0 {
                    LabeledContent(L.t("خصم النقاط", "Points discount"), value: "−" + Fmt.price(booking.discount))
                }
                if booking.parking > 0 {
                    LabeledContent(L.t("موقف خاص", "Private parking"), value: Fmt.price(booking.parking))
                }
                if let method = AdminPaymentsView.PaymentMethod(rawValue: booking.payment) {
                    LabeledContent(L.t("طريقة الدفع", "Method")) {
                        HStack(spacing: 6) {
                            Image(systemName: method.icon).accessibilityHidden(true)
                            Text(method.title)
                        }
                    }
                }
                LabeledContent(L.t("تاريخ الدفع", "Paid on"), value: Fmt.fullDay(booking.createdAt))
            }
            Section(L.t("الحجز", "Booking")) {
                LabeledContent(L.t("الاسم", "Name"),
                               value: booking.userName.isEmpty ? L.t("بدون اسم", "No name") : booking.userName)
                LabeledContent(L.t("اليوم", "Day"), value: Fmt.fullDay(booking.date))
                if !booking.time.isEmpty { LabeledContent(L.t("الوقت", "Time"), value: booking.time) }
                LabeledContent(L.t("الأشخاص", "People"), value: "\(booking.people)")
                if let item = catalog.item(id: booking.itemId) {
                    NavigationLink(value: item) {
                        HStack(spacing: 10) {
                            ItemThumb(item: item, corner: 8).frame(width: 36, height: 36).clipped()
                                .accessibilityHidden(true)
                            Text(item.title).font(.app(14, .semibold)).lineLimit(1)
                        }
                    }
                } else {
                    LabeledContent(L.t("النشاط", "Activity"), value: booking.itemTitle)
                }
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("تفاصيل الدفعة", "Payment details"))
        .navigationBarTitleDisplayMode(.inline)
    }
}
