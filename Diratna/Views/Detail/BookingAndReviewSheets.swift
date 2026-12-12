// Diratna – F5, F8 · Booking and review forms

import SwiftUI

// MARK: - Booking (F5)

/// Booking / registration form: day, time, people, payment and reward.
struct BookingSheet: View {
    @State private var viewModel: BookingViewModel

    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss

    private var item: Item { viewModel.item }

    /// Creates the view model for this item.
    init(item: Item) {
        _viewModel = State(initialValue: BookingViewModel(item: item))
    }

    var body: some View {
        NavigationStack {
            if let booking = viewModel.confirmed {
                BookingConfirmationView(booking: booking, color: item.category.color) { dismiss() }
            } else {
                form
            }
        }
        .interactiveDismissDisabled(viewModel.isSaving)
    }

    private var form: some View {
        Form {
            Section(L.t("اختار اليوم", "Choose a day")) { dayPicker }
            Section(L.t("اختار الوقت", "Choose a time")) {
                if viewModel.times.count > 1 {
                    Picker(L.t("الوقت", "Time"), selection: $viewModel.time) {
                        ForEach(viewModel.times, id: \.self) { Text($0).tag($0) }
                    }
                } else {
                    // One fixed time: plain text, so a long time is never cut off.
                    Text(viewModel.time)
                }
            }
            Section {
                Stepper(value: $viewModel.people, in: 1...viewModel.maxPeople) {
                    LabeledContent(L.t("عدد الأشخاص", "People"), value: "\(viewModel.people)")
                }
            } footer: {
                if item.hasSeatLimit {
                    Text(L.t("باقي \(item.seatsLeft) مقعد", "\(L.plural(item.seatsLeft, "seat", "seats")) left"))
                }
            }
            Section {
                Picker(L.t("الدفع", "Payment"), selection: $viewModel.payment) {
                    ForEach(BookingViewModel.Payment.allCases) { method in
                        HStack(spacing: 14) {
                            paymentIcon(method)
                            Text(method.title)
                        }
                        .tag(method)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            } header: {
                Text(L.t("طريقة الدفع", "Payment method"))
            } footer: {
                Text(L.t("نسخة تجريبية: ما ينسحب أي مبلغ.", "Demo version: no money is taken."))
            }
            priceSection
        }
        .font(.app(15))
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
        }
        .safeAreaInset(edge: .bottom) { confirmButton }
    }

    /// A horizontal row of the next available days.
    @ViewBuilder
    private var dayPicker: some View {
        if viewModel.days.isEmpty {
            Text(L.t("ما في أيام متوفرة", "No available days")).foregroundStyle(Theme.muted)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.days, id: \.self) { day in
                        let selected = viewModel.day == day
                        Button { viewModel.day = day } label: {
                            VStack(spacing: 2) {
                                Text(Fmt.weekdayShort(day)).font(.app(11))
                                Text(day.formatted(.dateTime.day())).font(.app(17, .bold))
                            }
                            .padding(.horizontal, 8)
                            .frame(minWidth: 54, minHeight: 62)
                            .background(selected ? item.category.color : Theme.card, in: RoundedRectangle(cornerRadius: 12))
                            .overlay(RoundedRectangle(cornerRadius: 12).stroke(selected ? item.category.color : Theme.line))
                            .foregroundStyle(selected ? .white : Theme.ink)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Fmt.fullDay(day))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }

    /// A small card-shaped badge for a payment method. VoiceOver reads the title next to it.
    private func paymentIcon(_ method: BookingViewModel.Payment) -> some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .fill(method.logo == nil ? AnyShapeStyle(Color.blue.gradient) : AnyShapeStyle(.white))
            .overlay {
                if let logo = method.logo {
                    Image(logo).resizable().scaledToFit().padding(.horizontal, 5).padding(.vertical, 4)
                } else {
                    Image(systemName: "creditcard.fill").font(.system(size: 15)).foregroundStyle(.white)
                }
            }
            .overlay { RoundedRectangle(cornerRadius: 6, style: .continuous).stroke(.black.opacity(0.12)) }
            .frame(width: 42, height: 28)
            .accessibilityHidden(true)
    }

    /// Reward choice and the final price.
    private var priceSection: some View {
        Section {
            let rewards = session.usableRewards(for: item)
            if !rewards.isEmpty {
                Picker(L.t("استخدم مكافأة", "Use a reward"), selection: $viewModel.reward) {
                    Text(L.t("بدون", "None")).tag(Reward?.none)
                    ForEach(rewards) { Text($0.title).tag(Reward?.some($0)) }
                }
            }
            LabeledContent(L.line(item.priceText, "\(viewModel.people)", separator: " × "), value: Fmt.price(viewModel.subtotal))
            if viewModel.discount > 0 {
                LabeledContent(L.t("خصم النقاط", "Points discount"), value: "− " + Fmt.price(viewModel.discount))
                    .foregroundStyle(Theme.successText)
            }
            LabeledContent(L.t("المجموع", "Total"), value: Fmt.price(viewModel.total)).fontWeight(.bold)
        } footer: {
            if let error = viewModel.errorMessage { Text(error).foregroundStyle(Theme.dangerText) }
        }
    }

    private var confirmButton: some View {
        Button {
            Task { await viewModel.confirm(session: session, catalog: catalog) }
        } label: {
            if viewModel.isSaving {
                ProgressView().tint(.white)
            } else {
                Text(L.t("أكّد الحجز · \(Fmt.price(viewModel.total))", "Confirm booking · \(Fmt.price(viewModel.total))"))
            }
        }
        .buttonStyle(PrimaryButtonStyle(color: item.category.color, enabled: viewModel.canBook))
        .disabled(!viewModel.canBook)
        .padding()
        .background(.bar)
    }
}

/// Shown after a booking is saved, with the booking ID.
struct BookingConfirmationView: View {
    let booking: Booking
    let color: Color
    let onDone: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 70))
                    .foregroundStyle(Theme.successText)
                    .padding(.top, 40)
                    .accessibilityHidden(true)
                Text(L.t("تم الحجز!", "Booked!")).font(.app(26, .bold))
                Text(L.t("رقم الحجز \(L.code("#\(booking.code)"))", "Booking ID #\(booking.code)"))
                    .font(.app(14)).foregroundStyle(Theme.muted)
                VStack(spacing: 10) {
                    LabeledContent(L.t("الحجز", "Booking"), value: booking.itemTitle)
                    LabeledContent(L.t("اليوم", "Day"), value: Fmt.fullDay(booking.date))
                    LabeledContent(L.t("الوقت", "Time"), value: booking.time)
                    LabeledContent(L.t("الأشخاص", "People"), value: "\(booking.people)")
                    LabeledContent(L.t("المجموع", "Total"), value: Fmt.price(booking.total)).fontWeight(.bold)
                }
                .font(.app(14))
                .card()
                Label(L.t("كسبت \(L.code("+\(Reward.bookingPoints)")) نقطة", "You earned +\(Reward.bookingPoints) points"), systemImage: "star.fill")
                    .font(.app(14, .semibold)).foregroundStyle(Theme.goldText)
                Button(L.t("تمام", "Done"), action: onDone)
                    .buttonStyle(PrimaryButtonStyle(color: color))
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
    }
}

