// Diratna – F9 · Shop listings and their status

import SwiftUI
import PhotosUI

// MARK: - Submit a listing request (F9)

/// Shops and organizers send a request. It appears in the app only after an admin approves it.
/// Pass `editing` to fix and resend a rejected request.
/// Sprint 4: Activity Providers and Community Hosts each get their own version of the form
/// (header, colour, wording and steps), with a live preview and a send button that stays on screen.
/// The fields, the checks and the sending are the same for both.
struct SubmitRequestView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var form: RequestFormViewModel
    @State private var viewModel = RequestsViewModel()
    @State private var picked: [PhotosPickerItem] = []
    @State private var loadingPhotos = false
    /// Picked photos that could not be opened, said under the photo grid.
    @State private var photoProblem: String?
    @State private var sending = false
    @State private var sent = false
    /// Toggled when the sent screen appears, so the paper plane bounces on arrival.
    @State private var sentBounce = false
    @AccessibilityFocusState private var sentFocus: Bool
    /// Sprint 4: one step at a time, with a progress bar and Back / Next.
    @State private var stepIndex = 0
    /// Which way the last move went, so the new step slides in from the side the user is moving to.
    @State private var movingForward = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Sprint 4: what to do after "OK" on the "sent" message. Nil closes the page.
    private let onSent: (() -> Void)?
    /// Sprint 4: Community Hosts get the meetup version of the form; providers and admins the business version.
    private let isHost: Bool

    /// Starts empty, or with a rejected request to fix.
    init(type: UserType, editing: ListingRequest? = nil, onSent: (() -> Void)? = nil) {
        _form = State(initialValue: RequestFormViewModel(type: type, editing: editing))
        self.onSent = onSent
        isHost = type == .host
    }

    /// Sprint 4: an organizer sends listings only after the admin verifies their details.
    private var waitsForVerification: Bool { session.user?.mayAddListings == false }

    /// The same rule as before the redesign: the button stays off until everything is ready, and while
    /// picked photos are still being prepared, so a request is never sent without them.
    private var canSend: Bool {
        form.problem == nil && !sending && !loadingPhotos && session.user?.canAct != false && !waitsForVerification
    }

    /// Teal for providers, the meetups green for hosts.
    private var accent: Color { isHost ? ItemCategory.gatherings.color : Theme.teal }
    /// The same colour for text and outlines, readable in Light and Dark mode.
    private var accentText: Color { isHost ? ItemCategory.gatherings.textColor : Theme.tealText }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // A rejection reason stays on every step.
                    rejectionNotice
                    // The whole step slides as one page: its introduction and notices move with it, and the page
                    // that leaves passes behind the new one instead of sitting above it.
                    ZStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 16) {
                            if stepIndex == 0 { header }
                            if stepIndex == 0 || step == .confirm { accountNotices }
                            stepPage
                        }
                        .id(step)
                        .transition(pageTransition)
                    }
                    .disabled(sending) // what is sent is what was checked: nothing changes while it uploads
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 20)
                .id("top")
            }
            // Each step opens at the top of its page, once; the page is not held there while it is filled in.
            .onChange(of: stepIndex) {
                withAnimation(reduceMotion ? nil : .snappy(duration: 0.32)) { proxy.scrollTo("top", anchor: .top) }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.bg)
        .safeAreaInset(edge: .top, spacing: 0) { progressBar }
        .safeAreaInset(edge: .bottom) { stepBar }
        .font(.app(15))
        .navigationTitle(navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // The number pads have no return key, so the keyboard gets a "Done" button.
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button(L.t("تم", "Done")) {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: form.kind)
        .sensoryFeedback(.impact(weight: .light), trigger: stepIndex)
        // Final polish: the organizer's registered name fills itself in, so step one shows
        // who the listing is published as and the basics step starts ready.
        .onAppear {
            if form.businessName.isEmpty, let name = session.user?.details.name, !name.isEmpty {
                form.businessName = name
            }
        }
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            Task { await addPhotos(items) }
        }
        // Final polish: a proper "sent" moment instead of a plain alert. While it shows, the
        // navigation bar's Back (and the edge swipe) are off, like the alert it replaces.
        .overlay {
            if sent {
                sentOverlay
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 1.04)))
            }
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.4), value: sent)
        .navigationBarBackButtonHidden(sent)
    }

    /// The full-screen confirmation after sending: the paper plane, what happens next, and Done.
    /// It scrolls at the biggest type sizes, announces itself to VoiceOver, and bounces on arrival.
    private var sentOverlay: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    ZStack {
                        Circle().fill(accent.opacity(0.12)).frame(width: 118, height: 118)
                        Circle().fill(accent.opacity(0.1)).frame(width: 92, height: 92)
                        Image(systemName: "paperplane.circle.fill")
                            .font(.system(size: 62))
                            .foregroundStyle(.white, accent)
                            .symbolEffect(.bounce, value: sentBounce)
                    }
                    .accessibilityHidden(true)
                    VStack(spacing: 6) {
                        Text(L.t("أُرسل طلبك للمراجعة", "Request sent for review"))
                            .font(.app(19, .bold)).foregroundStyle(Theme.ink)
                            .accessibilityFocused($sentFocus)
                            .accessibilityAddTraits(.isHeader)
                        Text(isHost
                             ? L.t("يراجعه فريق ديرتنا ويبلغك بالنتيجة، وتتابع حالته من «طلباتي».",
                                   "The Diratna team reviews it and lets you know. Follow it in \"My requests\".")
                             : L.t("يراجعه فريق ديرتنا ويبلغك بالنتيجة، وتتابع حالته من «إعلاناتي».",
                                   "The Diratna team reviews it and lets you know. Follow it in \"My listings\"."))
                            .font(.app(13)).foregroundStyle(Theme.muted)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Button {
                        sent = false
                        if let onSent { onSent() } else { dismiss() }
                    } label: {
                        Text(L.t("حسناً", "Done")).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(PrimaryButtonStyle(color: accent))
                }
                .padding(22)
                .frame(maxWidth: 340)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .padding(28)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .accessibilityAddTraits(.isModal)
        .onAppear {
            sentBounce.toggle()
            sentFocus = true
            AccessibilityNotification.Announcement(L.t("أُرسل طلبك للمراجعة", "Request sent for review")).post()
        }
    }

    private var navigationTitle: String {
        if form.editing != nil { return L.t("عدّل الطلب", "Fix your request") }
        return isHost ? L.t("أضف تجمعك أو فعاليتك", "Add your listing") : L.t("أضف محلك أو فعاليتك", "Add your listing")
    }

    // MARK: Header

    /// The top card: who this version of the form is for, and how a listing goes live.
    private var header: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: form.editing != nil ? "square.and.pencil" : (isHost ? "person.3.fill" : "storefront.fill"))
                    .font(.system(size: 22, weight: .semibold))
                    .frame(width: 50, height: 50)
                    .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 5) {
                    Text(headerTitle)
                        .font(.app(20, .bold))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(headerSubtitle)
                        .font(.app(13))
                        .opacity(0.92)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            // How a request goes live, in three short steps.
            HStack(spacing: 6) {
                headerStep("square.and.pencil", L.t("تُدخل البيانات", "You fill in"))
                headerArrow
                headerStep("checkmark.shield", L.t("نراجعها", "We review"))
                headerArrow
                headerStep("sparkles", L.t("تُنشر في التطبيق", "It goes live"))
            }
            .accessibilityElement(children: .combine)
        }
        .foregroundStyle(.white)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                LinearGradient(colors: isHost ? [Color(hex: 0x123524), ItemCategory.gatherings.color, Color(hex: 0x2F7A50)]
                                              : [Theme.tealDark, Theme.teal, Color(hex: 0x14958F)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                WaveShape(start: 0.78, end: 0.6).fill(.white.opacity(0.07))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var headerTitle: String {
        if form.editing != nil { return L.t("عدّل طلبك وأرسله من جديد", "Fix your request and send it again") }
        return isHost ? L.t("جمّع مجتمعك على ديرتنا", "Bring your community together")
                      : L.t("اعرض نشاطك على ديرتنا", "Show your business on Diratna")
    }

    private var headerSubtitle: String {
        if form.editing != nil {
            return L.t("عدّل ما طلبه فريق ديرتنا أدناه، وسنراجع طلبك مرة أخرى.",
                       "Change what the Diratna team asked for below, and we'll review it again.")
        }
        return isHost
            ? L.t("أضف تجمّعاً أسبوعياً أو فعالية للمجتمع. يراجع فريق ديرتنا كل طلب قبل نشره.",
                  "Add a weekly meetup or a community event. The Diratna team reviews every request before it goes live.")
            : L.t("محلات وفعاليات وأنشطة ودورات وإعلانات. يراجع فريق ديرتنا كل طلب قبل نشره، وإذا رُفض نُبلغك بالسبب.",
                  "Shops, events, activities, courses and ads. The Diratna team reviews every request before it goes live, and tells you why if it's rejected.")
    }

    private func headerStep(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 11, weight: .semibold))
            Text(text).font(.app(11, .semibold)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: 30)
        .background(.white.opacity(0.14), in: Capsule())
    }

    private var headerArrow: some View {
        Image(systemName: "chevron.forward").font(.system(size: 10, weight: .bold)).opacity(0.6)
    }

    // MARK: Notices

    /// A restricted or waiting account, said on the first and the last step.
    @ViewBuilder
    private var accountNotices: some View {
        if session.user?.canAct == false { // F10: say it before the form is filled in
            noticeBox(restrictedText)
        }
        if waitsForVerification {
            noticeBox(verificationText)
        }
    }

    /// Why the request was rejected. It stays on every step while the request is being fixed.
    @ViewBuilder
    private var rejectionNotice: some View {
        if let reason = form.editing?.reason {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "exclamationmark.bubble.fill")
                    .font(.system(size: 18)).foregroundStyle(Theme.danger)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L.t("سبب الرفض", "Rejection reason")).font(.app(14, .bold)).foregroundStyle(Theme.dangerText)
                    Text(reason).font(.app(14)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.danger.opacity(0.08), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.danger.opacity(0.35), lineWidth: 1))
        }
    }

    private func noticeBox(_ text: String) -> some View {
        RestrictedNotice(text: text)
            .padding(12)
            .background(Theme.gold.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.gold.opacity(0.4), lineWidth: 1))
    }

    // MARK: Steps

    /// The steps of this version of the form, in order, so their numbers always count up.
    private enum Step { case kind, basics, meetup, when, ad, photos, confirm }

    private var steps: [Step] {
        var list: [Step] = [.kind, .basics]
        if form.kind == .gathering { list.append(.meetup) }
        list.append(.when)
        if form.kind == .ad { list.append(.ad) }
        return list + [.photos, .confirm]
    }

    private func number(_ step: Step) -> Int { (steps.firstIndex(of: step) ?? 0) + 1 }

    /// The step on screen. The list only changes on the first step (the type), so this stays in range.
    private var step: Step { steps[min(stepIndex, steps.count - 1)] }

    /// Sprint 4: the page of the current step. The last one shows the card as it will look,
    /// a summary of everything entered, and the pledge.
    @ViewBuilder
    private var stepPage: some View {
        switch step {
        case .kind: kindStep
        case .basics: basicsStep
        case .meetup: meetupStep
        case .when: whenStep
        case .ad: adStep
        case .photos: photoStep
        case .confirm:
            VStack(alignment: .leading, spacing: 16) {
                previewCard
                summaryCard
                confirmStep
            }
        }
    }

    /// The new step comes in from the side the user is moving to (this follows Arabic and English).
    private var pageTransition: AnyTransition {
        if reduceMotion { return .opacity }
        return .asymmetric(insertion: .move(edge: movingForward ? .trailing : .leading).combined(with: .opacity),
                           removal: .move(edge: movingForward ? .leading : .trailing).combined(with: .opacity))
    }

    private func stepName(_ step: Step) -> String {
        switch step {
        case .kind: L.t("نوع الإعلان", "Listing type")
        case .basics: L.t("المعلومات الأساسية", "The basics")
        case .meetup: L.t("الفئة ومكان التجمع", "Who and where")
        case .when: whenTitle
        case .ad: L.t("الإعلان المدفوع", "Paid ad")
        case .photos: L.t("الصور", "Photos")
        case .confirm: L.t("المراجعة والإرسال", "Review and send")
        }
    }

    /// Sprint 4: where the user is: "Step 2 of 6", the step's name, and a dot for each step.
    /// Final polish: finished dots carry a check and jump back to their step when tapped.
    private var progressBar: some View {
        let position = L.t("الخطوة \(stepIndex + 1) من \(steps.count)", "Step \(stepIndex + 1) of \(steps.count)")
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(position)
                    .font(.app(12, .bold)).foregroundStyle(accentText)
                    .monospacedDigit()
                Spacer(minLength: 8)
                Text(stepName(step))
                    .font(.app(12, .semibold)).foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(L.line(position, stepName(step)))
            HStack(spacing: 0) {
                ForEach(steps.indices, id: \.self) { index in
                    stepDot(index)
                    if index < steps.count - 1 {
                        Rectangle()
                            .fill(index < stepIndex ? accent : Theme.line)
                            .frame(height: 2)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .animation(reduceMotion ? nil : .snappy, value: stepIndex)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
        .overlay(alignment: .bottom) { Divider() }
    }

    /// One dot per step: a finished dot shows a check and goes back to its step; the current one is ringed.
    @ViewBuilder
    private func stepDot(_ index: Int) -> some View {
        let done = index < stepIndex
        let current = index == stepIndex
        Button {
            if done { move(by: index - stepIndex) }
        } label: {
            ZStack {
                Circle()
                    .fill(done ? accent : Theme.card)
                    .overlay(Circle().stroke(done || current ? accent : Theme.line, lineWidth: current ? 2 : 1.5))
                    .frame(width: 20, height: 20)
                if done {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9, weight: .bold)).foregroundStyle(.white)
                } else if current {
                    Circle().fill(accent).frame(width: 7, height: 7)
                }
            }
            .frame(width: 40, height: 40) // comfortable tap target
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .disabled(!done || sending)
        .accessibilityLabel(L.t("الخطوة \(index + 1): \(stepName(steps[index]))", "Step \(index + 1): \(stepName(steps[index]))"))
        .accessibilityAddTraits(current ? [.isSelected] : [])
        .accessibilityHint(done ? L.t("يرجع إلى هذه الخطوة", "Goes back to this step") : "")
    }

    /// Goes to the next or the previous step. The keyboard closes and the step starts at the top.
    private func move(by offset: Int) {
        let target = min(max(stepIndex + offset, 0), steps.count - 1)
        guard target != stepIndex else { return }
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        let forward = offset > 0
        let turnsAround = forward != movingForward
        movingForward = forward
        // The page that leaves slides the way it was last drawn. When the direction changes (Back after Next), wait
        // for one frame so it is drawn with the new direction first; otherwise both pages would slide the same way.
        Task { @MainActor in
            if turnsAround { try? await Task.sleep(for: .milliseconds(30)) }
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.32)) {
                stepIndex = target
            }
        }
    }

    /// From the summary on the last step: opens the step that holds a detail.
    private func open(_ target: Step) {
        guard let index = steps.firstIndex(of: target) else { return }
        move(by: index - stepIndex)
    }

    /// The request type as cards, two in a row. Sprint 4: each type has the colour of its section.
    private var kindStep: some View {
        FormStep(number: number(.kind),
                 title: isHost ? L.t("ماذا ستستضيف؟", "What are you hosting?") : L.t("ماذا ستضيف؟", "What are you adding?"),
                 subtitle: L.t("لكل نوع لون القسم الذي يظهر فيه.", "Each type has the colour of the section it appears in."),
                 accent: accent) {
            // Final polish: who the listing is published as, clear from step one.
            if !form.businessName.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: isHost ? "person.3.fill" : "storefront.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(accent)
                        .frame(width: 32, height: 32)
                        .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(isHost ? L.t("تستضيف باسم", "Hosting as") : L.t("تضيف باسم", "Adding as"))
                            .font(.app(11)).foregroundStyle(Theme.muted)
                        Text(form.businessName).font(.app(14, .bold)).foregroundStyle(Theme.ink).lineLimit(1)
                    }
                    Spacer(minLength: 0)
                }
                .padding(10)
                .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .accessibilityElement(children: .combine)
            }
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                ForEach(Array(stride(from: 0, to: form.kinds.count, by: 2)), id: \.self) { first in
                    GridRow {
                        kindCard(form.kinds[first])
                        if first + 1 < form.kinds.count {
                            kindCard(form.kinds[first + 1])
                        } else {
                            Color.clear.gridCellUnsizedAxes([.horizontal, .vertical])
                        }
                    }
                }
            }
        }
    }

    private func kindCard(_ kind: ListingRequest.Kind) -> some View {
        let selected = form.kind == kind
        return Button {
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.2)) { form.kind = kind }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Image(systemName: kind.icon)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(kind.color, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    Spacer(minLength: 4)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 20))
                        .foregroundStyle(selected ? kind.textColor : Theme.line)
                }
                Text(kind.title)
                    .font(.app(14, .bold)).foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(kind.hint)
                    .font(.app(11)).foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(selected ? kind.color.opacity(0.1) : Theme.bg, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(selected ? kind.textColor : Theme.line, lineWidth: selected ? 2 : 1))
            .compositingGroup() // one layer, so the glow traces the card and not every child
            .shadow(color: selected ? kind.color.opacity(0.22) : .clear, radius: 7, y: 3)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// The names, place, price, description and contact.
    private var basicsStep: some View {
        FormStep(number: number(.basics), title: L.t("المعلومات الأساسية", "The basics"),
                 subtitle: L.t("أول ما يراه الناس عن إعلانك.", "What people see first."), accent: accent) {
            ListingTextField(title: isHost ? L.t("اسم المجموعة أو المستضيف", "Host or group name")
                                           : L.t("اسم المحل أو الجهة", "Business or organizer name"),
                             icon: isHost ? "person.2" : "building.2",
                             text: $form.businessName,
                             placeholder: isHost ? L.t("مثال: مشاة المحرق", "e.g. Muharraq Walkers")
                                                 : L.t("مثال: إسطبلات الريف", "e.g. Al Reef Stables"))
            ListingTextField(title: titleLabel, icon: "textformat", text: $form.title,
                             placeholder: titlePlaceholder, hint: titleHint)
            if !form.subTypes.isEmpty {
                // Sprint 4: once approved, the listing shows under this type inside its section.
                ChoiceField(title: form.kind == .course ? L.t("نوع الدورة", "Course type") : L.t("نوع النشاط", "Activity type"),
                            icon: "square.grid.2x2",
                            choices: form.subTypes.map { AccountDetails.Choice(id: $0.id, title: $0.title) }
                                + [AccountDetails.Choice(id: RequestFormViewModel.otherType, title: L.t("نوع آخر", "Something else"))],
                            selection: $form.subType)
            }
            ChoiceField(title: L.t("المنطقة", "Area"), icon: "mappin.and.ellipse",
                        choices: Area.all.map { .init(id: $0.id, title: $0.title) }, selection: $form.area)
            ListingTextField(title: L.t("العنوان بالتفصيل (اختياري)", "Full address (optional)"), icon: "map",
                             text: $form.place,
                             placeholder: L.t("مثال: طريق 12، مجمع 345", "e.g. Road 12, Block 345"),
                             hint: L.t("إذا تركته فارغاً، يظهر اسم المنطقة فقط.", "If empty, only the area is shown."))
            // Sprint 4: a shop or an ad has no ticket price, and a meetup's bus fee is with its meeting point.
            if form.kind != .ad && form.kind != .shop && form.kind != .gathering {
                priceField(isHost ? L.t("سعر التذكرة للشخص", "Ticket price per person") : L.t("السعر للشخص", "Price per person"),
                           text: $form.price, hint: L.t("اتركه فارغاً إذا كان مجانياً.", "Leave empty if it's free."))
            }
            if form.kind.offersParking {
                // Sprint 4: only places with their own private parking fill this in.
                priceField(L.t("موقف خاص (اختياري)", "Private parking (optional)"), icon: "parkingsign",
                           text: $form.parkingPrice,
                           hint: L.t("فقط إذا كانت لديك مواقف خاصة. اتركه فارغاً إن لم تكن لديك.", "Only if you have your own parking. Leave empty if not."))
            }
            AuthTextArea(title: L.t("الوصف", "Description"),
                         prompt: isHost ? L.t("ماذا ستفعلون في التجمّع، ولمن يناسب؟", "What will you do, and who is it for?")
                                        : L.t("ما الذي يميّز نشاطك، وماذا يشمل السعر، ولمن يناسب؟", "What makes it special, what the price includes, and who it suits."),
                         text: $form.about, maxLength: 800)
            ListingTextField(title: L.t("رقم التواصل", "Contact number"), icon: "phone", text: $form.contact,
                             placeholder: "3XXXXXXX",
                             hint: L.t("رقم بحريني من 8 أرقام، ليتمكن الفريق من التواصل معك.", "An 8-digit Bahraini number, so the team can reach you."),
                             error: phoneError, prefix: "+973", keyboard: .phonePad, ltr: true)
        }
    }

    private var titleLabel: String {
        switch form.kind {
        case .shop: L.t("الاسم الذي يظهر في التطبيق", "Name shown in the app")
        case .event: L.t("اسم الفعالية", "Event name")
        case .activity: L.t("اسم النشاط", "Activity name")
        case .course: L.t("اسم الدورة", "Course name")
        case .gathering: L.t("اسم التجمع", "Meetup name")
        case .ad: L.t("عنوان الإعلان", "Ad title")
        }
    }

    private var titlePlaceholder: String {
        switch form.kind {
        case .shop: L.t("مثال: مقهى زاوية السيف", "e.g. Seef Corner Café")
        case .event: L.t("مثال: سوق ليلي شتوي", "e.g. Winter night market")
        case .activity: L.t("مثال: ركوب الخيل للمبتدئين", "e.g. Horse riding for beginners")
        case .course: L.t("مثال: دورة فخار للأطفال", "e.g. Pottery for kids")
        case .gathering: L.t("مثال: مشي صباح الجمعة", "e.g. Friday morning walk")
        case .ad: L.t("مثال: خصم 20% على الدورات", "e.g. 20% off all courses")
        }
    }

    /// Sprint 4: the section, and the type inside it, where the listing will show once approved.
    private var listedUnder: String {
        let section = form.kind.category.title
        guard let type = form.subTypes.first(where: { $0.id == form.subType }) else { return section }
        return L.line(section, type.title)
    }

    private var titleHint: String {
        form.kind == .shop ? L.t("مثال: اسم الفرع إذا كان لديك أكثر من فرع.", "For example, the branch name if you have more than one.")
                           : L.t("هذا هو الاسم الذي يظهر للناس في التطبيق.", "This is the name people see in the app.")
    }

    /// A price in BD. Empty means free (or no parking); anything else must be a number.
    private func priceField(_ title: String, icon: String = "banknote", text: Binding<String>, hint: String) -> some View {
        ListingTextField(title: title, icon: icon, text: text, placeholder: "0", hint: hint,
                         error: priceError(text.wrappedValue), unit: L.t("د.ب", "BD"), keyboard: .decimalPad)
    }

    /// The same check as the form's: an empty price is fine, anything else must be a number of 0 or more.
    private func priceError(_ text: String) -> String? {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty, (Fmt.number(from: text) ?? -1) < 0 else { return nil }
        return L.t("اكتب رقماً، مثال: 5 أو 2.5", "Enter a number, for example 5 or 2.5")
    }

    /// Shown once 8 digits or more are typed but they are not a Bahraini number.
    private var phoneError: String? {
        guard form.contact.filter(\.isNumber).count >= 8, !RequestFormViewModel.isBahrainiPhone(form.contact) else { return nil }
        return L.t("يجب أن يتكون من 8 أرقام ويبدأ بـ 1 أو 3 أو 6 أو 7", "Use 8 digits that start with 1, 3, 6 or 7")
    }

    /// Sprint 4: who the meetup is for, where people meet, and the bus fee (meetups only).
    private var meetupStep: some View {
        FormStep(number: number(.meetup), title: L.t("لمن وأين؟", "Who and where?"),
                 subtitle: L.t("التجمّع نفسه مجاني، ولا يدفع الناس إلا رسوم الحافلة إن وُجدت.",
                               "The meetup itself is free; people only pay for the bus, if there is one."),
                 accent: accent) {
            VStack(alignment: .leading, spacing: 6) {
                Text(L.t("لمن التجمّع؟", "Who is it for?")).font(.app(13, .semibold)).foregroundStyle(Theme.ink)
                HStack(spacing: 8) {
                    ForEach(MeetupGroup.allCases) { groupChip($0) }
                }
            }
            ListingTextField(title: L.t("نقطة التجمّع والحافلة", "Meeting point and bus"), icon: "bus",
                             text: $form.meetPoint,
                             placeholder: L.t("مثال: مواقف ممشى عراد، تنطلق الحافلة 4:30 م", "e.g. Arad walkway car park, bus leaves 4:30 PM"))
            priceField(L.t("رسوم الحافلة للشخص (اختياري)", "Bus fee per person (optional)"), icon: "bus.fill",
                       text: $form.price, hint: L.t("اتركه فارغاً إذا لم تكن هناك حافلة أو كانت مجانية.", "Leave empty if there's no bus or it's free."))
        }
    }

    private func groupChip(_ group: MeetupGroup) -> some View {
        let selected = form.group == group
        return Button { form.group = group } label: {
            Text(group.title)
                .font(.app(14, .semibold))
                .lineLimit(1).minimumScaleFactor(0.8)
                .foregroundStyle(selected ? .white : Theme.ink)
                .frame(maxWidth: .infinity, minHeight: 44)
                .background(selected ? accent : Theme.card, in: Capsule())
                .overlay(Capsule().stroke(selected ? accentText : Theme.line, lineWidth: 1.5))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Dates, time and seats.
    private var whenStep: some View {
        FormStep(number: number(.when), title: whenTitle, accent: accent) {
            dateRow(startLabel, icon: "calendar", selection: $form.start)
            if form.needsEndDate {
                dateRow(L.t("آخر يوم", "Last day"), icon: "calendar", selection: $form.end)
            }
            ListingTextField(title: form.kind == .shop ? L.t("ساعات العمل", "Opening hours") : L.t("الوقت", "Time"),
                             icon: "clock", text: $form.hours,
                             placeholder: form.kind == .shop ? L.t("مثال: يومياً 8:00 ص – 11:00 م", "e.g. Daily 8:00 AM – 11:00 PM")
                                                             : L.t("مثال: 4:00 م – 10:00 م", "e.g. 4:00 PM – 10:00 PM"))
            if form.needsCapacity {
                stepperRow(form.kind == .gathering ? L.t("كم شخصاً يمكنه الانضمام؟", "How many can join?") : L.t("عدد المقاعد", "Number of seats"),
                           icon: "person.2", value: $form.capacity, range: 1...500, shown: String(form.capacity))
            }
            if form.kind == .gathering {
                Label(L.t("يتكرر التجمّع كل أسبوع في اليوم نفسه.", "The meetup repeats every week on the same day."), systemImage: "repeat")
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
        }
    }

    private var whenTitle: String {
        switch form.kind {
        case .gathering: L.t("متى تجتمعون؟", "When do you meet?")
        case .shop: L.t("الافتتاح", "Opening")
        default: L.t("التاريخ والوقت", "Date and time")
        }
    }

    private var startLabel: String {
        switch form.kind {
        case .shop: L.t("تاريخ الافتتاح", "Opening date")
        case .activity: L.t("متوفر ابتداءً من", "Available from")
        case .gathering: L.t("يوم أول تجمع", "First meetup")
        default: L.t("أول يوم", "First day")
        }
    }

    private func dateRow(_ title: String, icon: String, selection: Binding<Date>) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(Theme.muted).frame(width: 20)
            Text(title).font(.app(14, .semibold)).foregroundStyle(Theme.ink)
            Spacer(minLength: 8)
            DatePicker(title, selection: selection, displayedComponents: .date)
                .labelsHidden()
        }
        .listingFieldBox()
    }

    private func stepperRow(_ title: String, icon: String, value: Binding<Int>, range: ClosedRange<Int>, shown: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(Theme.muted).frame(width: 20)
            Text(title).font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Text(shown).font(.app(16, .bold)).foregroundStyle(accentText).monospacedDigit()
            Stepper(title, value: value, in: range)
                .labelsHidden()
                .accessibilityValue(shown)
        }
        .listingFieldBox()
    }

    /// Sprint 4: where the ad shows, for how many days, and what it costs.
    private var adStep: some View {
        FormStep(number: number(.ad), title: L.t("إعلانك المدفوع", "Your paid ad"),
                 subtitle: L.t("اختر مكان ظهور الإعلان وعدد أيام ظهوره.", "Choose where the ad shows and for how many days."), accent: accent) {
            ForEach(AdPlacement.allCases) { placementCard($0) }
            stepperRow(L.t("المدة", "Duration"), icon: "calendar", value: $form.adDays, range: 1...30, shown: daysText(form.adDays))
            HStack {
                Text(L.t("التكلفة", "Cost")).font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                Spacer()
                Text(Fmt.price(form.adCost)).font(.app(20, .bold)).foregroundStyle(accentText)
            }
            .padding(.horizontal, 4)
            .accessibilityElement(children: .combine)
            Label(L.t("نسخة تجريبية: لن يُخصم أي مبلغ.", "Demo version: no money is taken."), systemImage: "info.circle")
                .font(.app(12)).foregroundStyle(Theme.muted)
        }
    }

    private func placementCard(_ placement: AdPlacement) -> some View {
        let selected = form.placement == placement
        return Button { form.placement = placement } label: {
            HStack(spacing: 12) {
                Image(systemName: placement == .home ? "house.fill" : "square.grid.2x2.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(selected ? .white : accentText)
                    .frame(width: 38, height: 38)
                    .background(selected ? accent : accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                VStack(alignment: .leading, spacing: 2) {
                    Text(placement.title).font(.app(14, .bold)).foregroundStyle(Theme.ink)
                    Text(Fmt.price(placement.pricePerDay) + L.t(" لليوم", " a day")).font(.app(12)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 4)
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundStyle(selected ? accentText : Theme.line)
            }
            .padding(12)
            .background(selected ? accent.opacity(0.08) : Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(selected ? accentText : Theme.line, lineWidth: selected ? 2 : 1.5))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func daysText(_ days: Int) -> String {
        L.t(L.arabicCount(days, one: "يوم واحد", two: "يومان", few: "أيام", many: "يوماً", hundreds: "يوم"),
            L.plural(days, "day", "days"))
    }

    /// Sprint 4 (F8): up to five photos in a grid. Photos are optional; the first one is the cover.
    private var photoStep: some View {
        FormStep(number: number(.photos), title: L.t("الصور", "Photos"),
                 subtitle: L.t("تجعل الصور إعلانك أكثر جذباً، لكن يمكنك الإرسال بدونها.", "Photos help your listing stand out, but you can send without them."),
                 accent: accent, badge: L.t("اختياري", "Optional"),
                 trailing: "\(form.photos.count)/\(RequestFormViewModel.maxPhotos)") {
            // Final polish: photos no longer need Cloudinary — they save inside the request.
            ListingPhotoGrid(photos: form.photos,
                             canAdd: form.canAddPhotos,
                             remaining: RequestFormViewModel.maxPhotos - form.photos.count,
                             isLoading: loadingPhotos,
                             picked: $picked,
                             onCover: { form.makeCover($0) },
                             onRemove: { form.remove($0) },
                             onCamera: { image in Task { await addCameraPhoto(image) } })
            Group {
                if let photoProblem {
                    Label(photoProblem, systemImage: "exclamationmark.circle").foregroundStyle(Theme.dangerText)
                } else if form.photos.isEmpty {
                    // Final polish: photos work without Cloudinary — they are saved with the request.
                    Label(L.t("الصور اختيارية، وتظهر مع إعلانك بعد الموافقة.", "Photos are optional and show on your listing once approved."),
                          systemImage: "info.circle")
                        .foregroundStyle(Theme.muted)
                } else {
                    Label(L.t("الصورة الأولى هي الغلاف الذي يظهر في التطبيق. اضغط على صورة أخرى لتصبح الغلاف.",
                              "The first photo is the cover shown in the app. Tap another photo to make it the cover."),
                          systemImage: "star")
                        .foregroundStyle(Theme.muted)
                }
            }
            .font(.app(12))
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: Preview

    /// Sprint 4: the listing's card as it will look in the app, updated while the form is filled in.
    private var previewCard: some View {
        VStack(spacing: 12) {
            Label(L.t("هكذا سيظهر إعلانك", "How it will look"), systemImage: "eye")
                .font(.app(15, .bold)).foregroundStyle(Theme.ink)
                .frame(maxWidth: .infinity, alignment: .leading)
            ListingPreviewCard(kind: form.kind,
                               title: form.title.trimmingCharacters(in: .whitespaces),
                               tag: form.kind == .gathering ? form.group.title : form.kind.category.title,
                               area: Area.title(for: form.area),
                               price: previewPrice,
                               cover: form.photos.first)
            Text(L.t("معاينة تقريبية لبطاقة إعلانك في التطبيق.", "A preview of your listing's card in the app."))
                .font(.app(11)).foregroundStyle(Theme.muted)
        }
        .card(padding: 16)
    }

    private var previewPrice: String {
        let value = max(0, Fmt.number(from: form.price) ?? 0)
        switch form.kind {
        case .shop: return L.t("افتتاح جديد", "New opening")
        case .ad: return L.t("إعلان مموّل", "Sponsored")
        case .gathering: return value > 0 ? L.t("الحافلة \(Fmt.price(value))", "Bus \(Fmt.price(value))") : Fmt.price(0)
        default: return Fmt.price(value)
        }
    }

    /// Sprint 4: what the user entered, in short. Each row opens its step to change it.
    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label(L.t("راجع بياناتك", "Check your details"), systemImage: "list.bullet.rectangle")
                .font(.app(15, .bold)).foregroundStyle(Theme.ink)
                .padding(.bottom, 6)
            summaryRow(L.t("النوع", "Type"), form.kind.title, opens: .kind)
            summaryRow(L.t("الاسم", "Name"), form.title, opens: .basics)
            summaryRow(L.t("يظهر في قسم", "Shows in"), listedUnder, opens: form.subTypes.isEmpty ? .kind : .basics)
            summaryRow(isHost ? L.t("المستضيف", "Host") : L.t("الجهة", "Organizer"), form.businessName, opens: .basics)
            summaryRow(L.t("المكان", "Place"), placeSummary, opens: .basics)
            if form.kind == .gathering {
                summaryRow(L.t("الفئة", "Who it's for"), form.group.title, opens: .meetup)
                summaryRow(L.t("نقطة التجمع", "Meeting point"), form.meetPoint, opens: .meetup)
                summaryRow(L.t("رسوم الحافلة", "Bus fee"), priceSummary(none: L.t("بدون رسوم", "No fee")), opens: .meetup)
            }
            summaryRow(L.t("الموعد", "When"), whenSummary, opens: .when)
            if form.needsCapacity {
                summaryRow(form.kind == .gathering ? L.t("العدد", "Spots") : L.t("المقاعد", "Seats"), String(form.capacity), opens: .when)
            }
            if form.kind != .ad && form.kind != .shop && form.kind != .gathering {
                summaryRow(L.t("السعر", "Price"), priceSummary(none: Fmt.price(0)), opens: .basics)
            }
            if form.kind.offersParking {
                summaryRow(L.t("موقف خاص", "Private parking"), parkingSummary, opens: .basics)
            }
            if form.kind == .ad {
                summaryRow(L.t("الإعلان", "Ad"), L.line(form.placement.title, daysText(form.adDays), Fmt.price(form.adCost)), opens: .ad)
            }
            summaryRow(L.t("الوصف", "Description"), form.about, opens: .basics)
            summaryRow(L.t("رقم التواصل", "Contact"), form.contact, opens: .basics)
            summaryRow(L.t("الصور", "Photos"),
                       form.photos.isEmpty ? L.t("بدون صور", "No photos") : "\(form.photos.count)/\(RequestFormViewModel.maxPhotos)",
                       opens: .photos, last: true)
        }
        .card(padding: 16)
    }

    /// The price per person (or a meetup's bus fee) as the app will show it, or `none` when it is empty or 0.
    private func priceSummary(none: String) -> String {
        let value = max(0, Fmt.number(from: form.price) ?? 0)
        return value > 0 ? L.t("\(Fmt.price(value)) للشخص", "\(Fmt.price(value)) per person") : none
    }

    /// The private parking price, or "none" when the place has no private parking.
    private var parkingSummary: String {
        let value = max(0, Fmt.number(from: form.parkingPrice) ?? 0)
        return value > 0 ? Fmt.price(value) : L.t("لا يوجد", "None")
    }

    private var placeSummary: String {
        let place = form.place.trimmingCharacters(in: .whitespaces)
        return place.isEmpty ? Area.title(for: form.area) : L.line(Area.title(for: form.area), place)
    }

    private var whenSummary: String {
        var day = Fmt.day(form.start)
        if form.needsEndDate { day += " – " + Fmt.day(form.end) }
        let hours = form.hours.trimmingCharacters(in: .whitespaces)
        return hours.isEmpty ? day : L.line(day, hours)
    }

    private func summaryRow(_ title: String, _ value: String, opens target: Step, last: Bool = false) -> some View {
        let shown = value.trimmingCharacters(in: .whitespaces)
        return Button { open(target) } label: {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(title)
                    .font(.app(13)).foregroundStyle(Theme.muted)
                    .frame(width: 92, alignment: .leading)
                Text(shown.isEmpty ? "–" : shown)
                    .font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(2)
                Image(systemName: "pencil")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(accentText)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            if !last { Divider() }
        }
        .accessibilityHint(L.t("اضغط للتعديل", "Tap to change"))
    }

    // MARK: Confirm and send

    /// Sprint 4 (F8): the honest listing policy, and the checkbox that unlocks the send button.
    private var confirmStep: some View {
        FormStep(number: number(.confirm), title: L.t("التعهد والإرسال", "Confirm and send"), accent: accent) {
            if let handle = instagramHandle {
                InstagramOptIn(handle: handle, isOn: $form.showInstagram, tint: accent)
            }
            VStack(alignment: .leading, spacing: 8) {
                Label(L.t("سياسة الإعلان الصادق", "Honest listing policy"), systemImage: "checkmark.shield")
                    .font(.app(15, .bold)).foregroundStyle(accentText)
                Text(L.t("يلتزم صاحب الطلب بتقديم معلومات صحيحة وحديثة عن نشاطه، بما في ذلك الاسم والمكان والمواعيد والسعر والصور. يراجع فريق ديرتنا كل طلب، ويُرفض أي إعلان مضلل، وقد يُوقف الحساب المخالف.",
                         "Give true and current information about your listing: the name, place, dates, price and photos must be real. The Diratna team reviews every request; misleading listings are rejected and the account may be suspended."))
                    .font(.app(13)).foregroundStyle(Theme.ink.opacity(0.85))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Button {
                form.confirmedHonest.toggle()
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: form.confirmedHonest ? "checkmark.square.fill" : "square")
                        .font(.system(size: 24))
                        .foregroundStyle(form.confirmedHonest ? accentText : Theme.muted)
                    Text(L.t("أُقرّ بأن جميع المعلومات والصور صحيحة، وأتحمّل مسؤوليتها كاملة.",
                             "I confirm that all the information and photos are true, and I take full responsibility for them."))
                        .font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(form.confirmedHonest ? accent.opacity(0.08) : Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(form.confirmedHonest ? accentText : Theme.line, lineWidth: 1.5))
                .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
            .accessibilityAddTraits(.isToggle)
            .accessibilityValue(form.confirmedHonest ? L.t("مؤكد", "Checked") : L.t("غير مؤكد", "Not checked"))
            // Sprint 4: what happens to whoever sends a fake activity.
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Theme.danger)
                Text(RichText.make(L.t("**تحذير:** إرسال أي نشاط وهمي أو نشاط بمعلومات غير صحيحة يعرّض صاحبه **للمساءلة القانونية** وإيقاف الحساب.",
                                       "**Warning:** submitting a fake activity, or one with false information, exposes the sender to **legal liability** and account suspension."),
                                   size: 13))
                    .font(.app(13, .semibold)).foregroundStyle(Theme.dangerText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.danger.opacity(0.07), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            TermsNote(L.t("إرسال الطلب يخضع لشروط الإعلانات.", "Requests follow the listing terms."), topic: .listings)
        }
        .sensoryFeedback(.selection, trigger: form.confirmedHonest)
    }

    /// Sprint 4: the Instagram account from the organizer's account details, when it is a valid one.
    private var instagramHandle: String? {
        let handle = RequestFormViewModel.cleanInstagram(session.user?.details.instagram ?? "")
        return handle.isEmpty ? nil : handle
    }

    /// Shown at the top and above the button when the account is restricted (F10).
    private var restrictedText: String {
        L.t("حسابك مقيّد، فإرسال الطلبات موقوف", "Your account is restricted, so you can't send listings")
    }

    private var verificationText: String {
        L.t("يمكنك إرسال الإعلانات بعد أن يوثّق المشرف بيانات نشاطك.", "You can send listings once the admin verifies your activity details.")
    }

    /// Sprint 4: Back and Next stay at the bottom, with what is still missing on this step just above them.
    /// On the last step, Next becomes the send button.
    private var stepBar: some View {
        VStack(spacing: 8) {
            statusLine
            HStack(spacing: 10) {
                if stepIndex > 0 {
                    Button { move(by: -1) } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "chevron.backward")
                            Text(L.t("السابق", "Back"))
                        }
                        .font(.app(15, .semibold))
                        .foregroundStyle(accentText)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 52)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1.5))
                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(sending)
                }
                if step == .confirm {
                    sendButton
                } else {
                    nextButton
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 6)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }

    private var nextButton: some View {
        Button { move(by: 1) } label: {
            HStack(spacing: 8) {
                Text(nextTitle)
                Image(systemName: "chevron.forward")
            }
            .font(.app(16, .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(canGoNext ? accent : Theme.muted.opacity(0.45), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!canGoNext)
    }

    /// Photos are optional, so their step says the user can go on without them.
    private var nextTitle: String {
        step == .photos && form.photos.isEmpty ? L.t("المتابعة دون صور", "Continue without photos") : L.t("التالي", "Next")
    }

    /// What still stops the user from leaving this step. Only the steps with fields to fill in can stop them.
    private var stepProblem: String? {
        switch step {
        case .basics: form.basicsProblem
        case .meetup: form.meetupProblem
        case .when: form.whenProblem
        case .kind, .ad, .photos, .confirm: nil
        }
    }

    private var canGoNext: Bool { stepProblem == nil && !loadingPhotos && !sending }

    /// The same send button as before the steps: off until everything is ready.
    private var sendButton: some View {
        Button {
            Task { await send() }
        } label: {
            HStack(spacing: 8) {
                if sending {
                    ProgressView().tint(.white)
                } else {
                    Image(systemName: "paperplane.fill")
                }
                Text(sendTitle)
            }
            .font(.app(16, .bold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(canSend || sending ? accent : Theme.muted.opacity(0.45),
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!canSend)
    }

    private var sendTitle: String {
        if sending { return L.t("جارٍ إرسال الطلب…", "Sending…") }
        return form.editing == nil ? L.t("أرسل الطلب للمراجعة", "Submit for review") : L.t("أرسل الطلب مرة أخرى", "Send it again")
    }

    /// On a step: what is still missing, or that the step is complete. On the last step: why the
    /// send button is off, the error from the last try, or that everything is ready.
    @ViewBuilder
    private var statusLine: some View {
        if step != .confirm {
            if loadingPhotos {
                barLabel(L.t("جارٍ تجهيز الصور…", "Preparing the photos…"), icon: "photo", color: Theme.muted)
            } else if let problem = stepProblem {
                barLabel(problem, icon: "info.circle", color: Theme.muted)
            } else if step == .photos && form.photos.isEmpty {
                barLabel(L.t("الصور اختيارية", "Photos are optional"), icon: "photo", color: Theme.muted)
            } else {
                barLabel(L.t("هذه الخطوة مكتملة", "This step is complete"), icon: "checkmark.circle.fill", color: Theme.successText)
            }
        } else if session.user?.canAct == false { // F10
            barLabel(restrictedText, icon: AccountStatus.restricted.icon, color: Theme.goldText)
        } else if waitsForVerification {
            barLabel(verificationText, icon: "hourglass", color: Theme.goldText)
        } else if let error = viewModel.errorMessage {
            barLabel(error, icon: "exclamationmark.triangle.fill", color: Theme.dangerText)
        } else if loadingPhotos {
            barLabel(L.t("جارٍ تجهيز الصور…", "Preparing the photos…"), icon: "photo", color: Theme.muted)
        } else if let problem = form.problem {
            barLabel(problem, icon: "info.circle", color: Theme.muted)
        } else {
            barLabel(L.t("كل شيء جاهز للإرسال", "Everything is ready to send"), icon: "checkmark.circle.fill", color: Theme.successText)
        }
    }

    private func barLabel(_ text: String, icon: String, color: Color) -> some View {
        Label(text, systemImage: icon)
            .font(.app(12, .semibold))
            .foregroundStyle(color)
            .lineLimit(2)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Uploads the new photos, sends the form and shows the success message.
    private func send() async {
        // The same conditions that switch the button off.
        guard let user = session.user, user.canAct, user.mayAddListings, !sending, !loadingPhotos, form.problem == nil else { return }
        sending = true
        defer { sending = false }
        do {
            try await form.uploadPhotos() // new photos go to Cloudinary first, cover first
        } catch {
            viewModel.errorMessage = error.localizedDescription
            return
        }
        sent = await viewModel.submit(form.makeRequest(ownerId: user.id, instagram: user.details.instagram))
    }

    /// Shrinks the picked photos and adds them to the form, then clears the picker.
    /// A photo that cannot be opened is left out, and the grid's footer says how many.
    private func addPhotos(_ items: [PhotosPickerItem]) async {
        loadingPhotos = true
        photoProblem = nil
        var list: [Data] = []
        for item in items {
            if let data = await PhotoLoader.jpeg(item) { list.append(data) }
        }
        form.add(photoData: list)
        let failed = items.count - list.count
        if failed > 0 {
            photoProblem = items.count == 1
                ? L.t("تعذّر فتح هذه الصورة. جرّب صورة أخرى.", "This photo couldn't be opened. Try another one.")
                : L.t("الصور التي تعذّر فتحها: \(failed) من \(items.count). جرّب صوراً أخرى.",
                      "\(failed) of \(items.count) photos couldn't be opened. Try other photos.")
        }
        picked = []
        loadingPhotos = false
    }

    /// Sprint 4: a photo taken with the camera, made smaller like the picked ones.
    private func addCameraPhoto(_ image: UIImage) async {
        loadingPhotos = true
        photoProblem = nil
        if let data = await PhotoLoader.jpeg(image) {
            form.add(photoData: [data])
        } else {
            photoProblem = L.t("تعذّر فتح هذه الصورة. حاول مرة أخرى.", "This photo couldn't be opened. Try again.")
        }
        loadingPhotos = false
    }
}

// MARK: - Pieces of the listing form (Sprint 4)

private extension ListingRequest.Kind {
    /// One short line under each type on the listing form.
    var hint: String {
        switch self {
        case .shop: L.t("محل أو مطعم أو مقهى جديد", "A new shop, restaurant or café")
        case .event: L.t("فعالية في أيام محددة", "An event on set dates")
        case .activity: L.t("نشاط مستمر مثل ركوب الخيل والملاعب", "Ongoing, like riding or a pitch")
        case .course: L.t("دورة أو ورشة بعدد مقاعد", "A course or workshop with seats")
        case .gathering: L.t("تجمع أسبوعي لفئة معينة", "A weekly meetup for a group")
        case .ad: L.t("إعلان مدفوع يظهر داخل التطبيق", "A paid ad inside the app")
        }
    }
}

private extension View {
    /// The rounded box of the form's rows, the same as the sign-up fields.
    func listingFieldBox() -> some View {
        padding(.horizontal, 14)
            .frame(minHeight: 54)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Theme.line, lineWidth: 1.5))
    }
}

/// One numbered step of the listing form: a card with the step number, a title, an optional badge
/// (such as "Optional") and count, then the step's fields.
private struct FormStep<Content: View>: View {
    let number: Int
    let title: String
    var subtitle: String? = nil
    let accent: Color
    var badge: String? = nil
    var trailing: String? = nil
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 10) {
                Text(String(number))
                    .font(.app(13, .bold)).foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(accent, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(title).font(.app(17, .bold)).foregroundStyle(Theme.ink)
                        if let badge {
                            Text(badge)
                                .font(.app(11, .semibold)).foregroundStyle(Theme.muted)
                                .padding(.horizontal, 8).padding(.vertical, 3)
                                .background(Theme.bg, in: Capsule())
                                .overlay(Capsule().stroke(Theme.line))
                        }
                    }
                    if let subtitle {
                        Text(subtitle).font(.app(12)).foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 4)
                if let trailing {
                    Text(trailing).font(.app(13, .semibold)).foregroundStyle(Theme.muted).monospacedDigit()
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card(padding: 16)
    }
}

/// A text field in the style of the sign-up fields, with an example inside it, a short hint under it,
/// and an optional prefix (+973) or unit (BD).
private struct ListingTextField: View {
    let title: String
    let icon: String
    @Binding var text: String
    var placeholder = ""
    var hint: String? = nil
    var error: String? = nil
    var prefix: String? = nil
    var unit: String? = nil
    var keyboard: UIKeyboardType = .default
    /// Left to right even in Arabic, for phone numbers.
    var ltr = false
    @FocusState private var focused: Bool
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundStyle(Theme.ink)
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundStyle(focused ? Theme.tealText : Theme.muted).frame(width: 20)
                if let prefix {
                    Text(prefix).font(.app(15, .semibold)).foregroundStyle(Theme.muted)
                }
                TextField(title, text: $text, prompt: Text(placeholder))
                    .font(.app(15))
                    .keyboardType(keyboard)
                    .focused($focused)
                if let unit {
                    Text(unit).font(.app(13, .semibold)).foregroundStyle(Theme.muted)
                }
            }
            .environment(\.layoutDirection, ltr ? .leftToRight : direction)
            .padding(.horizontal, 14)
            .frame(minHeight: 54)
            .background(error != nil ? Theme.danger.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(error != nil ? Theme.danger : (focused ? Theme.teal : Theme.line), lineWidth: 1.5))
            if let error {
                Label(error, systemImage: "exclamationmark.circle").font(.app(12)).foregroundStyle(Theme.dangerText)
            } else if let hint {
                Text(hint).font(.app(12)).foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// The listing's card as it will look in the app: the cover photo (or the type's drawing until a photo
/// is added), then the tag, name, area and price. It mirrors `ItemCard`.
private struct ListingPreviewCard: View {
    let kind: ListingRequest.Kind
    let title: String
    let tag: String
    let area: String
    let price: String
    let cover: RequestFormViewModel.ListingPhoto?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            LinearGradient(colors: [kind.color.opacity(0.85), kind.color], startPoint: .topLeading, endPoint: .bottomTrailing)
                .overlay { Image(kind.category.illustration).resizable().scaledToFill().opacity(0.35) }
                .overlay {
                    Image(systemName: kind.icon)
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(kind.category.tint)
                }
                .overlay {
                    if let url = cover?.url {
                        RemotePhoto(urlString: url)
                    } else if let data = cover?.data {
                        PickedPhoto(data: data)
                    }
                }
                .frame(height: 130)
                .clipped()
            VStack(alignment: .leading, spacing: 5) {
                CategoryTag(text: tag, color: kind.color)
                Text(title.isEmpty ? L.t("اسم إعلانك", "Your listing name") : title)
                    .font(.app(14, .semibold))
                    .foregroundStyle(title.isEmpty ? Theme.muted : Theme.ink)
                    .lineLimit(1)
                Label(area, systemImage: "mappin").font(.app(12)).foregroundStyle(Theme.muted).lineLimit(1)
                Text(price).font(.app(13, .bold)).foregroundStyle(kind.textColor)
            }
            .padding([.horizontal, .bottom], 11)
        }
        .frame(width: 250)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
        .accessibilityElement(children: .combine)
    }
}

/// The listing photos as a grid: the cover first with a label, a remove button on each,
/// and an "add" tile that offers the Photos library or the camera while there is room (F8, Sprint 4).
private struct ListingPhotoGrid: View {
    let photos: [RequestFormViewModel.ListingPhoto]
    let canAdd: Bool
    let remaining: Int
    /// True while picked photos are being made smaller, before they appear in the grid.
    let isLoading: Bool
    @Binding var picked: [PhotosPickerItem]
    var onCover: (RequestFormViewModel.ListingPhoto) -> Void
    var onRemove: (RequestFormViewModel.ListingPhoto) -> Void
    /// Sprint 4: a photo taken with the camera.
    var onCamera: (UIImage) -> Void
    @State private var showLibrary = false
    @State private var showCamera = false
    /// Off on a device without a camera (the Simulator), where the menu says why.
    private var hasCamera: Bool { UIImagePickerController.isSourceTypeAvailable(.camera) }

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                tile(photo, isCover: index == 0)
            }
            if isLoading {
                square(fill: Theme.bg, stroke: Theme.line).overlay { ProgressView() }
                    .accessibilityLabel(L.t("جارٍ تجهيز الصور", "Preparing photos"))
            } else if canAdd {
                // Sprint 4: two ways to add photos, from the library or with the camera.
                Menu {
                    Button { showLibrary = true } label: {
                        Label(L.t("اختر من الصور", "Choose from Photos"), systemImage: "photo.on.rectangle")
                    }
                    Button { showCamera = true } label: {
                        Label(hasCamera ? L.t("صوّر بالكاميرا", "Take a photo")
                                        : L.t("صوّر بالكاميرا (لا توجد كاميرا في هذا الجهاز)", "Take a photo (no camera on this device)"),
                              systemImage: "camera")
                    }
                    .disabled(!hasCamera)
                } label: {
                    addTile(enabled: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(photos.isEmpty ? L.t("أضف صوراً", "Add photos") : L.t("أضف صورة", "Add a photo"))
            } else if photos.isEmpty {
                // Upload is off (no Cloudinary keys yet): show the empty slot so the design is still clear.
                addTile(enabled: false).accessibilityHidden(true)
            }
        }
        .photosPicker(isPresented: $showLibrary, selection: $picked, maxSelectionCount: max(1, remaining), matching: .images)
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(front: false) { onCamera($0) }
                .ignoresSafeArea()
        }
    }

    /// A dashed square that fills its grid column (a shape with a 1:1 ratio takes the column's width).
    private func square(fill: Color, stroke: Color) -> some View {
        RoundedRectangle(cornerRadius: 14)
            .fill(fill)
            .aspectRatio(1, contentMode: .fit)
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(stroke, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4])))
    }

    /// The square that adds photos.
    private func addTile(enabled: Bool) -> some View {
        square(fill: enabled ? Theme.tealLight : Theme.bg, stroke: enabled ? Theme.teal.opacity(0.5) : Theme.line)
            .overlay {
                VStack(spacing: 6) {
                    Image(systemName: "photo.badge.plus").font(.system(size: 26))
                    Text(photos.isEmpty ? L.t("أضف صوراً", "Add photos") : L.t("أضف", "Add"))
                        .font(.app(12, .semibold)).minimumScaleFactor(0.8).lineLimit(1)
                }
                .foregroundStyle(enabled ? Theme.tealText : Theme.muted)
                .padding(6)
            }
    }

    /// One photo. Tapping a non-cover photo makes it the cover; the corner button removes it.
    private func tile(_ photo: RequestFormViewModel.ListingPhoto, isCover: Bool) -> some View {
        Button { if !isCover { onCover(photo) } } label: {
            Color.clear
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    if let url = photo.url {
                        RemotePhoto(urlString: url)
                    } else if let data = photo.data {
                        PickedPhoto(data: data)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .contentShape(RoundedRectangle(cornerRadius: 14))   // a tap counts for this tile only, never its neighbour
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(isCover ? Theme.gold : Theme.line, lineWidth: isCover ? 2.5 : 1))
                .overlay(alignment: .bottomLeading) {
                    if isCover { CategoryTag(text: L.t("الغلاف", "Cover"), color: Theme.tealDark).padding(6) }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isCover ? L.t("صورة الغلاف", "Cover photo") : L.t("صورة", "Photo"))
        .accessibilityHint(isCover ? "" : L.t("اضغط لجعلها الغلاف", "Makes this photo the cover"))
        .overlay(alignment: .topTrailing) {
            // A separate button, so VoiceOver reaches it. The 44-point frame keeps it easy to tap.
            Button { onRemove(photo) } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 22))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .black.opacity(0.6))
                    .padding(4)
                    .frame(width: 44, height: 44, alignment: .topTrailing)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L.t("احذف الصورة", "Remove photo"))
        }
    }
}

