// Diratna – F5, F6 · Booking and review forms

import SwiftUI

// MARK: - Booking (F5)

/// Booking in four clear steps (day, time, guests, payment), then a receipt and a ticket.
struct BookingSheet: View {
    @State private var viewModel: BookingViewModel
    /// Shows the "booking is final" warning before the booking is saved.
    @State private var confirmFinal = false

    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss

    private var item: Item { viewModel.item }
    private var tint: Color { item.category.color }

    /// Creates the view model for this item.
    init(item: Item) {
        _viewModel = State(initialValue: BookingViewModel(item: item))
    }

    var body: some View {
        NavigationStack {
            if let booking = viewModel.confirmed {
                BookingConfirmationView(booking: booking, item: item) { dismiss() }
            } else {
                form
            }
        }
        .interactiveDismissDisabled(viewModel.isSaving)
    }

    private var form: some View {
        ScrollView {
            VStack(spacing: 18) {
                itemHeader
                step(1, L.t("اختر اليوم", "Pick a day"), icon: "calendar") { dayPicker }
                step(2, L.t("اختر الوقت", "Pick a time"), icon: "clock") { timePicker }
                step(3, L.t("كم عدد الأشخاص؟", "How many people?"), icon: "person.2") { peoplePicker }
                if item.hasPrivateParking { parkingToggle }
                step(4, L.t("طريقة الدفع", "How you'll pay"), icon: "creditcard") { paymentPicker }
                receipt
                TermsNote(L.t("بتأكيد الحجز توافق على الشروط.", "By confirming you accept the terms."),
                          topic: item.category == .gatherings ? .meetups : .booking)
            }
            .padding(16)
        }
        .background(Theme.bg)
        .font(.app(15))
        .navigationTitle(L.t("الحجز", "Booking"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button(L.t("إلغاء", "Cancel")) { dismiss() } }
        }
        .safeAreaInset(edge: .bottom) { confirmBar }
        .animation(.snappy, value: viewModel.people)
        .animation(.snappy, value: viewModel.reward)
    }

    // MARK: Header