// MARK: - Write a review (F8)

/// Star rating and comment.
struct WriteReviewSheet: View {
    let item: Item
    let viewModel: ReviewsViewModel

    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var rating = 0
    @State private var text = ""

    private var canPost: Bool {
        rating > 0 && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !viewModel.isSaving
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(L.t("تقييمك", "Your rating")) {
                    HStack(spacing: 4) {
                        ForEach(1...5, id: \.self) { star in
                            Button { rating = star } label: {
                                Image(systemName: star <= rating ? "star.fill" : "star")
                                    .font(.title2).foregroundStyle(Theme.goldText)
                                    .frame(width: 44, height: 44)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L.t("\(star) من 5 نجوم", "\(star) out of 5 stars"))
                            .accessibilityAddTraits(star == rating ? .isSelected : [])
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                Section {
                    TextField(L.t("شنو عجبك؟ شنو ما عجبك؟", "What did you like or dislike?"), text: $text, axis: .vertical)
                        .lineLimit(4...8)
                        .onChange(of: text) { _, new in if new.count > 1000 { text = String(new.prefix(1000)) } }
                } header: {
                    Text(L.t("رأيك", "Your review"))
                } footer: {
                    if let error = viewModel.errorMessage {
                        Text(error).foregroundStyle(Theme.dangerText)
                    } else {
                        Text(L.t("تكسب \(L.code("+\(Reward.reviewPoints)")) نقطة على كل تعليق", "Earn +\(Reward.reviewPoints) points for every review"))
                    }
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("اكتب رأيك", "Write a review"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L.t("انشر", "Post")) {
                        Task {
                            if await viewModel.post(rating: rating, text: text, item: item, session: session, catalog: catalog) { dismiss() }
                        }
                    }
                    .disabled(!canPost)
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color(uiColor: .systemGroupedBackground)) // Solid, so the page behind does not show through
        .onAppear { viewModel.errorMessage = nil }
    }
}
