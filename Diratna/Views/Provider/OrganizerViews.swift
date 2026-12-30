// Diratna – Sprint 4 · Organizer verification: the status card and the "Add listing" tab

import SwiftUI

/// Whether the admin has verified the organizer's details. Shown on the organizer's profile.
struct OrganizerStatusCard: View {
    let review: OrganizerReview

    private var color: Color {
        switch review.status {
        case .pending: Theme.goldText
        case .approved: Theme.successText
        case .rejected: Theme.dangerText
        }
    }

    private var icon: String {
        switch review.status {
        case .pending: "hourglass"
        case .approved: "checkmark.seal.fill"
        case .rejected: "xmark.seal.fill"
        }
    }

    private var message: String {
        switch review.status {
        case .pending: L.t("بيانات نشاطك قيد مراجعة المشرف، ويمكنك إضافة الإعلانات بعد اعتمادها.",
                           "The admin is checking your activity details. You can add listings once they approve.")
        case .approved: L.t("وثّق المشرف نشاطك، ويمكنك الآن إضافة الإعلانات.", "The admin verified your activity, so you can add listings.")
        case .rejected: L.t("رفض المشرف بياناتك. عدّلها من «تعديل الملف الشخصي» لتُرسل إليه مرة أخرى.",
                            "The admin rejected your details. Fix them in “Edit profile” and they go back to the admin.")
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(review.title, systemImage: icon)
                .font(.app(15, .bold)).foregroundStyle(color)
            Text(message).font(.app(13)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if review.status == .rejected, !review.reason.isEmpty {
                Label(L.t("السبب: \(review.reason)", "Reason: \(review.reason)"), systemImage: "exclamationmark.bubble")
                    .font(.app(12))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.danger.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(Theme.dangerText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .accessibilityElement(children: .combine)
    }
}

/// The "Add listing" tab. The form opens only after the admin verifies the organizer;
/// before that the tab says why, and how to fix rejected details.
struct AddListingTab: View {
    /// Runs after a listing was sent, for example to open "My listings".
    var onSent: () -> Void = {}

    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    /// A new id gives an empty form after each listing that was sent.
    @State private var formID = UUID()

    var body: some View {
        if let user = session.user {
            if user.mayAddListings {
                SubmitRequestView(type: user.type, onSent: {
                    formID = UUID()
                    onSent()
                    // Final polish: this page is pushed from Profile or Home now, so after
                    // "OK" the person goes back instead of staying on a wiped form.
                    dismiss()
                })
                .id(formID)
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.shield")
                            .font(.system(size: 44)).foregroundStyle(Theme.tealText)
                            .frame(width: 96, height: 96)
                            .background(Theme.tealLight, in: Circle())
                            .accessibilityHidden(true)
                        Text(L.t("متاح بعد التوثيق", "Available after verification"))
                            .font(.app(20, .bold))
                        OrganizerStatusCard(review: user.organizerReview)
                        if user.organizerReview.status == .rejected {
                            NavigationLink { EditProfileView() } label: {
                                Label(L.t("عدّل بيانات نشاطك", "Fix your activity details"), systemImage: "square.and.pencil")
                            }
                            .buttonStyle(PrimaryButtonStyle())
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                }
                .background(Theme.bg)
                .navigationTitle(user.type == .host ? L.t("أضف تجمعاً", "Add meetup") : L.t("أضف إعلاناً", "Add listing"))
                .navigationBarTitleDisplayMode(.inline)
                .refreshable { await session.refreshUser() }
            }
        }
    }
}
