// Diratna – F4 · Pick for me and outing planner

import SwiftUI

// MARK: - Pick for me (F4)

/// "Can't decide?" Choose a day, then the app picks something that is on and says why.
struct LuckyPickView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewModel = PickViewModel()

    private var count: Int { catalog.available(on: viewModel.date, category: viewModel.category).count }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(L.t("لم تقرر إلى أين تذهب؟ اختر اليوم وسنختار لك شيئاً جميلاً.",
                         "Not sure where to go? Choose a day and we'll pick something good that's on."))
                    .font(.app(14)).foregroundStyle(Theme.muted)

                Text(L.t("أي يوم؟", "Which day?")).font(.app(14, .semibold))
                dayChips

                Text(L.t("ماذا تفضّل؟", "What are you in the mood for?")).font(.app(14, .semibold))
                categoryChips

                slot

                if let picked = viewModel.picked { reasonCard(picked) }

                Button {
                    Task { await viewModel.spin(catalog: catalog, animated: !reduceMotion) }
                } label: {
                    Label(viewModel.picked == nil ? L.t("اختر لي!", "Pick for me!") : L.t("اختر لي غيره", "Pick another"), systemImage: "dice")
                }
                .buttonStyle(GoldButtonStyle())
                .disabled(viewModel.isSpinning || count == 0 || viewModel.noneLeft)
                .sensoryFeedback(.success, trigger: viewModel.picked)

                // Sprint 4: every place for this day and choice was already picked.
                if viewModel.noneLeft {
                    VStack(alignment: .leading, spacing: 8) {
                        Label(L.t("لا توجد خيارات أخرى متاحة لهذا الاختيار حالياً. جرّب يوماً أو قسماً آخر.",
                                  "No other places are available for this choice right now. Try another day or category."),
                              systemImage: "tray")
                            .font(.app(13)).foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                        Button(L.t("ابدأ من جديد", "Start over")) { viewModel.startOver() }
                            .font(.app(13, .semibold))
                            .foregroundStyle(Theme.tealText)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line))
                }

                // Sprint 4: type what you feel like and see what fits.
                SmartSuggestionsCard()
                    .padding(.top, 8)
            }
            .padding()
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("اختر لي", "Pick for me"))
    }

    /// The next seven days.
    private var dayChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(0..<7, id: \.self) { offset in
                    Chip(title: dayTitle(offset), selected: viewModel.dayOffset == offset) { viewModel.dayOffset = offset }
                }
            }
        }
        .disabled(viewModel.isSpinning)
    }

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Chip(title: L.t("أي شيء", "Anything"), selected: viewModel.category == nil) { viewModel.category = nil }
                ForEach(ItemCategory.allCases) { category in
                    Chip(title: category.title, icon: category.icon, selected: viewModel.category == category, color: category.color) {
                        viewModel.category = category
                    }
                }
            }
        }
        .disabled(viewModel.isSpinning)
    }

    /// "Today", "Tomorrow" or "Fri 18".
    private func dayTitle(_ offset: Int) -> String {
        if offset == 0 { return L.t("اليوم", "Today") }
        if offset == 1 { return L.t("غداً", "Tomorrow") }
        let day = Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()
        return "\(Fmt.weekdayShort(day)) \(day.formatted(.dateTime.day()))"
    }

    /// The card that changes while spinning and then shows the pick.
    private var slot: some View {
        Group {
            if let item = viewModel.shown ?? viewModel.picked {
                ZStack(alignment: .bottomLeading) {
                    ItemThumb(item: item, corner: 0).frame(height: 260)
                    LinearGradient(colors: [.clear, .black.opacity(0.75)], startPoint: .center, endPoint: .bottom)
                    VStack(alignment: .leading, spacing: 6) {
                        CategoryTag(text: item.category.title, color: item.category.color)
                        Text(item.title).font(.app(22, .bold)).lineLimit(2)
                        Label(L.line(item.area, item.priceText), systemImage: "mappin.and.ellipse")
                            .font(.app(13, .medium)).opacity(0.9)
                    }
                    .foregroundStyle(.white)
                    .padding(16)
                }
                .overlay(alignment: .topTrailing) {
                    if viewModel.picked != nil {
                        Label(L.t("اخترناه لك", "Picked for you"), systemImage: "sparkles")
                            .font(.app(12, .bold))
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Theme.goldGradient, in: Capsule())
                            .foregroundStyle(Color(hex: 0x0A3E43))
                            .padding(12)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .scaleEffect(viewModel.isSpinning ? 0.97 : 1)
                .blur(radius: viewModel.isSpinning && !reduceMotion ? 1.5 : 0)
                .animation(.spring(duration: 0.35), value: viewModel.picked)
                .accessibilityElement(children: .combine)
                .accessibilityHidden(viewModel.isSpinning)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: count == 0 ? "calendar.badge.exclamationmark" : "dice.fill")
                        .font(.system(size: 46, weight: .semibold))
                        .foregroundStyle(Theme.goldText)
                        .frame(width: 96, height: 96)
                        .background(Theme.gold.opacity(0.18), in: Circle())
                    Text(count == 0 ? L.t("لا يوجد شيء في هذا اليوم", "Nothing on this day") : L.t("ماذا سيظهر لك؟", "What will you get?"))
                        .font(.app(18, .bold))
                    Text(count == 0 ? L.t("جرّب يوماً أو قسماً آخر", "Try another day or category")
                                    : L.t("الخيارات المتاحة: \(count)، اضغط الزر لتكتشف", "\(L.plural(count, "option", "options")) ready. Tap the button to find out"))
                        .font(.app(13)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                }
                .padding(20)
                .frame(maxWidth: .infinity, minHeight: 260)
                .background(Theme.card)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(Theme.line))
    }

    /// Why this item was picked, with a link to it.
    private func reasonCard(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles").font(.system(size: 14, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(LinearGradient(colors: [Color(hex: 0x4F6BD8), Color(hex: 0x8E5BD0)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 8))
                Text(L.t("لماذا هذا؟", "Why this?")).font(.app(15, .bold))
            }
            Text(viewModel.reason).font(.app(14)).lineSpacing(4)
                .contentTransition(.opacity)
                .animation(.easeInOut, value: viewModel.reason)
            NavigationLink(value: item) { Text(L.t("هيا بنا", "Let's go")) }
                .buttonStyle(PrimaryButtonStyle(color: item.category.color))
        }
        .padding(14)
        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Outing planner (F4)