    /// Photo, name and place of what is being booked.
    private var itemHeader: some View {
        HStack(spacing: 14) {
            ItemThumb(item: item, corner: 14).frame(width: 74, height: 74)
            VStack(alignment: .leading, spacing: 5) {
                CategoryTag(text: item.group ?? item.category.title, color: tint)
                Text(item.title).font(.app(17, .bold)).lineLimit(2)
                Label(item.place, systemImage: "mappin.and.ellipse")
                    .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .card()
    }

    /// A numbered step with a title. The number turns into a tick when the step is done.
    private func step<Content: View>(_ number: Int, _ title: String, icon: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text("\(number)")
                    .font(.app(13, .bold)).foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(tint, in: Circle())
                Text(title).font(.app(16, .bold))
                Spacer()
                Image(systemName: icon).foregroundStyle(item.category.textColor)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            content()
        }
        .card()
    }

    // MARK: Step 1 – day

    /// A row of the next available days.
    @ViewBuilder
    private var dayPicker: some View {
        if viewModel.days.isEmpty {
            Text(L.t("لا توجد أيام متاحة", "No available days")).foregroundStyle(Theme.muted)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.days, id: \.self) { day in
                        let selected = viewModel.day == day
                        Button { viewModel.day = day } label: {
                            VStack(spacing: 3) {
                                Text(Fmt.weekdayShort(day)).font(.app(11, .medium))
                                Text(day.formatted(.dateTime.day())).font(.app(20, .bold))
                                Text(day.formatted(.dateTime.month(.abbreviated))).font(.app(10))
                            }
                            .frame(width: 58, height: 78)
                            .background(selected ? tint : Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(selected ? tint : Theme.line))
                            .foregroundStyle(selected ? .white : Theme.ink)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Fmt.fullDay(day))
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    // MARK: Step 2 – time

    /// Time chips. A single fixed time is shown as plain text, so it is never cut off.
    @ViewBuilder
    private var timePicker: some View {
        if viewModel.times.count > 1 {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.times, id: \.self) { time in
                        let selected = viewModel.time == time
                        Button { viewModel.time = time } label: {
                            Text(time)
                                .font(.app(14, .semibold))
                                .padding(.horizontal, 16).frame(minHeight: 40)
                                .background(selected ? tint : Theme.bg, in: Capsule())
                                .overlay(Capsule().stroke(selected ? tint : Theme.line))
                                .foregroundStyle(selected ? .white : Theme.ink)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
            }
        } else {
            Label(viewModel.time, systemImage: "clock.fill")
                .font(.app(14, .semibold)).foregroundStyle(item.category.textColor)
        }
    }

    // MARK: Step 3 – people

    /// Round minus and plus buttons around a big number, and how many seats are left.
    private var peoplePicker: some View {
        VStack(spacing: 12) {
            HStack {
                roundButton("minus", enabled: viewModel.people > 1) { viewModel.people -= 1 }
                    .accessibilityLabel(L.t("أقل", "Fewer"))
                Spacer()
                VStack(spacing: 0) {
                    Text("\(viewModel.people)").font(.app(34, .bold)).contentTransition(.numericText())
                    Text(viewModel.people == 1 ? L.t("شخص", "person") : L.t("أشخاص", "people"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                .accessibilityElement(children: .combine)
                Spacer()
                roundButton("plus", enabled: viewModel.people < viewModel.maxPeople) { viewModel.people += 1 }
                    .accessibilityLabel(L.t("أكثر", "More"))
            }
            if item.hasSeatLimit {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: Double(item.joined), total: Double(max(item.capacity, 1))).tint(tint)
                    Text(L.t("المقاعد المتبقية: \(item.seatsLeft) من \(item.capacity)",
                             "\(L.plural(item.seatsLeft, "seat", "seats")) left of \(item.capacity)"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
            }
        }
    }

    private func roundButton(_ symbol: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .bold))
                .frame(width: 48, height: 48)
                .background(enabled ? tint.opacity(0.14) : Theme.bg, in: Circle())
                .foregroundStyle(enabled ? item.category.textColor : Theme.muted)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    // MARK: Private parking (Sprint 4)

    /// Only shown when the organizer offers private parking. One spot is for one car.
    private var parkingToggle: some View {
        Toggle(isOn: $viewModel.wantsParking.animation()) {
            VStack(alignment: .leading, spacing: 2) {
                Label(L.t("احجز موقفاً خاصاً", "Book private parking"), systemImage: "parkingsign.circle.fill")
                    .font(.app(15, .semibold))
                Text(L.t("سيارة واحدة · \(Fmt.price(item.parkingPrice))", "One car · \(Fmt.price(item.parkingPrice))"))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
        }
        .tint(tint)
        .card()
    }

    // MARK: Step 4 – payment

    /// Each payment method is a card you tap. The chosen one gets a coloured border and a tick.
    private var paymentPicker: some View {
        VStack(spacing: 10) {
            ForEach(BookingViewModel.Payment.allCases) { method in
                let selected = viewModel.payment == method
                Button { viewModel.payment = method } label: {
                    HStack(spacing: 14) {
                        paymentIcon(method)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(method.title).font(.app(15, .semibold))
                            Text(paymentNote(method)).font(.app(11)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22)).foregroundStyle(selected ? tint : Theme.line)
                    }
                    .padding(12)
                    .background(selected ? tint.opacity(0.08) : Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(selected ? tint : Theme.line, lineWidth: selected ? 1.5 : 1))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
            Label(L.t("نسخة تجريبية: لن يُخصم أي مبلغ.", "Demo version: no money is taken."), systemImage: "lock.shield")
                .font(.app(11)).foregroundStyle(Theme.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func paymentNote(_ method: BookingViewModel.Payment) -> String {
        switch method {
        case .applePay: L.t("ادفع بلمسة واحدة", "Pay with one touch")
        case .benefitPay: L.t("من حسابك البنكي في البحرين", "From your Bahraini bank")
        case .card: L.t("فيزا أو ماستركارد", "Visa or Mastercard")
        }
    }

    /// A small card-shaped badge for a payment method. VoiceOver reads the title next to it.
    private func paymentIcon(_ method: BookingViewModel.Payment) -> some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
            .fill(.white)
            .overlay {
                if let logo = method.logo {
                    Image(logo).resizable().scaledToFit().padding(.horizontal, 5).padding(.vertical, 4)
                } else {
                    // A card shows the Visa name, drawn in code so no image file is needed.
                    VisaMark()
                }
            }
            .overlay { RoundedRectangle(cornerRadius: 7, style: .continuous).stroke(.black.opacity(0.12)) }
            .frame(width: 48, height: 32)
            .accessibilityHidden(true)
    }

    // MARK: Receipt

    /// Rewards as chips, then a receipt with a dashed line above the total.
    private var receipt: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(L.t("ملخص الحجز", "Summary"), systemImage: "doc.text").font(.app(16, .bold))
            let rewards = session.usableRewards(for: item)
            if !rewards.isEmpty {
                Text(L.t("استخدم نقاطك", "Use your points")).font(.app(12, .semibold)).foregroundStyle(Theme.muted)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        rewardChip(nil, title: L.t("بدون", "None"))
                        ForEach(rewards) { rewardChip($0, title: $0.title) }
                    }
                }
            }
            receiptLine(L.line(item.priceText, "\(viewModel.people)", separator: " × "), Fmt.price(viewModel.subtotal))
            if viewModel.discount > 0 {
                receiptLine(L.t("خصم النقاط", "Points discount"), "− " + Fmt.price(viewModel.discount))
                    .foregroundStyle(Theme.successText)
            }
            if viewModel.parking > 0 {
                receiptLine(L.t("موقف خاص", "Private parking"), Fmt.price(viewModel.parking))
            }
            Line().stroke(Theme.line, style: StrokeStyle(lineWidth: 1, dash: [5, 4])).frame(height: 1)
            HStack {
                Text(L.t("المجموع", "Total")).font(.app(16, .bold))
                Spacer()
                Text(Fmt.price(viewModel.total)).font(.app(22, .bold)).foregroundStyle(item.category.textColor)
                    .contentTransition(.numericText())
            }
            Label(L.t("ستكسب +\(Reward.bookingPoints) نقطة مع هذا الحجز", "You'll earn +\(Reward.bookingPoints) points with this booking"),
                  systemImage: "sparkles")
                .font(.app(12, .semibold)).foregroundStyle(Theme.goldText)
            if let error = viewModel.errorMessage {
                Text(error).font(.app(12)).foregroundStyle(Theme.dangerText)
            }
        }
        .card()
    }

    private func receiptLine(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title).font(.app(14)).foregroundStyle(Theme.muted)
            Spacer()
            Text(value).font(.app(14, .semibold))
        }
    }

    private func rewardChip(_ reward: Reward?, title: String) -> some View {
        let selected = viewModel.reward == reward
        return Button { viewModel.reward = reward } label: {
            Label(title, systemImage: reward == nil ? "xmark" : "gift.fill")
                .font(.app(12, .semibold))
                .padding(.horizontal, 12).frame(minHeight: 34)
                .background(selected ? Theme.gold.opacity(0.25) : Theme.bg, in: Capsule())
                .overlay(Capsule().stroke(selected ? Theme.gold : Theme.line))
                .foregroundStyle(selected ? Theme.goldText : Theme.ink)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // MARK: Bottom bar

    private var confirmBar: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                Text(L.t("المجموع", "Total")).font(.app(11)).foregroundStyle(Theme.muted)
                Text(Fmt.price(viewModel.total)).font(.app(19, .bold)).foregroundStyle(item.category.textColor)
            }
            Button {
                // The booking can't be undone, so ask once more before saving it.
                confirmFinal = true
            } label: {
                if viewModel.isSaving {
                    ProgressView().tint(.white)
                } else {
                    Label(L.t("أكّد الحجز", "Confirm booking"), systemImage: "checkmark.seal.fill")
                }
            }
            .buttonStyle(PrimaryButtonStyle(color: tint, enabled: viewModel.canBook))
            .disabled(!viewModel.canBook)
        }
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(.bar)
        .alert(L.t("الحجز نهائي", "Booking is final"), isPresented: $confirmFinal) {
            Button(L.t("أكّد الحجز", "Confirm booking")) {
                Task { await viewModel.confirm(session: session, catalog: catalog) }
            }
            Button(L.t("رجوع", "Go back"), role: .cancel) {}
        } message: {
            Text(L.t("لا يمكن إلغاؤه، ولا يُسترد المبلغ.", "It can't be cancelled, and the amount isn't refunded."))
        }
    }
}

/// The word "VISA" in Visa's dark blue, for the card payment badge.
struct VisaMark: View {
    var body: some View {
        Text(verbatim: "VISA")
            .font(.system(size: 14, weight: .black))
            .italic()
            .tracking(0.6)
            .foregroundStyle(Color(hex: 0x1A1F71))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 4)
            .environment(\.layoutDirection, .leftToRight)
    }
}

/// A straight horizontal line, used for the dashed receipt line.
private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { $0.move(to: CGPoint(x: 0, y: rect.midY)); $0.addLine(to: CGPoint(x: rect.maxX, y: rect.midY)) }
    }
}

