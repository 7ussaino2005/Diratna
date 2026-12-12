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
                Text(L.t("محتار وين تروح؟ اختار اليوم ونختار لك شي حلو.",
                         "Not sure where to go? Choose a day and we'll pick something good that's on."))
                    .font(.app(14)).foregroundStyle(Theme.muted)

                Text(L.t("أي يوم؟", "Which day?")).font(.app(14, .semibold))
                dayChips

                Text(L.t("شنو تبي؟", "What are you in the mood for?")).font(.app(14, .semibold))
                categoryChips

                Text(L.t("في هاليوم فيه \(count) خيار", "\(L.plural(count, "option", "options")) on this day"))
                    .font(.app(13)).foregroundStyle(Theme.muted)

                slot

                if let picked = viewModel.picked { reasonCard(picked) }

                Button {
                    Task { await viewModel.spin(catalog: catalog, animated: !reduceMotion) }
                } label: {
                    Label(viewModel.picked == nil ? L.t("اختار لي!", "Pick for me!") : L.t("اختار لي غيره", "Pick another"), systemImage: "dice")
                }
                .buttonStyle(GoldButtonStyle())
                .disabled(viewModel.isSpinning || count == 0)
                .sensoryFeedback(.success, trigger: viewModel.picked)
            }
            .padding()
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("اختار لي", "Pick for me"))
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
                Chip(title: L.t("أي شي", "Anything"), selected: viewModel.category == nil) { viewModel.category = nil }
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
        if offset == 1 { return L.t("بكرة", "Tomorrow") }
        let day = Calendar.current.date(byAdding: .day, value: offset, to: Date()) ?? Date()
        return "\(Fmt.weekdayShort(day)) \(day.formatted(.dateTime.day()))"
    }

    /// The card that changes while spinning and then shows the pick.
    private var slot: some View {
        Group {
            if let item = viewModel.shown ?? viewModel.picked {
                VStack(alignment: .leading, spacing: 0) {
                    ItemThumb(item: item, corner: 0).frame(height: 170)
                    HStack {
                        VStack(alignment: .leading) {
                            Text(item.title).font(.app(16, .bold))
                            Text(L.line(item.area, item.priceText)).font(.app(12)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        CategoryTag(text: item.category.title, color: item.category.color)
                    }
                    .padding(14)
                }
                .background(Theme.card)
                .accessibilityElement(children: .combine)
                .accessibilityHidden(viewModel.isSpinning)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "gift").font(.system(size: 54, weight: .light)).foregroundStyle(Theme.tealText)
                    Text(count == 0 ? L.t("ما في شي هاليوم", "Nothing on this day") : L.t("شنو بيطلع لك؟", "What will you get?"))
                        .font(.app(16, .bold))
                    Text(count == 0 ? L.t("جرّب يوم أو قسم ثاني", "Try another day or category") : L.t("اضغط الزر وشوف", "Tap the button to find out"))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, minHeight: 230)
                .background(Theme.card)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Theme.line))
    }

    /// Why this item was picked, with a link to it.
    private func reasonCard(_ item: Item) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L.t("ليش هذا؟", "Why this?"), systemImage: "sparkles").font(.app(15, .bold))
            Text(viewModel.reason).font(.app(14)).lineSpacing(4)
            NavigationLink(value: item) { Text(L.t("يلا نروح", "Let's go")) }
                .buttonStyle(PrimaryButtonStyle(color: item.category.color))
        }
        .padding(14)
        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Outing planner (F4)