/// A few questions, then a plan with up to three stops on a timeline and its total price.
/// Sprint 4: six outing styles, "why this plan" and a reason under every stop, and "Make it again" always shows a new plan.
struct PlannerView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = PlannerViewModel()

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 14) {
                    hero
                    question(1, L.t("مع من ستذهب؟", "Who's going?")) {
                        tiles(PlannerViewModel.Who.allCases, selected: viewModel.who, icon: whoIcon) { viewModel.who = $0 }
                        if viewModel.who != .alone { peopleRow }
                    }
                    question(2, L.t("متى؟", "When?")) {
                        tiles(PlannerViewModel.When.allCases, selected: viewModel.when, icon: whenIcon) { viewModel.when = $0 }
                    }
                    question(3, L.t("نوع النزهة", "Outing style")) {
                        styleGrid
                    }
                    question(4, L.t("الميزانية للمجموعة", "Budget for the group")) {
                        WrapLayout(spacing: 8) {
                            ForEach(PlannerViewModel.Budget.allCases) { b in
                                Chip(title: b.title, selected: viewModel.budget == b) { viewModel.budget = b }
                            }
                        }
                    }

                    if !viewModel.plan.isEmpty {
                        planCard.id("plan")
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        if viewModel.noneLeft {
                            noneLeftNote.id("noneLeft")
                                .transition(.opacity)
                        }
                    } else if viewModel.hasSearched {
                        EmptyStateView(icon: "map", title: L.t("لم نجد ما يناسبك", "Nothing fits"),
                                       message: L.t("جرّب ميزانية أكبر أو وقتاً آخر.", "Try a bigger budget or another time."))
                            .card()
                    }
                }
                .padding(16)
                .frame(maxWidth: 640)
                .frame(maxWidth: .infinity)
            }
            .background(Theme.bg)
            .safeAreaInset(edge: .bottom) {
                Button {
                    withAnimation(.spring(duration: 0.45)) { viewModel.makePlan(catalog: catalog) }
                    Task {
                        try? await Task.sleep(for: .milliseconds(150)) // let the plan appear first
                        withAnimation(.easeInOut(duration: 0.5)) {
                            if viewModel.noneLeft {
                                proxy.scrollTo("noneLeft", anchor: .bottom)
                            } else {
                                proxy.scrollTo("plan", anchor: .top)
                            }
                        }
                    }
                } label: {
                    Label(buttonTitle, systemImage: viewModel.plan.isEmpty ? "wand.and.stars" : "arrow.triangle.2.circlepath")
                }
                .buttonStyle(GoldButtonStyle())
                .disabled(viewModel.noneLeft)
                .opacity(viewModel.noneLeft ? 0.55 : 1)
                .sensoryFeedback(.success, trigger: viewModel.planNumber) { _, new in new > 0 }
                .padding(.horizontal, 16).padding(.vertical, 10)
                .background(.bar)
            }
        }
        .onChange(of: answers) { withAnimation { viewModel.reset() } }
        .navigationTitle(L.t("خطّط نزهتك", "Plan your outing"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L.t("إغلاق", "Close")) { dismiss() } } }
        .appDestinations()
    }

    /// All the answers together, to notice when one of them changes.
    private var answers: [Int] {
        [viewModel.who.id, viewModel.when.id, viewModel.mood.id, viewModel.budget.id, viewModel.people]
    }

    /// "Make my plan" first, then "Make it again" (Sprint 4: it always gives another plan), and a clear end.
    private var buttonTitle: String {
        if viewModel.plan.isEmpty { return L.t("أعدّ لي خطة", "Make my plan") }
        return viewModel.noneLeft ? L.t("لا توجد خطط أخرى", "No other plans") : L.t("خطة أخرى", "Make it again")
    }

    private var hero: some View {
        HStack(spacing: 14) {
            Image(systemName: "map.fill")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(Theme.goldText)
                .frame(width: 54, height: 54)
                .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(L.t("نزهتك كما تحب", "Your outing, your way")).font(.app(18, .bold))
                Text(L.t("أجب عن ٤ أسئلة وسنرتّب لك ٣ محطات تناسب نوع نزهتك ووقتك وميزانيتك.",
                         "Answer 4 quick questions and we'll line up 3 stops that fit your style, time and budget."))
                    .font(.app(13)).opacity(0.9)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(16)
        .background(Theme.headerGradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    /// A numbered question card.
    private func question<Content: View>(_ n: Int, _ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text("\(n)").font(.app(13, .bold)).foregroundStyle(.white)
                    .frame(width: 26, height: 26).background(Theme.teal, in: Circle())
                Text(title).font(.app(16, .bold))
            }
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    /// Big square choices with an icon, four in a row.
    private func tiles<T: Identifiable & Hashable>(_ options: [T], selected: T, icon: @escaping (T) -> String,
                                                   action: @escaping (T) -> Void) -> some View where T: PlannerOption {
        HStack(spacing: 8) {
            ForEach(options) { option in
                let on = option == selected
                Button { withAnimation(.snappy) { action(option) } } label: {
                    VStack(spacing: 6) {
                        Image(systemName: icon(option)).font(.system(size: 20, weight: .semibold))
                            .symbolEffect(.bounce, value: on)
                        Text(option.title).font(.app(12, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity, minHeight: 70)
                    .background(on ? Theme.teal : Theme.bg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(on ? Theme.teal : Theme.line))
                    .foregroundStyle(on ? .white : Theme.ink)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.title)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }

    /// Sprint 4: the six outing styles, three in a row, each with a short hint under its name.
    private var styleGrid: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 3), spacing: 8) {
            ForEach(PlannerViewModel.Mood.allCases) { style in
                let on = style == viewModel.mood
                Button { withAnimation(.snappy) { viewModel.mood = style } } label: {
                    VStack(spacing: 5) {
                        Image(systemName: moodIcon(style)).font(.system(size: 20, weight: .semibold))
                            .symbolEffect(.bounce, value: on)
                        Text(style.title).font(.app(13, .bold)).lineLimit(1).minimumScaleFactor(0.8)
                        Text(style.hint)
                            .font(.app(10))
                            .multilineTextAlignment(.center)
                            .lineLimit(2, reservesSpace: true)
                            .minimumScaleFactor(0.85)
                            .foregroundStyle(on ? Color.white.opacity(0.85) : Theme.muted)
                    }
                    .padding(.horizontal, 6).padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(on ? Theme.teal : Theme.bg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(on ? Theme.teal : Theme.line))
                    .foregroundStyle(on ? .white : Theme.ink)
                    .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(L.line(style.title, style.hint))
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
    }

    private var peopleRow: some View {
        HStack {
            Label(L.t("عدد الأشخاص", "People"), systemImage: "person.2").font(.app(14, .semibold))
            Spacer()
            Stepper(value: $viewModel.people, in: 2...10) {
                Text("\(viewModel.people)").font(.app(17, .bold)).contentTransition(.numericText())
            }
            .fixedSize()
        }
        .padding(12)
        .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14))
    }

    private func whoIcon(_ w: PlannerViewModel.Who) -> String {
        switch w { case .alone: "person.fill"; case .friends: "person.3.fill"; case .family: "figure.2.and.child.holdinghands"; case .kids: "figure.and.child.holdinghands" }
    }
    private func whenIcon(_ w: PlannerViewModel.When) -> String {
        switch w { case .morning: "sunrise.fill"; case .afternoon: "sun.max.fill"; case .evening: "moon.stars.fill" }
    }
    private func moodIcon(_ m: PlannerViewModel.Mood) -> String {
        switch m {
        case .fun: "party.popper.fill"
        case .adventure: "figure.climbing"
        case .heritage: "building.columns.fill"
        case .relax: "leaf.fill"
        case .learn: "book.fill"
        case .food: "fork.knife"
        }
    }

    // MARK: The plan

    private var planCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.isTomorrow ? L.t("خطتك غداً", "Your plan for tomorrow") : L.t("خطتك اليوم", "Your plan for today"))
                        .font(.app(18, .bold))
                    Text(L.t("المحطات: \(viewModel.plan.count) · الأشخاص: \(viewModel.groupSize)",
                             "\(L.plural(viewModel.plan.count, "stop", "stops")) · \(L.plural(viewModel.groupSize, "person", "people"))"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                Spacer()
                // Sprint 4: the number changes with every new plan, so the user sees it is another one.
                if viewModel.planNumber > 1 {
                    Text(L.t("الخطة \(viewModel.planNumber)", "Plan \(viewModel.planNumber)"))
                        .font(.app(12, .bold)).foregroundStyle(Theme.goldText)
                        .padding(.horizontal, 10).padding(.vertical, 5)
                        .background(Theme.gold.opacity(0.15), in: Capsule())
                        .contentTransition(.numericText())
                } else {
                    Image(systemName: "checkmark.seal.fill").font(.system(size: 26)).foregroundStyle(Theme.success)
                }
            }

            whyBox

            VStack(spacing: 0) {
                ForEach(Array(viewModel.plan.enumerated()), id: \.element.id) { index, stop in
                    stopRow(stop, isLast: index == viewModel.plan.count - 1)
                }
            }

            costBox

            // F4: send the plan to the people going, with its times, places and total.
            ShareLink(item: planText) {
                Label(L.t("شارك الخطة", "Share the plan"), systemImage: "square.and.arrow.up")
                    .font(.app(15, .semibold))
                    .foregroundStyle(Theme.tealText)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)

            Label(L.t("الأوقات مقترحة حسب ساعات العمل. تأكّد منها قبل الذهاب.", "Times are suggested from the opening hours. Check before you go."),
                  systemImage: "info.circle")
                .font(.app(11)).foregroundStyle(Theme.muted)
        }
        .card(padding: 16)
    }

    /// F4: the plan as a short message: one line per stop, then the total.
    private var planText: String {
        let heading = viewModel.isTomorrow ? L.t("خطتنا غداً من ديرتنا:", "Our plan for tomorrow, from Diratna:")
                                           : L.t("خطتنا اليوم من ديرتنا:", "Our plan for today, from Diratna:")
        let stops = viewModel.plan.map { stop in
            "• \(Fmt.hour(stop.hour)): \(stop.item.title) (\(stop.item.area))"
        }
        let price = viewModel.hasUnknownPrices ? L.t("\(Fmt.price(viewModel.total)) + تذاكر", "\(Fmt.price(viewModel.total)) + tickets")
                                               : Fmt.price(viewModel.total)
        let total = L.t("المجموع لـ \(viewModel.groupSize): \(price)", "Total for \(viewModel.groupSize): \(price)")
        return ([heading] + stops + [total]).joined(separator: "\n")
    }

    /// Sprint 4: why this plan fits the answers. Apple Intelligence words it when it is on the device.
    private var whyBox: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "sparkles").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 26, height: 26)
                    .background(LinearGradient(colors: [Color(hex: 0x4F6BD8), Color(hex: 0x8E5BD0)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 8))
                    .accessibilityHidden(true)
                Text(L.t("لماذا هذه الخطة؟", "Why this plan?")).font(.app(14, .bold))
            }
            Text(viewModel.summary)
                .font(.app(13)).lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
                .animation(.easeInOut, value: viewModel.summary)
            if viewModel.summaryByAI {
                Text(L.t("صاغها Apple Intelligence", "Written by Apple Intelligence"))
                    .font(.app(10)).foregroundStyle(Theme.muted)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    /// One stop on the timeline: time, a dot and line, then the place card with why it was chosen.
    private func stopRow(_ stop: PlannerViewModel.Stop, isLast: Bool) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                Text(Fmt.hour(stop.hour)).font(.app(11, .bold)).foregroundStyle(Theme.tealText)
                    .frame(width: 58)
                Circle().fill(stop.item.category.color).frame(width: 12, height: 12)
                    .overlay(Circle().stroke(.white, lineWidth: 2)).padding(.top, 6)
                if !isLast {
                    Rectangle().fill(Theme.line).frame(width: 2).frame(maxHeight: .infinity)
                }
            }
            NavigationLink(value: stop.item) {
                HStack(spacing: 12) {
                    ItemThumb(item: stop.item, corner: 12).frame(width: 64, height: 64)
                    VStack(alignment: .leading, spacing: 4) {
                        CategoryTag(text: stop.item.category.title, color: stop.item.category.color)
                        Text(stop.item.title).font(.app(14, .bold)).lineLimit(2).multilineTextAlignment(.leading)
                        Text(stop.item.priceNote ?? Fmt.price(viewModel.cost(of: stop.item)))
                            .font(.app(12, .bold)).foregroundStyle(stop.item.category.textColor)
                        reasonChips(stop.item)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.forward").font(.system(size: 12, weight: .bold)).foregroundStyle(Theme.muted)
                }
                .padding(10)
                .background(Theme.bg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
            .padding(.bottom, isLast ? 0 : 12)
        }
    }

    /// Sprint 4: the chosen style when the stop is that style (or "another idea" when it is not), plus a few facts.
    private func reasonChips(_ item: Item) -> some View {
        let fits = viewModel.match(item) == 2
        return WrapLayout(spacing: 4) {
            Label(fits ? viewModel.mood.title : L.t("فكرة أخرى", "Another idea"),
                  systemImage: fits ? moodIcon(viewModel.mood) : "lightbulb")
                .padding(.horizontal, 7).padding(.vertical, 3)
                .background(fits ? Theme.tealLight : Theme.card, in: Capsule())
                .foregroundStyle(fits ? Theme.tealText : Theme.muted)
            ForEach(viewModel.reasons(for: item), id: \.self) { fact in
                Text(fact)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Theme.card, in: Capsule())
                    .foregroundStyle(Theme.muted)
            }
        }
        .font(.app(10, .semibold))
        .lineLimit(1)
    }

    /// Sprint 4: shown when every plan for these answers was already shown.
    private var noneLeftNote: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(L.t("عرضنا لك كل الخطط المتاحة لهذه الاختيارات. غيّر أحد الاختيارات، أو ابدأ من جديد لتراها مرة أخرى.",
                      "You've seen every plan for these choices. Change a choice, or start over to see them again."),
                  systemImage: "tray")
                .font(.app(13)).foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Button(L.t("ابدأ من جديد", "Start over")) {
                withAnimation(.spring(duration: 0.45)) { viewModel.startOver(catalog: catalog) }
            }
            .font(.app(13, .semibold))
            .foregroundStyle(Theme.tealText)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line))
    }

    /// Total for the group, and a bar showing how much of the budget it uses.
    private var costBox: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(L.t("المجموع لـ \(viewModel.groupSize)", "Total for \(viewModel.groupSize)")).font(.app(14, .semibold))
                Spacer()
                Text(viewModel.hasUnknownPrices ? L.t("\(Fmt.price(viewModel.total)) + تذاكر", "\(Fmt.price(viewModel.total)) + tickets") : Fmt.price(viewModel.total))
                    .font(.app(22, .bold)).foregroundStyle(Theme.tealText)
            }
            if let limit = viewModel.budget.limit, limit > 0 {
                ProgressView(value: min(viewModel.total, limit), total: limit).tint(Theme.gold)
                if let left = viewModel.left, left > 0 {
                    Text(L.t("يتبقى لك \(Fmt.price(left)) من الميزانية", "\(Fmt.price(left)) left from your budget"))
                        .font(.app(12, .semibold)).foregroundStyle(Theme.successText)
                }
            }
            if viewModel.hasUnknownPrices {
                Text(L.t("أسعار بعض الأماكن متغيرة، لذلك لم تُحتسب في المجموع.", "Some places have prices that vary, so they are not in the total."))
                    .font(.app(11)).foregroundStyle(Theme.muted)
            }
        }
        .padding(14)
        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Anything the planner shows as a choice tile.
protocol PlannerOption { var title: String { get } }
extension PlannerViewModel.Who: PlannerOption {}
extension PlannerViewModel.When: PlannerOption {}
extension PlannerViewModel.Mood: PlannerOption {}