// MARK: - Ticket

/// Shown after a booking is saved: a ticket with the photo, the details and the booking ID.
struct BookingConfirmationView: View {
    let booking: Booking
    let item: Item
    let onDone: () -> Void

    @State private var appeared = false
    private var tint: Color { item.category.color }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(Theme.successText)
                        .symbolEffect(.bounce, value: appeared)
                        .accessibilityHidden(true)
                    Text(L.t("تم الحجز!", "You're booked!")).font(.app(26, .bold))
                    Text(L.t("نراك هناك، استمتع بوقتك في ديرتنا", "See you there, enjoy your time in Diratna"))
                        .font(.app(13)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                }
                .padding(.top, 24)

                ticket

                Label(L.t("كسبت \(L.code("+\(Reward.bookingPoints)")) نقطة", "You earned +\(Reward.bookingPoints) points"), systemImage: "star.fill")
                    .font(.app(14, .semibold)).foregroundStyle(Theme.goldText)
                    .padding(.horizontal, 14).padding(.vertical, 8)
                    .background(Theme.gold.opacity(0.18), in: Capsule())

                VStack(spacing: 10) {
                    ShareLink(item: shareText) {
                        Label(L.t("شارك تفاصيل الحجز", "Share booking details"), systemImage: "square.and.arrow.up")
                            .font(.app(16, .semibold))
                            .foregroundStyle(item.category.textColor)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    Button(L.t("تم", "Done"), action: onDone)
                        .buttonStyle(PrimaryButtonStyle(color: tint))
                }
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .onAppear { appeared = true }
        .sensoryFeedback(.success, trigger: appeared) { _, new in new }
    }

