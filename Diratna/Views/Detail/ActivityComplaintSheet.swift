// Diratna – Final polish · "Send a complaint" about an activity

import SwiftUI

/// Opened from the bottom of an activity's page. The person explains the problem and sends it to the
/// admin with the activity's name. The admin's reply comes in Profile › Complaints & suggestions.
struct ActivityComplaintSheet: View {
    let item: Item

    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = ActivityComplaintViewModel()
    @FocusState private var writing: Bool

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.sent { sentMessage } else { form }
            }
            .navigationTitle(L.t("تقديم شكوى", "Send a complaint"))
            .navigationBarTitleDisplayMode(.inline)
            // VoiceOver hears that the complaint was sent, or why it was not.
            .onChange(of: viewModel.sent) { _, sent in
                if sent { AccessibilityNotification.Announcement(L.t("وصلت شكواك إلى المشرف", "Your complaint reached the admin")).post() }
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
                Text(L.t("الشكوى عن", "Complaint about"))
            }

            Section {
                WrapLayout(spacing: 8) {
                    ForEach(ActivityComplaintViewModel.Reason.allCases) { reasonChip($0) }
                }
            } header: {
                Text(L.t("سبب الشكوى", "Reason"))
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
                        Text(L.t("شكواك سرية", "Your complaint is private")).font(.app(14, .semibold))
                        Text(L.t("لا يطّلع عليها إلا إدارة ديرتنا، ولا يُعرض اسمك على المنظّم. يصلك الرد في «الشكاوى والمقترحات» في ملفك الشخصي.",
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
                        Text(L.t("أرسل الشكوى", "Send the complaint")).font(.app(16, .semibold)).frame(maxWidth: .infinity)
                    }
                }
                .frame(minHeight: 44)
                .disabled(!viewModel.canSend)
            } footer: {
                TermsNote(L.t("الشكاوى تخضع لشروط الاستخدام.", "Complaints follow the terms of use."), topic: .complaints)
            }
        }
        .scrollDismissesKeyboard(.interactively)
    }

    /// One tappable reason. The chips sit in one row that wraps, so the row itself must not be a button.
    private func reasonChip(_ reason: ActivityComplaintViewModel.Reason) -> some View {
        let on = viewModel.reason == reason
        return Button {
            viewModel.reason = reason
        } label: {
            Text(reason.title)
                .font(.app(13, on ? .semibold : .regular))
                .padding(.horizontal, 12).padding(.vertical, 7)
                .background(on ? Theme.teal : Theme.tealLight, in: Capsule())
                .foregroundStyle(on ? .white : Theme.tealText)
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
                .font(.system(size: 60))
                .foregroundStyle(Theme.successText)
                .accessibilityHidden(true)
            Text(L.t("وصلت شكواك إلى المشرف", "Your complaint reached the admin"))
                .font(.app(21, .bold))
                .multilineTextAlignment(.center)
            Text(L.t("يراجع فريق ديرتنا شكواك ويرد عليك. ستجد الرد في الملف الشخصي ← الشكاوى والمقترحات.",
                     "The Diratna team reviews your complaint and replies. You'll find the reply in Profile › Complaints & suggestions."))
                .font(.app(15))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
            Spacer()
            Button(L.t("تم", "Done")) { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg)
    }

    private func send() async {
        guard let user = session.user else { return }
        await viewModel.send(about: item, from: user)
    }
}