/// A photo that was just picked. Its JPEG is decoded once, when the tile appears,
/// and not again every time the form redraws (for example on each typed letter).
private struct PickedPhoto: View {
    let data: Data
    @State private var image: UIImage?

    var body: some View {
        Color.clear
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    Rectangle().fill(Theme.line)
                }
            }
            .clipped()
            .contentShape(Rectangle())
            .accessibilityHidden(true)
            .task { image = await PhotoLoader.thumbnail(data) }
    }
}

// MARK: - My requests (shop side)

/// The organizer's own listings (Sprint 4 redesign): chips with the number in each status on top, then a card
/// for each listing with its photo, how far it is on its way to the app, and what to do next.
/// Rejected ones can be fixed and sent again.
struct MyRequestsView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var viewModel = RequestsViewModel()
    /// One status, or nil for all of them.
    @State private var filter: ListingRequest.Status?
    @State private var query = ""

    /// Opens on one status (from the numbers on Profile), or on all of them.
    init(filter: ListingRequest.Status? = nil) {
        _filter = State(initialValue: filter)
    }

    private var shown: [ListingRequest] {
        viewModel.requests.filter { request in
            (filter == nil || request.status == filter)
            && (query.isEmpty || request.title.localizedCaseInsensitiveContains(query)
                || request.area.localizedCaseInsensitiveContains(query))
        }
    }

    /// The user type that can add a listing now, or nil (then there is no add button).
    private var addType: UserType? {
        guard let user = session.user, user.canAct, user.mayAddListings, !user.type.requestKinds.isEmpty else { return nil }
        return user.type
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 14) {
                if !viewModel.requests.isEmpty {
                    filterBar
                    if let error = viewModel.errorMessage {
                        Label(error, systemImage: "exclamationmark.triangle.fill")
                            .font(.app(12, .semibold)).foregroundStyle(Theme.dangerText)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Theme.danger.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }
                ForEach(shown) { request in
                    MyListingCard(request: request, viewModel: viewModel, fixType: fixType(for: request))
                }
            }
            .padding(16)
        }
        .background(Theme.bg)
        .overlay { emptyState }
        .navigationTitle(session.user?.type == .host ? L.t("طلباتي", "My requests") : L.t("إعلاناتي", "My listings"))
        .toolbar {
            if let type = addType {
                ToolbarItem(placement: .primaryAction) {
                    NavigationLink { SubmitRequestView(type: type) } label: {
                        Label(type == .host ? L.t("أضف تجمعاً", "Add meetup") : L.t("أضف إعلاناً", "Add listing"),
                              systemImage: "plus")
                    }
                }
            }
        }
        .onAppear { Task { await reload() } } // also runs when coming back from the form
        .refreshable { await reload() }
        .searchable(text: $query, prompt: L.t("ابحث في إعلاناتك", "Search your listings"))
    }

    /// Sprint 4: one chip for each status, with how many listings have it.
    private var filterBar: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                filterChip(nil, title: L.t("الكل", "All"), count: viewModel.requests.count)
                ForEach([ListingRequest.Status.pending, .priced, .approved, .rejected], id: \.self) { status in
                    filterChip(status, title: status.shortTitle, count: viewModel.count(status))
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, -16)
    }

    private func filterChip(_ status: ListingRequest.Status?, title: String, count: Int) -> some View {
        let selected = filter == status
        return Button {
            withAnimation(.snappy) { filter = status }
        } label: {
            HStack(spacing: 6) {
                Text(title).font(.app(13, .semibold))
                Text(String(count))
                    .font(.app(12, .bold)).monospacedDigit()
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(selected ? Color.white.opacity(0.22) : Theme.bg, in: Capsule())
            }
            .foregroundStyle(selected ? Color.white : Theme.ink)
            .padding(.horizontal, 14)
            .frame(minHeight: 38)
            .background(selected ? Theme.teal : Theme.card, in: Capsule())
            .overlay(Capsule().stroke(selected ? Color.clear : Theme.line, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    /// Loading, a load error, the first-listing invitation, or "nothing with this status".
    @ViewBuilder
    private var emptyState: some View {
        if viewModel.requests.isEmpty {
            if viewModel.isLoading {
                ProgressView()
            } else if let error = viewModel.errorMessage {
                EmptyStateView(icon: "wifi.exclamationmark", title: L.t("تعذّر تحميل الإعلانات", "Couldn't load your listings"), message: error)
            } else {
                firstListing
            }
        } else if shown.isEmpty {
            EmptyStateView(icon: query.isEmpty ? "line.3.horizontal.decrease.circle" : "magnifyingglass",
                           title: query.isEmpty ? L.t("لا توجد إعلانات بهذه الحالة", "No listings with this status")
                                                : L.t("لا نتائج تطابق بحثك", "Nothing matches your search"))
        }
    }

    /// Sprint 4: before the first listing, a short invitation with a button that opens the form.
    private var firstListing: some View {
        VStack(spacing: 14) {
            Image("illustration_pottery")
                .resizable().scaledToFit()
                .frame(maxWidth: 220, maxHeight: 160)
                .accessibilityHidden(true)
            Text(L.t("لم ترسل أي إعلان بعد", "No listings yet"))
                .font(.app(20, .bold)).foregroundStyle(Theme.ink)
            Text(L.t("أضف أول إعلان لنشاطك، وسيراجعه فريق ديرتنا قبل نشره في التطبيق.",
                     "Add your first listing. The Diratna team reviews it before it goes live in the app."))
                .font(.app(14)).foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let type = addType {
                NavigationLink { SubmitRequestView(type: type) } label: {
                    Label(L.t("أضف أول إعلان", "Add your first listing"), systemImage: "plus.circle.fill")
                }
                .buttonStyle(PrimaryButtonStyle())
                .frame(maxWidth: 320)
            }
        }
        .padding(28)
        .frame(maxWidth: 480)
    }

    /// A rejected listing can be fixed by a user type that may still send this kind.
    private func fixType(for request: ListingRequest) -> UserType? {
        guard request.status == .rejected, let type = session.user?.type, type.requestKinds.contains(request.kind) else { return nil }
        return type
    }

    /// Loads this user's requests.
    private func reload() async {
        guard let uid = session.user?.id else { return }
        await viewModel.load(ownerId: uid)
    }
}

/// One of the organizer's listings as a card (Sprint 4): the cover with the type and status, the name,
/// a tracker (sent, review, live) and what to do next.
private struct MyListingCard: View {
    let request: ListingRequest
    let viewModel: RequestsViewModel
    /// The user type to fix a rejected listing with, or nil when it can't be fixed here.
    let fixType: UserType?
    @Environment(CatalogViewModel.self) private var catalog
    /// F9: the live listing, read when an approved listing is missing from the catalogue,
    /// so the card can say it is hidden instead of "live".
    @State private var heldItem: Item?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            cover
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(request.title)
                        .font(.app(17, .bold)).foregroundStyle(Theme.ink)
                        .lineLimit(2)
                    Text(L.line(Area.title(for: request.area),
                                L.t("أُرسل \(Fmt.relative(request.createdAt))", "Sent \(Fmt.relative(request.createdAt))")))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                    if request.kind == .ad {
                        Text(L.line(AdPlacement(rawValue: request.adPlacement ?? "")?.title ?? "", adDaysText, Fmt.price(request.adCost)))
                            .font(.app(12)).foregroundStyle(Theme.muted)
                    }
                }
                ListingProgress(status: request.status)
                nextStep
            }
            .padding(14)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Theme.line, lineWidth: 1))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 3)
        .task(id: request.status) {
            guard request.status == .approved, catalog.item(id: request.itemID) == nil else { return }
            heldItem = await catalog.savedItem(id: request.itemID)
        }
    }

    /// The cover photo, or the type's colour and drawing when there is no photo.
    private var cover: some View {
        LinearGradient(colors: [request.kind.color.opacity(0.85), request.kind.color],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay { Image(request.kind.category.illustration).resizable().scaledToFill().opacity(0.35) }
            .overlay {
                Image(systemName: request.kind.icon)
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(request.kind.category.tint)
            }
            .overlay {
                if let url = request.displayPhotoURLs.first ?? request.logoURL {
                    RemotePhoto(urlString: url)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 140)
            .clipped()
            .overlay(alignment: .top) {
                HStack(spacing: 8) {
                    Label(request.kind.title, systemImage: request.kind.icon)
                        .font(.app(11, .semibold)).foregroundStyle(request.kind.textColor)
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .background(Theme.card, in: Capsule())
                    Spacer(minLength: 8)
                    StatusPill(status: request.status)
                        .background(Theme.card, in: Capsule())
                }
                .padding(10)
            }
            .overlay(alignment: .bottomTrailing) {
                if request.displayPhotoURLs.count > 1 {
                    Label(String(request.displayPhotoURLs.count), systemImage: "photo.on.rectangle")
                        .font(.app(11, .semibold)).foregroundStyle(.white)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(.black.opacity(0.45), in: Capsule())
                        .padding(10)
                }
            }
    }

    /// "7 days", with the right Arabic word for each number.
    private var adDaysText: String {
        L.t(L.arabicCount(request.adDays, one: "يوم واحد", two: "يومان", few: "أيام", many: "يوماً", hundreds: "يوم"),
            L.plural(request.adDays, "day", "days"))
    }

    /// What happens now, or what the organizer can do, for each status.
    @ViewBuilder
    private var nextStep: some View {
        switch request.status {
        case .pending:
            if let declined = request.declinedFee {
                note(L.t("أُعيد الطلب إلى المشرف لمراجعة السعر (السعر السابق \(Fmt.price(declined)))",
                         "Back with the admin to review the price (last price \(Fmt.price(declined)))"),
                     icon: "arrow.uturn.backward.circle", color: Theme.goldText)
            } else {
                note(L.t("يراجع فريق ديرتنا طلبك، وستظهر النتيجة هنا.", "The Diratna team is reviewing your request. The result will show here."),
                     icon: "hourglass", color: Theme.goldText)
            }
        case .priced:
            // Sprint 4: the admin accepted it and set the price to publish it.
            HStack {
                Label(L.t("سعر النشر", "Listing price"), systemImage: "tag.fill")
                Spacer()
                Text(Fmt.money(request.fee)).font(.app(18, .bold))
            }
            .font(.app(13, .semibold))
            .padding(12)
            .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .foregroundStyle(Theme.tealText)
            PriceOfferActions(request: request, viewModel: viewModel)
        case .approved:
            if request.isPaid { PaidReceiptLine(request: request) }
            if let item = catalog.item(id: request.itemID) {
                NavigationLink(value: item) {
                    Label(L.t("عرض الإعلان في التطبيق", "View it in the app"), systemImage: "eye.fill")
                }
                .buttonStyle(PrimaryButtonStyle(color: Theme.success))
            } else if let held = heldItem, held.hidden {
                note(L.t("أخفت ديرتنا إعلانك حالياً. للاستفسار تواصل مع دعم ديرتنا.",
                         "Diratna has hidden your listing for now. Contact Diratna support with any questions."),
                     icon: "eye.slash.fill", color: Theme.dangerText)
            } else {
                note(L.t("إعلانك منشور في التطبيق.", "Your listing is live in the app."), icon: "checkmark.seal.fill", color: Theme.successText)
            }
        case .rejected:
            if let reason = request.reason {
                Label(L.t("سبب الرفض: \(reason)", "Reason: \(reason)"), systemImage: "exclamationmark.bubble")
                    .font(.app(13))
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .foregroundStyle(Theme.dangerText)
            }
            if let type = fixType {
                NavigationLink { SubmitRequestView(type: type, editing: request) } label: {
                    Label(L.t("عدّل الطلب وأرسله مرة أخرى", "Fix and resubmit"), systemImage: "square.and.pencil")
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
    }

    private func note(_ text: String, icon: String, color: Color) -> some View {
        Label(text, systemImage: icon)
            .font(.app(12, .semibold))
            .foregroundStyle(color)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

/// Sprint 4: how far a listing is on its way to the app: sent, reviewed, then live.
private struct ListingProgress: View {
    let status: ListingRequest.Status

    private enum Mark { case done, current, failed, waiting }

    private var marks: [(title: String, mark: Mark)] {
        let sent = L.t("أُرسل", "Sent")
        switch status {
        case .pending: return [(sent, .done), (L.t("المراجعة", "Review"), .current), (L.t("النشر", "Live"), .waiting)]
        case .priced: return [(sent, .done), (L.t("قُبل", "Accepted"), .done), (L.t("الدفع", "Payment"), .current)]
        case .approved: return [(sent, .done), (L.t("قُبل", "Accepted"), .done), (L.t("نُشر", "Live"), .done)]
        case .rejected: return [(sent, .done), (L.t("رُفض", "Rejected"), .failed), (L.t("النشر", "Live"), .waiting)]
        }
    }

    var body: some View {
        let list = marks
        HStack(alignment: .top, spacing: 0) {
            ForEach(list.indices, id: \.self) { index in
                VStack(spacing: 6) {
                    HStack(spacing: 0) {
                        segment(to: index > 0 ? list[index].mark : nil)
                        dot(list[index].mark)
                        segment(to: index < list.count - 1 ? list[index + 1].mark : nil)
                    }
                    Text(list[index].title)
                        .font(.app(11, .semibold))
                        .foregroundStyle(color(list[index].mark))
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.line(L.t("الحالة", "Status"), status.title))
    }

    /// Half of the line between two dots. It takes the colour of the dot it leads to, once that step is reached.
    private func segment(to mark: Mark?) -> some View {
        Rectangle()
            .fill(mark.map { $0 == .waiting ? Theme.line : color($0) } ?? .clear)
            .frame(height: 2)
    }

    private func dot(_ mark: Mark) -> some View {
        ZStack {
            Circle().fill(mark == .waiting ? Theme.card : color(mark))
            Circle().stroke(mark == .waiting ? Theme.line : color(mark), lineWidth: 2)
            if let icon = icon(mark) {
                Image(systemName: icon).font(.system(size: 10, weight: .bold)).foregroundStyle(.white)
            }
        }
        .frame(width: 22, height: 22)
    }

    private func icon(_ mark: Mark) -> String? {
        switch mark {
        case .done: "checkmark"
        case .current: "ellipsis"
        case .failed: "xmark"
        case .waiting: nil
        }
    }

    private func color(_ mark: Mark) -> Color {
        switch mark {
        case .done: Theme.successText
        case .current: Theme.goldText
        case .failed: Theme.dangerText
        case .waiting: Theme.muted
        }
    }
}

/// Shared row for shop and admin lists.
struct RequestRow: View {
    let request: ListingRequest

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(request.kind.title, systemImage: request.kind.icon)
                    .font(.app(11, .semibold)).foregroundStyle(request.kind.textColor)
                Spacer()
                StatusPill(status: request.status)
            }
            Text(request.title).font(.app(15, .semibold))
            Text(L.line(request.ownerName, Area.title(for: request.area), Fmt.relative(request.createdAt)))
                .font(.app(12)).foregroundStyle(Theme.muted)
            if !request.displayPhotoURLs.isEmpty {
                HStack(spacing: 6) {
                    // The position is the id, so the same address twice cannot clash.
                    ForEach(Array(request.displayPhotoURLs.prefix(5).enumerated()), id: \.offset) { _, url in
                        RemotePhoto(urlString: url)
                            .frame(width: 44, height: 44)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }
                .accessibilityLabel(L.t("الصور: \(request.displayPhotoURLs.count)", L.plural(request.displayPhotoURLs.count, "photo", "photos")))
            }
            if request.kind == .ad {
                Text(L.line(AdPlacement(rawValue: request.adPlacement ?? "")?.title ?? "",
                            L.t("عدد الأيام: \(request.adDays)", L.plural(request.adDays, "day", "days")),
                            Fmt.price(request.adCost)))
                    .font(.app(12)).foregroundStyle(Theme.muted)
            }
            if request.status == .priced {
                // Sprint 4: the admin accepted it and set the price to publish it.
                HStack {
                    Label(L.t("سعر النشر", "Listing price"), systemImage: "tag.fill")
                    Spacer()
                    Text(Fmt.money(request.fee)).font(.app(18, .bold))
                }
                .font(.app(13, .semibold))
                .padding(10)
                .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(Theme.tealText)
            }
            if request.status == .pending, let declined = request.declinedFee {
                Label(L.t("أُعيد إلى المشرف لمراجعة السعر (السعر السابق \(Fmt.price(declined)))",
                          "Back with the admin to review the price (last price \(Fmt.price(declined)))"),
                      systemImage: "arrow.uturn.backward.circle")
                    .font(.app(12)).foregroundStyle(Theme.goldText)
            }
            if request.status == .rejected, let reason = request.reason {
                Label(L.t("سبب الرفض: \(reason)", "Reason: \(reason)"), systemImage: "exclamationmark.bubble")
                    .font(.app(12))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Theme.dangerText)
            }
        }
        .padding(.vertical, 4)
    }
}

/// Small coloured label with the request status.
struct StatusPill: View {
    let status: ListingRequest.Status
    var body: some View {
        Text(status.title)
            .font(.app(11, .bold))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(status.color.opacity(0.14), in: Capsule())
            .foregroundStyle(status.color)
    }
}

extension ListingRequest.Status {
    /// Sprint 4: a short name, for the filter chips and the numbers on Profile.
    var shortTitle: String {
        switch self {
        case .pending: L.t("قيد المراجعة", "Under review")
        case .priced: L.t("بانتظار الدفع", "Awaiting payment")
        case .approved: L.t("منشور", "Published")
        case .rejected: L.t("مرفوض", "Rejected")
        }
    }

    /// One colour for each status, readable in Light and Dark mode.
    var color: Color {
        switch self {
        case .pending: Theme.goldText
        case .priced: Theme.tealText
        case .approved: Theme.successText
        case .rejected: Theme.dangerText
        }
    }
}

// MARK: - Request type colours (Sprint 4)

extension ListingRequest.Kind {
    /// Fill colour: the colour of the section the listing is published in.
    var color: Color { category.color }
    /// Text colour that stays readable in Light and Dark mode.
    var textColor: Color { category.textColor }
}

// MARK: - Price offer (Sprint 4)

/// Shown to the organizer when the admin accepted a listing and set its price:
/// pay (demo) and it goes live, or say the price does not suit them and it goes back to the admin.
struct PriceOfferActions: View {
    let request: ListingRequest
    let viewModel: RequestsViewModel

    @State private var showPayment = false
    @State private var working = false

    var body: some View {
        VStack(spacing: 10) {
            Button { showPayment = true } label: {
                Label(L.t("ادفع \(Fmt.money(request.fee)) وانشر", "Pay \(Fmt.money(request.fee)) and publish"), systemImage: "creditcard.fill")
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(working)
            Text(L.t("الدفع تجريبي، ولن يُخصم أي مبلغ.", "Demo payment, no money is taken."))
                .font(.app(11)).foregroundStyle(Theme.muted)
            Button(L.t("السعر لا يناسبني", "The price doesn't suit me")) {
                working = true
                Task {
                    _ = await viewModel.declinePrice(request)
                    working = false
                }
            }
            .font(.app(14, .semibold))
            .foregroundStyle(Theme.dangerText)
            .buttonStyle(.borderless)
            .disabled(working)
            if let error = viewModel.errorMessage, !showPayment {
                Text(error).font(.app(12)).foregroundStyle(Theme.dangerText)
            }
        }
        .frame(maxWidth: .infinity)
        .sheet(isPresented: $showPayment) {
            ListingPaymentSheet(request: request, viewModel: viewModel)
                .appLayoutDirection()
        }
    }
}

/// Sprint 4: the organizer chooses how to pay the listing price (demo payment), like when booking.
/// The method, the amount and the time are saved with the payment, and the admin sees them in
/// the listing income with the payment's reference.
private struct ListingPaymentSheet: View {
    let request: ListingRequest
    let viewModel: RequestsViewModel

    @Environment(CatalogViewModel.self) private var catalog
    @Environment(\.dismiss) private var dismiss
    @State private var method: BookingViewModel.Payment = .applePay
    @State private var working = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    summary
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L.t("طريقة الدفع", "Payment method"))
                            .font(.app(15, .bold)).foregroundStyle(Theme.ink)
                        ForEach(BookingViewModel.Payment.allCases) { option in
                            methodRow(option)
                        }
                        Label(L.t("نسخة تجريبية: لن يُخصم أي مبلغ.", "Demo version: no money is taken."), systemImage: "lock.shield")
                            .font(.app(11)).foregroundStyle(Theme.muted)
                    }
                }
                .padding()
            }
            .background(Theme.bg)
            .safeAreaInset(edge: .bottom) { payBar }
            .navigationTitle(L.t("ادفع وانشر", "Pay and publish"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.t("إلغاء", "Cancel")) { dismiss() }.disabled(working)
                }
            }
        }
        .interactiveDismissDisabled(working)
        .onAppear { viewModel.errorMessage = nil }
    }

    /// What is paid for, and how much.
    private var summary: some View {
        HStack(spacing: 12) {
            Image(systemName: request.kind.icon)
                .font(.app(18, .semibold)).foregroundStyle(request.kind.textColor)
                .frame(width: 44, height: 44)
                .background(request.kind.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(request.title).font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                Text(L.t("سعر النشر", "Listing price")).font(.app(12)).foregroundStyle(Theme.muted)
            }
            Spacer(minLength: 8)
            Text(Fmt.money(request.fee)).font(.app(20, .bold)).foregroundStyle(Theme.ink).monospacedDigit()
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    /// One payment method as a card you tap, like on the booking screen.
    private func methodRow(_ option: BookingViewModel.Payment) -> some View {
        let selected = method == option
        return Button { method = option } label: {
            HStack(spacing: 14) {
                PaymentMethodMark(method: option.rawValue)
                VStack(alignment: .leading, spacing: 2) {
                    Text(option.title).font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                    Text(note(option)).font(.app(11)).foregroundStyle(Theme.muted)
                }
                Spacer()
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22)).foregroundStyle(selected ? Theme.teal : Theme.line)
                    .accessibilityHidden(true)
            }
            .padding(12)
            .background(selected ? Theme.teal.opacity(0.08) : Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(selected ? Theme.teal : Theme.line, lineWidth: selected ? 1.5 : 1))
        }
        .buttonStyle(.plain)
        .disabled(working)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func note(_ option: BookingViewModel.Payment) -> String {
        switch option {
        case .applePay: L.t("ادفع بلمسة واحدة", "Pay with one touch")
        case .benefitPay: L.t("من حسابك البنكي في البحرين", "From your Bahraini bank")
        case .card: L.t("فيزا أو ماستركارد", "Visa or Mastercard")
        }
    }

    /// The pay button above the keyboard area, with the problem above it if the payment failed.
    private var payBar: some View {
        VStack(spacing: 8) {
            if let error = viewModel.errorMessage {
                Text(error).font(.app(12)).foregroundStyle(Theme.dangerText)
                    .multilineTextAlignment(.center)
            }
            Button {
                working = true
                Task {
                    let paid = await viewModel.pay(request, method: method, catalog: catalog)
                    working = false
                    if paid { dismiss() }
                }
            } label: {
                if working {
                    ProgressView().tint(.white)
                } else {
                    Text(L.t("ادفع \(Fmt.money(request.fee)) عبر \(method.title)", "Pay \(Fmt.money(request.fee)) with \(method.title)"))
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(working)
        }
        .padding()
        .background(.bar)
    }
}

/// Sprint 4: the organizer's record of a paid listing: amount, method and the payment's reference
/// (the same reference the admin sees in the listing income).
private struct PaidReceiptLine: View {
    let request: ListingRequest

    var body: some View {
        HStack(spacing: 12) {
            PaymentMethodMark(method: request.paymentMethod)
            VStack(alignment: .leading, spacing: 2) {
                Text(L.t("دفعت \(Fmt.money(request.amountPaid))", "You paid \(Fmt.money(request.amountPaid))"))
                    .font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                Text(L.line(L.code(request.paymentReference), Fmt.day(request.paymentDate)))
                    .font(.app(12)).foregroundStyle(Theme.muted)
                    .textSelection(.enabled)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.success.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Sprint 4: lets the organizer show the Instagram account from their account details on the listing page.
/// Account details are private (privacy policy), so it stays off until they turn it on.
private struct InstagramOptIn: View {
    let handle: String
    @Binding var isOn: Bool
    let tint: Color

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 12) {
                InstagramLogo(size: 32)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L.t("أظهر حسابي في إنستغرام في صفحة الإعلان", "Show my Instagram on the listing page"))
                        .font(.app(14, .semibold)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(verbatim: "\u{2066}@\(handle)\u{2069}") // stays left to right inside Arabic text
                        .font(.app(13)).foregroundStyle(Theme.muted)
                }
            }
        }
        .tint(tint)
        .padding(12)
        .background(Theme.bg, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