    /// F5: the booking as a short message for the people going too.
    private var shareText: String {
        L.t("""
            حجزت في ديرتنا: \(booking.itemTitle)
            اليوم: \(Fmt.fullDay(booking.date))، الساعة \(booking.time)
            عدد الأشخاص: \(booking.people)
            رقم الحجز: \(booking.reference)
            """,
            """
            I booked on Diratna: \(booking.itemTitle)
            Day: \(Fmt.fullDay(booking.date)) at \(booking.time)
            People: \(booking.people)
            Booking ID: \(booking.reference)
            """)
    }

    /// Photo on top, a cut line with two notches, then the details and the booking ID.
    private var ticket: some View {
        VStack(spacing: 0) {
            ItemThumb(item: item, corner: 0)
                .frame(height: 130)
                .overlay(alignment: .bottomLeading) {
                    Text(booking.itemTitle)
                        .font(.app(18, .bold)).foregroundStyle(.white)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom))
                }
            VStack(spacing: 14) {
                HStack(alignment: .top) {
                    detail(L.t("اليوم", "Day"), Fmt.fullDay(booking.date))
                    Spacer()
                    detail(L.t("الوقت", "Time"), booking.time, trailing: true)
                }
                HStack(alignment: .top) {
                    detail(L.t("الأشخاص", "People"), "\(booking.people)")
                    Spacer()
                    detail(L.t("المجموع", "Total"), Fmt.price(booking.total), trailing: true)
                }
            }
            .padding(16)
            cutLine
            VStack(spacing: 4) {
                Text(L.t("رقم الحجز", "Booking ID")).font(.app(11)).foregroundStyle(Theme.muted)
                Text(booking.reference)
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(item.category.textColor)
                    .textSelection(.enabled)
            }
            .padding(16)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.line))
        .shadow(color: .black.opacity(0.06), radius: 12, y: 6)
        .scaleEffect(appeared ? 1 : 0.94)
        .opacity(appeared ? 1 : 0)
        .animation(.spring(duration: 0.5), value: appeared)
    }

    /// The dashed cut line with half circles on both sides, like a real ticket.
    private var cutLine: some View {
        HStack(spacing: 0) {
            Circle().fill(Theme.bg).frame(width: 22, height: 22).offset(x: -11)
            Line().stroke(Theme.line, style: StrokeStyle(lineWidth: 1.5, dash: [6, 5])).frame(height: 2)
            Circle().fill(Theme.bg).frame(width: 22, height: 22).offset(x: 11)
        }
        // Pure decoration, and .offset is not direction-mirrored: drawn left-to-right
        // in both languages so the notches hang off the edges correctly.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }

    private func detail(_ title: String, _ value: String, trailing: Bool = false) -> some View {
        VStack(alignment: trailing ? .trailing : .leading, spacing: 3) {
            Text(title).font(.app(11)).foregroundStyle(Theme.muted)
            Text(value).font(.app(15, .semibold)).multilineTextAlignment(trailing ? .trailing : .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Write a review (F6)

/// Big stars with a word for each rating, quick tags, and the comment.
struct WriteReviewSheet: View {
    let item: Item
    let viewModel: ReviewsViewModel

    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var rating = 0
    @State private var text = ""
    @State private var confirmDiscard = false

    private let maxLength = 1000

    /// F8: something was chosen or typed, so closing asks first.
    private var hasDraft: Bool {
        rating > 0 || !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var canPost: Bool {
        rating > 0 && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !viewModel.isSaving
    }

    /// One word for each number of stars.
    private var ratingWord: String {
        switch rating {
        case 1: L.t("لم يعجبني", "Didn't like it")
        case 2: L.t("مقبول", "It was okay")
        case 3: L.t("جيد", "Good")
        case 4: L.t("جيد جداً", "Really good")
        case 5: L.t("رائع! أنصح به", "Loved it!")
        default: L.t("اضغط على النجوم", "Tap the stars")
        }
    }

    /// Short phrases the user can tap to add to the comment.
    private var quickTags: [String] {
        [L.t("الخدمة ممتازة", "Great service"), L.t("يستحق السعر", "Good value"),
         L.t("المكان نظيف", "Clean place"), L.t("مناسب للعائلة", "Family friendly"),
         L.t("سأعود مرة أخرى", "I'd go again")]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    starsCard
                    commentCard
                    TermsNote(L.t("بنشر رأيك توافق على شروط التعليقات.", "By posting you accept the review terms."), topic: .reviews)
                }
                .padding(16)
            }
            .background(Theme.bg)
            .font(.app(15))
            .navigationTitle(L.t("اكتب رأيك", "Write a review"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.t("إلغاء", "Cancel")) {
                        if hasDraft { confirmDiscard = true } else { dismiss() }
                    }
                    .disabled(viewModel.isSaving)
                    .confirmationDialog(L.t("تجاهل رأيك؟", "Discard your review?"), isPresented: $confirmDiscard, titleVisibility: .visible) {
                        Button(L.t("تجاهل", "Discard"), role: .destructive) { dismiss() }
                        Button(L.t("متابعة الكتابة", "Keep writing"), role: .cancel) {}
                    } message: {
                        Text(L.t("لن يُحفظ ما كتبته.", "What you wrote won't be saved."))
                    }
                }
            }
            .safeAreaInset(edge: .bottom) { postBar }
        }
        .presentationDetents([.large])
        .presentationBackground(Theme.bg)
        .interactiveDismissDisabled(hasDraft || viewModel.isSaving)
        .onAppear { viewModel.errorMessage = nil }
    }

    /// The item, five big stars and the word for the chosen rating.
    private var starsCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                ItemThumb(item: item, corner: 12).frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.t("كيف كانت تجربتك؟", "How was your experience?")).font(.app(12)).foregroundStyle(Theme.muted)
                    Text(item.title).font(.app(16, .bold)).lineLimit(2)
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { star in
                    Button {
                        withAnimation(.spring(duration: 0.3)) { rating = star }
                    } label: {
                        Image(systemName: star <= rating ? "star.fill" : "star")
                            .font(.system(size: 34))
                            .foregroundStyle(star <= rating ? Theme.gold : Theme.gold.opacity(0.35))
                            .scaleEffect(star == rating ? 1.15 : 1)
                            .frame(width: 50, height: 50)
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: rating)
                    .accessibilityLabel(L.t("\(star) من 5 نجوم", "\(star) out of 5 stars"))
                    .accessibilityAddTraits(star == rating ? .isSelected : [])
                }
            }
            Text(ratingWord)
                .font(.app(15, .semibold))
                .foregroundStyle(rating == 0 ? Theme.muted : Theme.goldText)
                .contentTransition(.opacity)
        }
        .frame(maxWidth: .infinity)
        .card(padding: 18)
    }

    /// Quick tags, the comment box with a counter, and the points note.
    private var commentCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L.t("رأيك", "Your review")).font(.app(16, .bold))
            FlowTags(tags: quickTags, isOn: { text.contains($0) }) { tag in
                if text.contains(tag) { return }
                text = text.isEmpty ? tag : text.trimmingCharacters(in: .whitespaces) + (text.hasSuffix(".") ? " " : ". ") + tag
            }
            TextField(L.t("ما الذي أعجبك أو لم يعجبك؟", "What did you like or dislike?"), text: $text, axis: .vertical)
                .lineLimit(4...8)
                .padding(12)
                .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line))
                .onChange(of: text) { _, new in if new.count > maxLength { text = String(new.prefix(maxLength)) } }
            HStack {
                if let error = viewModel.errorMessage {
                    Text(error).foregroundStyle(Theme.dangerText)
                } else {
                    Label(L.t("اكسب +\(Reward.reviewPoints) نقطة مقابل رأيك", "Earn +\(Reward.reviewPoints) points for your review"), systemImage: "sparkles")
                        .foregroundStyle(Theme.goldText)
                }
                Spacer()
                Text("\(text.count)/\(maxLength)").foregroundStyle(Theme.muted).monospacedDigit()
            }
            .font(.app(11, .semibold))
        }
        .card()
    }

    private var postBar: some View {
        Button {
            Task {
                if await viewModel.post(rating: rating, text: text, item: item, session: session, catalog: catalog) { dismiss() }
            }
        } label: {
            if viewModel.isSaving {
                ProgressView().tint(.white)
            } else {
                Label(L.t("انشر رأيك", "Post review"), systemImage: "paperplane.fill")
            }
        }
        .buttonStyle(PrimaryButtonStyle(color: Theme.teal, enabled: canPost))
        .disabled(!canPost)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(.bar)
    }
}

/// Tappable tags that wrap onto new lines.
private struct FlowTags: View {
    let tags: [String]
    let isOn: (String) -> Bool
    let onTap: (String) -> Void

    var body: some View {
        WrapLayout(spacing: 8) {
            ForEach(tags, id: \.self) { tag in
                let on = isOn(tag)
                Button { onTap(tag) } label: {
                    Label(tag, systemImage: on ? "checkmark" : "plus")
                        .font(.app(12, .semibold))
                        .padding(.horizontal, 12).frame(minHeight: 34)
                        .background(on ? Theme.tealLight : Theme.bg, in: Capsule())
                        .overlay(Capsule().stroke(on ? Theme.teal : Theme.line))
                        .foregroundStyle(on ? Theme.tealText : Theme.ink)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}