/// A few questions, then a plan with up to three stops and its total price.
struct PlannerView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = PlannerViewModel()

    var body: some View {
        Form {
            Section {
                Picker(L.t("مع منو؟", "Who's going?"), selection: $viewModel.who) {
                    ForEach(PlannerViewModel.Who.allCases) { Text($0.title).tag($0) }
                }
                Picker(L.t("متى؟", "When?"), selection: $viewModel.when) {
                    ForEach(PlannerViewModel.When.allCases) { Text($0.title).tag($0) }
                }
                Picker(L.t("شنو المود؟", "Mood"), selection: $viewModel.mood) {
                    ForEach(PlannerViewModel.Mood.allCases) { Text($0.title).tag($0) }
                }
            }
            Section {
                if viewModel.who != .alone {
                    Stepper(value: $viewModel.people, in: 2...10) {
                        LabeledContent(L.t("عدد الأشخاص", "People"), value: "\(viewModel.people)")
                    }
                }
                Picker(L.t("الميزانية", "Budget"), selection: $viewModel.budget) {
                    ForEach(PlannerViewModel.Budget.allCases) { Text($0.title).tag($0) }
                }
            } header: {
                Text(L.t("الميزانية", "Budget"))
            } footer: {
                Text(L.t("الميزانية للمجموعة كلها.", "The budget is for the whole group."))
            }
            Section {
                Button(L.t("سوّ لي خطة", "Make my plan")) {
                    withAnimation { viewModel.makePlan(catalog: catalog) }
                }
                .frame(maxWidth: .infinity)
            }
            if !viewModel.plan.isEmpty {
                Section {
                    ForEach(viewModel.plan) { stop in
                        NavigationLink(value: stop.item) { stopRow(stop) }
                    }
                } header: {
                    Text(viewModel.isTomorrow ? L.t("خطتك باجر", "Your plan for tomorrow") : L.t("خطتك اليوم", "Your plan for today"))
                } footer: {
                    Text(L.t("الأوقات مقترحة حسب ساعات العمل. تأكد قبل لا تروح.", "Times are suggested from the opening hours. Check before you go."))
                }
                costSection
            } else if viewModel.hasSearched {
                Section {
                    Text(L.t("ما لقينا شي يناسبك. جرّب ميزانية أكبر أو مود ثاني.",
                             "Nothing fits. Try a bigger budget or another mood."))
                        .foregroundStyle(Theme.muted)
                }
            }
        }
        .font(.app(15))
        .onChange(of: answers) { viewModel.reset() }
        .navigationTitle(L.t("خطط طلعتك", "Plan your outing"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L.t("إغلاق", "Close")) { dismiss() } } }
        .appDestinations()
    }

    /// All the answers together, to notice when one of them changes.
    private var answers: [Int] {
        [viewModel.who.id, viewModel.when.id, viewModel.mood.id, viewModel.budget.id, viewModel.people]
    }

    /// Total price for the group and what is left of the budget.
    private var costSection: some View {
        Section {
            LabeledContent(L.t("المجموع (\(viewModel.groupSize))", "Total for \(viewModel.groupSize)"), value: Fmt.price(viewModel.total))
                .fontWeight(.bold)
            if let left = viewModel.left, left > 0 {
                LabeledContent(L.t("الباقي من ميزانيتك", "Left from your budget"), value: Fmt.price(left))
                    .foregroundStyle(Theme.successText)
            }
        } header: {
            Text(L.t("التكلفة", "Cost"))
        } footer: {
            if viewModel.hasUnknownPrices {
                Text(L.t("بعض الأماكن سعرها يختلف وما انحسبت في المجموع.", "Some places have prices that vary, so they are not in the total."))
            }
        }
    }

    /// One stop: suggested time, name, place and price.
    private func stopRow(_ stop: PlannerViewModel.Stop) -> some View {
        HStack {
            ItemThumb(item: stop.item).frame(width: 48, height: 48)
            VStack(alignment: .leading) {
                Text(Fmt.hour(stop.hour)).font(.app(13, .bold)).foregroundStyle(Theme.tealText)
                Text(stop.item.title).font(.app(14, .semibold))
                Text(L.line(stop.item.place, stop.item.time)).font(.app(12)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 8)
            Text(stop.item.priceNote ?? Fmt.price(viewModel.cost(of: stop.item)))
                .font(.app(13, .bold)).foregroundStyle(stop.item.category.textColor)
        }
    }
}
