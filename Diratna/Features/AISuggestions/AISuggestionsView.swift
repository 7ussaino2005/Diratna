// Diratna – F4 · Enhanced AI suggestions & smart outing planner screen (Sprint 4)

import SwiftUI

/// Entry card linking to the Sprint 4 AI suggestions & smart planner screen (drop into `LuckyAndPlanner.swift` or `HomeView.swift`).
struct AISuggestionsLink: View {
    var body: some View {
        NavigationLink {
            AISuggestionsView()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "sparkles.rectangle.stack.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 46, height: 46)
                    .background(
                        LinearGradient(
                            colors: [Color(hex: 0x4F6BD8), Color(hex: 0x8E5BD0)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                    )
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.t("اقتراحات ذكية وخطة قريبة", "Smart AI picks & route planner"))
                        .font(.app(15, .bold)).foregroundStyle(Theme.ink)
                    Text(L.t("نسبة توافق، مسافة بين المحطات، تبديل وحفظ الخطة", "Match score, stop distance, swap stops & save plans"))
                        .font(.app(12)).foregroundStyle(Theme.muted).lineLimit(2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.muted)
            }
            .card(padding: 12)
        }
        .buttonStyle(.plain)
    }
}

/// Sprint 4 screen combining ranked AI suggestions with an area-aware, swappable, saveable outing plan.
struct AISuggestionsView: View {
    @Environment(CatalogViewModel.self) private var catalog
    @State private var viewModel = AISuggestionsViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                preferencesCard
                suggestionsSection
                plannerSection
                if !viewModel.savedStore.plans.isEmpty {
                    savedPlansSection
                }
            }
            .padding(16)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("اقتراحات ذكية", "AI Suggestions"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.refreshSuggestions(in: catalog.items)
            await viewModel.polishTopSuggestion()
        }
        .onChange(of: viewModel.preferences) {
            withAnimation(.snappy) {
                viewModel.refreshSuggestions(in: catalog.items)
                viewModel.resetPlan()
            }
        }
    }

    // MARK: Preferences

    private var preferencesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(L.t("اضبط تفضيلاتك", "Tune your preferences"), systemImage: "slider.horizontal.3")
                .font(.app(16, .bold))

            controlRow(L.t("المود", "Mood")) {
                ForEach(PlannerViewModel.Mood.allCases) { mood in
                    Chip(title: mood.title, selected: viewModel.preferences.mood == mood) {
                        viewModel.preferences.mood = mood
                    }
                }
            }

            controlRow(L.t("مع منو؟", "Who's going?")) {
                ForEach(PlannerViewModel.Who.allCases) { who in
                    Chip(title: who.title, selected: viewModel.preferences.who == who) {
                        viewModel.preferences.who = who
                    }
                }
            }

            if viewModel.preferences.who != .alone {
                Stepper(value: $viewModel.preferences.people, in: 2...10) {
                    Text(L.t("عدد الأشخاص: \(viewModel.preferences.people)", "Group size: \(viewModel.preferences.people)"))
                        .font(.app(14, .semibold))
                }
            }

            controlRow(L.t("الوقت", "Time of day")) {
                ForEach(PlannerViewModel.When.allCases) { when in
                    Chip(title: when.title, selected: viewModel.preferences.when == when) {
                        viewModel.preferences.when = when
                    }
                }
            }

            controlRow(L.t("الميزانية للمجموعة", "Group budget")) {
                ForEach(PlannerViewModel.Budget.allCases) { budget in
                    Chip(title: budget.title, selected: viewModel.preferences.budget == budget) {
                        viewModel.preferences.budget = budget
                    }
                }
            }

            controlRow(L.t("قريب من منطقة (اختياري)", "Near area (optional)")) {
                Chip(title: L.t("أي منطقة", "Any area"), selected: viewModel.preferences.preferredAreaID == nil) {
                    viewModel.preferences.preferredAreaID = nil
                }
                ForEach(Area.all) { area in
                    Chip(title: area.title, selected: viewModel.preferences.preferredAreaID == area.id) {
                        viewModel.preferences.preferredAreaID = area.id
                    }
                }
            }

            WrapLayout(spacing: 8) {
                Chip(title: L.t("للنساء فقط", "Women only"), icon: "person.fill", selected: viewModel.preferences.womenOnly) {
                    viewModel.preferences.womenOnly.toggle()
                }
                Chip(title: L.t("مناسب لكبار السن", "Senior friendly"), icon: "figure.walk", selected: viewModel.preferences.seniorFriendly) {
                    viewModel.preferences.seniorFriendly.toggle()
                }
            }
        }
        .card(padding: 16)
    }

    private func controlRow<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.app(13, .semibold)).foregroundStyle(Theme.muted)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) { content() }
            }
        }
    }

    // MARK: Ranked AI suggestions

    private var suggestionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(L.t("أفضل الاختيارات لك", "Top picks for you"), systemImage: "sparkles")
                    .font(.app(17, .bold))
                Spacer()
                Button(L.t("تحديث", "Refresh")) {
                    viewModel.refreshSuggestions(in: catalog.items)
                    Task { await viewModel.polishTopSuggestion() }
                }
                .font(.app(13, .semibold))
                .foregroundStyle(Theme.tealText)
            }

            if viewModel.suggestions.isEmpty {
                EmptyStateView(
                    icon: "sparkles",
                    title: L.t("ما في اقتراحات مطابقة", "No matching suggestions"),
                    message: L.t("جرّب تغيير المود أو الفلاتر", "Try changing your mood or filters")
                )
                .card()
            } else {
                ForEach(viewModel.suggestions) { suggestion in
                    NavigationLink(value: suggestion.item) {
                        suggestionCard(suggestion)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func suggestionCard(_ suggestion: AISuggestion) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 12) {
                ItemThumb(item: suggestion.item, corner: 12)
                    .frame(width: 72, height: 72)

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        CategoryTag(text: suggestion.item.category.title, color: suggestion.item.category.color)
                        Text(L.t("\(suggestion.matchPercent)% توافق", "\(suggestion.matchPercent)% match"))
                            .font(.app(11, .bold))
                            .padding(.horizontal, 8).padding(.vertical, 3)
                            .background(Theme.gold.opacity(0.22), in: Capsule())
                            .foregroundStyle(Theme.goldText)
                    }
                    Text(suggestion.item.title)
                        .font(.app(15, .bold)).foregroundStyle(Theme.ink)
                        .lineLimit(2).multilineTextAlignment(.leading)
                    Text(L.line(suggestion.item.area, suggestion.item.priceText))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
            }

            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Theme.tealText)
                    .padding(.top, 2)
                Text(suggestion.reason)
                    .font(.app(12)).foregroundStyle(Theme.ink.opacity(0.85))
                    .lineSpacing(3).multilineTextAlignment(.leading)
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .card(padding: 12)
    }

    // MARK: Smart outing planner

    private var plannerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(L.t("خطة طلعة ذكية ومتقاربة", "Smart nearby outing plan"), systemImage: "map.fill")
                .font(.app(17, .bold))

            Button {
                withAnimation(.spring(duration: 0.4)) {
                    viewModel.generatePlan(in: catalog.items)
                }
            } label: {
                Label(
                    viewModel.plan.isEmpty ? L.t("سوّ لي خطة متقاربة", "Build nearby plan") : L.t("إعادة التخطيط", "Rebuild plan"),
                    systemImage: "wand.and.stars"
                )
            }
            .buttonStyle(GoldButtonStyle())

            if let notice = viewModel.notice {
                Text(notice)
                    .font(.app(12, .semibold))
                    .foregroundStyle(Theme.tealText)
            }

            if !viewModel.plan.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(viewModel.isTomorrow ? L.t("خطة باجر", "Tomorrow's plan") : L.t("خطة اليوم", "Today's plan"))
                                .font(.app(16, .bold))
                            let summary = L.t(
                                "\(viewModel.plan.count) محطات · \(viewModel.preferences.groupSize) أشخاص",
                                "\(L.plural(viewModel.plan.count, "stop", "stops")) · \(L.plural(viewModel.preferences.groupSize, "person", "people"))"
                            )
                            Text(summary).font(.app(12)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        if viewModel.totalDistanceKm > 0 {
                            Text(OutingRouteHelper.label(distanceKm: viewModel.totalDistanceKm))
                                .font(.app(11, .semibold))
                                .padding(.horizontal, 10).padding(.vertical, 5)
                                .background(Theme.tealLight, in: Capsule())
                                .foregroundStyle(Theme.tealText)
                        }
                    }

                    ForEach(Array(viewModel.plan.enumerated()), id: \.element.id) { index, stop in
                        stopRow(stop, index: index)
                    }

                    HStack {
                        Text(L.t("المجموع التقديري", "Estimated total")).font(.app(14, .semibold))
                        Spacer()
                        Text(viewModel.hasUnknownPrices
                             ? L.t("\(Fmt.price(viewModel.totalCost)) + تذاكر", "\(Fmt.price(viewModel.totalCost)) + tickets")
                             : Fmt.price(viewModel.totalCost))
                            .font(.app(18, .bold)).foregroundStyle(Theme.tealText)
                    }
                    .padding(12)
                    .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    HStack(spacing: 10) {
                        Button {
                            withAnimation(.snappy) { viewModel.saveCurrentPlan() }
                        } label: {
                            Label(L.t("حفظ الخطة", "Save plan"), systemImage: "bookmark.fill")
                                .font(.app(14, .semibold))
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(Theme.teal, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.plain)

                        ShareLink(item: viewModel.shareText) {
                            Label(L.t("مشاركة", "Share"), systemImage: "square.and.arrow.up")
                                .font(.app(14, .semibold))
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.line))
                                .foregroundStyle(Theme.ink)
                        }
                    }
                }
                .card(padding: 14)
            } else if viewModel.hasPlanned {
                EmptyStateView(
                    icon: "map",
                    title: L.t("ما لقينا محطات مناسبة", "No stops fit these settings"),
                    message: L.t("جرّب رفع الميزانية أو تغيير الوقت", "Try raising the budget or changing the time of day")
                )
                .card()
            }
        }
    }

    private func stopRow(_ stop: PlannedStop, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let dist = stop.distanceFromPreviousKm {
                Label(OutingRouteHelper.label(distanceKm: dist), systemImage: "car.fill")
                    .font(.app(11, .medium))
                    .foregroundStyle(Theme.muted)
                    .padding(.leading, 4)
            }

            HStack(spacing: 10) {
                Text(Fmt.hour(stop.hour))
                    .font(.app(11, .bold))
                    .foregroundStyle(Theme.tealText)
                    .frame(width: 56)

                NavigationLink(value: stop.item) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(stop.item.title).font(.app(14, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
                        Text(L.line(stop.item.area, stop.item.priceNote ?? Fmt.price(stop.item.price * Double(viewModel.preferences.groupSize))))
                            .font(.app(12)).foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)

                Button {
                    withAnimation(.snappy) { viewModel.swapStop(at: index, in: catalog.items) }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 14, weight: .semibold))
                        .frame(width: 36, height: 36)
                        .background(Theme.card, in: Circle())
                        .overlay(Circle().stroke(Theme.line))
                        .foregroundStyle(Theme.tealText)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(L.t("تبديل \(stop.item.title)", "Swap \(stop.item.title)"))
            }
            .padding(10)
            .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    // MARK: Saved plans

    private var savedPlansSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(L.t("خططي المحفوظة", "Saved plans"), systemImage: "bookmark")
                .font(.app(16, .bold))

            ForEach(viewModel.savedStore.plans) { saved in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("\(saved.moodTitle) · \(L.plural(saved.groupSize, L.t("شخص", "person"), L.t("أشخاص", "people")))")
                            .font(.app(14, .bold))
                        Spacer()
                        Button {
                            withAnimation(.snappy) { viewModel.savedStore.delete(id: saved.id) }
                        } label: {
                            Image(systemName: "trash").font(.system(size: 13)).foregroundStyle(Theme.dangerText)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L.t("حذف الخطة", "Delete plan"))
                    }

                    Text(saved.stops.map { "\(Fmt.hour($0.hour)) \($0.title)" }.joined(separator: " → "))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                        .lineLimit(2)

                    Text(L.line(Fmt.day(saved.createdAt), Fmt.price(saved.estimatedTotal)))
                        .font(.app(11, .semibold)).foregroundStyle(Theme.tealText)
                }
                .card(padding: 12)
            }
        }
    }
}
