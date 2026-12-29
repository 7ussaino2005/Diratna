// Diratna – Final polish · "Report this activity" (confidential)

import SwiftUI

/// Opened from the flag on an activity's page. The person picks a reason, can explain it
/// (required for "Other"), confirms, and sees a thank-you message. Only admins can read reports.
struct ReportActivitySheet: View {
    let item: Item

    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = ReportActivityViewModel()
    @State private var confirmSend = false

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.sent { sentMessage } else { form }
            }
            .navigationTitle(L.t("الإبلاغ عن النشاط", "Report activity"))
            .navigationBarTitleDisplayMode(.inline)
            // VoiceOver hears that the report was sent, or why it was not.
            .onChange(of: viewModel.sent) { _, sent in
                if sent { AccessibilityNotification.Announcement(L.t("شكراً لك، وصل بلاغك", "Thank you, your report was sent")).post() }
            }
            .onChange(of: viewModel.errorMessage) { _, problem in
                if let problem { AccessibilityNotification.Announcement(problem).post() }
            }
            .toolbar {
                if !viewModel.sent {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(L.t("إلغاء", "Cancel")) { dismiss() }.disabled(viewModel.isSending)
                    }
                }
            }
        }
        .font(.app(15))
        .appLayoutDirection()
        .interactiveDismissDisabled(viewModel.isSending)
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
            }

            Section {
                ForEach(ActivityReport.Reason.allCases) { reason in
                    reasonRow(reason)
                }
            } header: {
                Text(L.t("ما المشكلة؟", "What's the problem?"))
            }

            Section {
                TextField(viewModel.reason == .other
                          ? L.t("اشرح المشكلة باختصار…", "Briefly explain the problem…")
                          : L.t("أضف ما يساعدنا على فهم المشكلة (اختياري)…", "Add anything that helps us understand (optional)…"),
                          text: $viewModel.details, axis: .vertical)
                    .lineLimit(4...8)
            } header: {
                Text(viewModel.reason == .other ? L.t("التفاصيل (مطلوبة)", "Details (required)")
                                                : L.t("التفاصيل (اختيارية)", "Details (optional)"))
            } footer: {
                HStack(alignment: .firstTextBaseline) {
                    Text(detailsHint)
                        .foregroundStyle(viewModel.detailsTooLong ? Theme.dangerText : Theme.muted)
                    Spacer(minLength: 8)
                    Text("\(viewModel.detailsLength)/\(ActivityReport.maxDetails)")
                        .monospacedDigit()
                        .foregroundStyle(viewModel.detailsTooLong ? Theme.dangerText : Theme.muted)
                        .accessibilityLabel(L.t("\(viewModel.detailsLength) من \(ActivityReport.maxDetails) حرف",
                                                "\(viewModel.detailsLength) of \(ActivityReport.maxDetails) characters"))
                }
            }

            Section {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "lock.shield.fill")
                        .font(.app(17))
                        .foregroundStyle(Theme.tealText)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L.t("بلاغك سرّي", "Your report is confidential")).font(.app(14, .semibold))
                        Text(L.t("لا يطّلع على البلاغات إلا إدارة ديرتنا، ولا يُكشف اسمك للمنظّم ولا لأي مستخدم آخر.",
                                 "Only the Diratna administration reads reports. Your name is never shown to the organizer or to other users."))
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
                    confirmSend = true
                } label: {
                    if viewModel.isSending {
                        ProgressView().frame(maxWidth: .infinity)
                    } else {
                        Text(L.t("إرسال البلاغ", "Send report")).font(.app(16, .semibold)).frame(maxWidth: .infinity)
                    }
                }
                .frame(minHeight: 44)
                .disabled(!viewModel.canSend)
            } footer: {
                VStack(spacing: 4) {
                    if viewModel.reason == nil {
                        Text(L.t("اختر سبب البلاغ أولاً.", "Choose a reason first."))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    TermsNote(L.t("البلاغات تخضع لشروط الاستخدام.", "Reports follow the terms of use."), topic: .reports)
                }
            }
        }
        .confirmationDialog(L.t("إرسال البلاغ؟", "Send this report?"), isPresented: $confirmSend, titleVisibility: .visible) {
            Button(L.t("إرسال", "Send")) {
                Task { await send() }
            }
            Button(L.t("إلغاء", "Cancel"), role: .cancel) {}
        } message: {
            Text(L.t("ستراجع الإدارة بلاغك. البلاغات الكاذبة أو المسيئة مخالفة لشروط الاستخدام.",
                     "The administration will review your report. False or abusive reports break the terms of use."))
        }
    }

    /// One reason: icon, title and a check mark when chosen. The whole row is the button (44 pt high).
    private func reasonRow(_ reason: ActivityReport.Reason) -> some View {
        let chosen = viewModel.reason == reason
        return Button {
            viewModel.reason = reason
        } label: {
            HStack(spacing: 12) {
                Image(systemName: reason.icon)
                    .font(.app(16))
                    .foregroundStyle(Theme.tealText)
                    .frame(width: 26)
                    .accessibilityHidden(true)
                Text(reason.title).foregroundStyle(Theme.ink)
                Spacer(minLength: 8)
                if chosen {
                    Image(systemName: "checkmark")
                        .font(.app(15, .semibold))
                        .foregroundStyle(Theme.tealText)
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }

    private var detailsHint: String {
        if viewModel.detailsTooLong {
            return L.t("النص أطول من المسموح.", "The text is too long.")
        }
        if viewModel.reason == .other {
            return L.t("اكتب \(ActivityReport.minOtherDetails) أحرف على الأقل.", "Write at least \(ActivityReport.minOtherDetails) characters.")
        }
        return L.t("مثلاً: ما الذي حدث ومتى.", "For example: what happened and when.")
    }

    // MARK: After sending

    private var sentMessage: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.shield.fill")
                .font(.system(size: 60))
                .foregroundStyle(Theme.successText)
                .accessibilityHidden(true)
            Text(L.t("شكراً لك، وصل بلاغك", "Thank you, your report was sent"))
                .font(.app(21, .bold))
                .multilineTextAlignment(.center)
            Text(L.t("يراجع فريق ديرتنا كل بلاغ ويتخذ الإجراء المناسب وفق شروط الاستخدام. لا يُكشف اسمك للمنظّم ولا لأي مستخدم آخر.",
                     "The Diratna team reviews every report and acts on it under the terms of use. Your name is never shown to the organizer or to other users."))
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
        _ = await viewModel.send(about: item, from: user)
    }
}
