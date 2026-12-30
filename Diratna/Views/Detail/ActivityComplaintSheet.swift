// Diratna – Final polish · "Report this activity", sent from the activity's page

import SwiftUI

/// Opened from the bottom of an activity's page. The person picks a reason, adds details and sends
/// the report to the admin with the activity's name. The admin's reply comes in
/// Profile › Complaints & suggestions.
struct ActivityComplaintSheet: View {
    let item: Item

    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = ActivityComplaintViewModel()
    @State private var celebrate = false
    @FocusState private var writing: Bool

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.sent { sentMessage } else { form }
            }
            .navigationTitle(L.t("الإبلاغ عن النشاط", "Report this activity"))
            .navigationBarTitleDisplayMode(.inline)
            // VoiceOver hears that the report was sent, or why it was not.
            .onChange(of: viewModel.sent) { _, sent in
                if sent { AccessibilityNotification.Announcement(L.t("وصل بلاغك إلى المشرف", "Your report reached the admin")).post() }
            }
            .onChange(of: viewModel.errorMessage) { _, problem in
                if let problem { AccessibilityNotification.Announcement(problem).post() }
            }
            .toolbar {
                if !viewModel.sent {
                    ToolbarItem(placement: .cancellationAction) {
                        // Stays on while sending: offline, the send waits for the internet and must not trap the user.
                        Button(L.t("إلغاء", "Cancel")) { dismiss() }
                    }
                }
            }
        }
        .font(.app(15))
        .appLayoutDirection()
    }

    // MARK: Form

    private var form: some View {
        Form {
            Section {
                HStack(spacing: 12) {
                    ItemThumb(item: item, corner: 10)
                        .frame(width: 52, height: 52)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title).font(.app(15, .semibold)).lineLimit(2)
                        Text(L.line(item.category.title, item.area)).font(.app(12)).foregroundStyle(Theme.muted)
                    }
                }
                .accessibilityElement(children: .combine)
            } header: {
                Text(L.t("البلاغ عن", "Reporting"))
            }

            Section {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                    ForEach(ActivityComplaintViewModel.Reason.allCases) { reasonCard($0) }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } header: {
                Text(L.t("سبب البلاغ", "Reason"))
            } footer: {
                if viewModel.reason == nil {
                    Text(L.t("اختر السبب الأقرب لمشكلتك.", "Pick the reason closest to your problem."))
                }
            }

            Section {
                TextField(L.t("مثلاً: السعر في المكان كان مختلفاً عن المكتوب، أو لم يحضر المنظّم في الموعد…",
                              "For example: the price at the place was different, or the organizer didn't turn up…"),
                          text: $viewModel.text, axis: .vertical)
                    .lineLimit(5...10)
                    .focused($writing)
            } header: {
                Text(L.t("التفاصيل", "Details"))
            } footer: {
                HStack(alignment: .firstTextBaseline) {
                    Text(hint)
                        .foregroundStyle(viewModel.tooLong ? Theme.dangerText : Theme.muted)
                    Spacer(minLength: 8)
                    Text("\(viewModel.length)/\(ActivityComplaintViewModel.maxLength)")
                        .monospacedDigit()
                        .foregroundStyle(viewModel.tooLong ? Theme.dangerText : Theme.muted)
                        .accessibilityLabel(L.t("\(viewModel.length) من \(ActivityComplaintViewModel.maxLength) حرف",
                                                "\(viewModel.length) of \(ActivityComplaintViewModel.maxLength) characters"))
                }
            }

            Section {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "lock.shield.fill")
                        .font(.app(17))
                        .foregroundStyle(Theme.tealText)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L.t("بلاغك سري", "Your report is confidential")).font(.app(14, .semibold))
                        Text(L.t("لا يطّلع عليه إلا إدارة ديرتنا، ولا يُعرض اسمك على المنظّم. يصلك الرد في «الشكاوى والمقترحات» في ملفك الشخصي.",
                                 "Only the Diratna administration reads it, and your name is never shown to the organizer. The reply comes in “Complaints & suggestions” in your profile."))
                            .font(.app(13))
                            .foregroundStyle(Theme.muted)
                    }
                }
                .accessibilityElement(children: .combine)
            }

            if let problem = viewModel.errorMessage {
                Section {
                    Text(problem).font(.app(14)).foregroundStyle(Theme.dangerText)
                }
            }

            Section {
                Button {
                    writing = false
                    Task { await send() }
                } label: {
                    if viewModel.isSending {
                        ProgressView().frame(maxWidth: .infinity)
                    } else {
                        Text(L.t("إرسال البلاغ", "Submit report")).frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(GoldButtonStyle())
                .disabled(!viewModel.canSend)
                .opacity(viewModel.canSend || viewModel.isSending ? 1 : 0.55)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            } footer: {
                TermsNote(L.t("البلاغات تخضع لشروط الاستخدام.", "Reports follow the terms of use."), topic: .complaints)
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    /// One selectable reason: icon + name in a bordered card; teal when chosen.
    private func reasonCard(_ reason: ActivityComplaintViewModel.Reason) -> some View {
        let on = viewModel.reason == reason
        return Button {
            viewModel.reason = reason
        } label: {
            HStack(spacing: 8) {
                Image(systemName: reason.icon)
                    .font(.app(15))
                    .foregroundStyle(on ? .white : Theme.tealText)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Text(reason.title)
                    .font(.app(13, on ? .semibold : .regular))
                    .foregroundStyle(on ? .white : Theme.ink)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .background(on ? Theme.teal : Theme.card, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(on ? Theme.teal : Theme.line, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private var hint: String {
        if viewModel.tooLong {
            return L.t("النص أطول من المسموح.", "The text is too long.")
        }
        if viewModel.reason == .other && viewModel.length < ActivityComplaintViewModel.minLength {
            return L.t("مع «سبب آخر» اكتب \(ActivityComplaintViewModel.minLength) أحرف على الأقل.",
                       "With “Other”, write at least \(ActivityComplaintViewModel.minLength) characters.")
        }
        if viewModel.length == 0 {
            return L.t("التفاصيل اختيارية، لكنها تساعد المشرف على التحقق.", "Details are optional, but they help the admin check.")
        }
        return L.t("اذكر ما حدث ومتى، ليسهل على المشرف التحقق.", "Say what happened and when, so the admin can check it.")
    }

    // MARK: After sending

    private var sentMessage: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(Theme.successText)
                .scaleEffect(celebrate ? 1 : 0.4)
                .opacity(celebrate ? 1 : 0)
                .accessibilityHidden(true)
            Text(L.t("شكراً لك، وصلنا بلاغك", "Thank you, we received your report"))
                .font(.app(21, .bold))
                .multilineTextAlignment(.center)
            Text(L.t("يراجعه فريق ديرتنا ويرد عليك، ويصلك الرد في «الشكاوى والمقترحات» في ملفك الشخصي.",
                     "The Diratna team reviews it and replies. The reply comes in “Complaints & suggestions” in your profile."))
                .font(.app(15))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
            Spacer()
            NavigationLink {
                FeedbackView()
            } label: {
                Text(L.t("تتبّع بلاغاتي", "Track my reports")).frame(maxWidth: .infinity)
            }
            .buttonStyle(GoldButtonStyle())
            Button(L.t("تم", "Done")) { dismiss() }
                .font(.app(15, .semibold))
                .foregroundStyle(Theme.tealText)
                .frame(minHeight: 44)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg)
        .onAppear {
            withAnimation(.spring(duration: 0.5, bounce: 0.45)) { celebrate = true }
        }
    }

    private func send() async {
        guard let user = session.user else { return }
        await viewModel.send(about: item, from: user)
    }
}