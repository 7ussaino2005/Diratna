// Diratna – Terms of use: the full page, and the short note shown before an action

import SwiftUI

/// The sections of the terms. Each action in the app points to its own section.
enum TermsTopic: String, CaseIterable, Identifiable {
    case account, booking, meetups, reviews, listings, points, photos, privacy

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .account: "person.crop.circle"
        case .booking: "ticket"
        case .meetups: "person.3"
        case .reviews: "star.bubble"
        case .listings: "storefront"
        case .points: "gift"
        case .photos: "photo"
        case .privacy: "lock"
        }
    }

    var title: String {
        switch self {
        case .account: L.t("حسابك", "Your account")
        case .booking: L.t("الحجوزات والدفع", "Bookings and payment")
        case .meetups: L.t("التجمعات", "Meetups")
        case .reviews: L.t("التعليقات", "Reviews")
        case .listings: L.t("المحلات والفعاليات والإعلانات", "Listings and ads")
        case .points: L.t("النقاط والمكافآت", "Points and rewards")
        case .photos: L.t("الصور", "Photos")
        case .privacy: L.t("بياناتك", "Your data")
        }
    }

    var points: [String] {
        switch self {
        case .account:
            [L.t("اكتب معلومات صحيحة، واختار نوع الحساب اللي يناسبك.", "Give true information and choose the account type that fits you."),
             L.t("كلمة المرور لك بروحك، لا تعطيها أحد.", "Your password is yours alone. Don't share it."),
             L.t("فريق ديرتنا يقدر يقيّد أو يوقف الحساب اللي يخالف الشروط، ويطلع لك السبب.",
                 "The Diratna team can restrict or ban an account that breaks these terms, and shows you the reason.")]
        case .booking:
            [L.t("تأكد من اليوم والوقت وعدد الأشخاص قبل ما تأكد.", "Check the day, time and number of people before you confirm."),
             L.t("كل حجز يخضع لسياسة الجهة المنظمة.", "Each booking follows the organizer's own policy."),
             L.t("هذي نسخة تجريبية: ما ينسحب أي مبلغ من التطبيق.", "This is a demo version: the app does not take any money.")]
        case .meetups:
            [L.t("احترم الكل، والتزم بالوقت ونقطة التجمع.", "Respect everyone, and keep to the time and meeting point."),
             L.t("كل تجمع مخصص لفئة معينة، فاختار اللي يناسبك.", "Each meetup is for a certain group, so choose one that fits you.")]
        case .reviews:
            [L.t("اكتب عن تجربتك الحقيقية وباحترام.", "Write about your real experience, with respect."),
             L.t("ممنوع الإساءة، والمعلومات الشخصية عن الناس، والإعلانات.", "No insults, no personal information about others, and no advertising."),
             L.t("اسمك الأول يطلع مع تعليقك.", "Your first name appears with your review.")]
        case .listings:
            [L.t("الاسم والمكان والتواريخ والسعر والصور لازم تكون حقيقية وحديثة.", "The name, place, dates, price and photos must be real and current."),
             L.t("الفريق يراجع كل طلب قبل ما يطلع، ويقدر يرفضه ويكتب السبب.", "The team reviews every request before it appears, and can reject it with a reason."),
             L.t("المعلومات المضللة ممكن توقف الحساب.", "Misleading information can get the account banned.")]
        case .points:
            [L.t("النقاط والمكافآت داخل ديرتنا بس، وما تتحول إلى فلوس.", "Points and rewards work only inside Diratna and can't be turned into cash."),
             L.t("النقاط اللي تستبدلها تنخصم من رصيدك.", "Points you redeem are taken from your balance.")]
        case .photos:
            [L.t("ارفع صور لك أو عندك إذن تستخدمها.", "Upload only photos that are yours or that you may use."),
             L.t("لا ترفع صورة شخص ثاني بدون موافقته.", "Don't upload a photo of someone else without their permission.")]
        case .privacy:
            [L.t("حسابك وحجوزاتك محفوظة في Firebase، والصور في Cloudinary.", "Your account and bookings are stored in Firebase, and photos in Cloudinary."),
             L.t("ما نبيع بياناتك، ونستخدمها بس عشان يشتغل التطبيق.", "We don't sell your data. We only use it to run the app.")]
        }
    }
}

/// The full terms. When it opens from an action, that action's section comes first and is highlighted.
struct TermsView: View {
    var focus: TermsTopic? = nil

    private var topics: [TermsTopic] {
        guard let focus else { return TermsTopic.allCases }
        return [focus] + TermsTopic.allCases.filter { $0 != focus }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(L.t("شروط بسيطة عشان ديرتنا يكون مكان زين للكل.", "Simple rules that keep Diratna good for everyone."))
                    .font(.app(14)).foregroundStyle(Theme.muted)
                ForEach(topics) { section($0) }
            }
            .padding(16)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.bg)
        .navigationTitle(L.t("شروط الاستخدام", "Terms of use"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ topic: TermsTopic) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: topic.icon)
                    .foregroundStyle(Theme.tealText)
                    .frame(width: 38, height: 38)
                    .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .accessibilityHidden(true)
                Text(topic.title).font(.app(16, .bold)).foregroundStyle(Theme.ink)
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            ForEach(topic.points, id: \.self) { point in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Circle().fill(Theme.teal).frame(width: 5, height: 5).accessibilityHidden(true)
                    Text(point).font(.app(14)).foregroundStyle(Theme.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .overlay {
            if topic == focus {
                RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.teal, lineWidth: 1.5)
            }
        }
    }
}

/// One tappable line before an action, such as "By booking you accept the terms. Read them".
struct TermsNote: View {
    let text: String
    let topic: TermsTopic
    @State private var isOpen = false

    init(_ text: String, topic: TermsTopic) {
        self.text = text
        self.topic = topic
    }

    var body: some View {
        Button { isOpen = true } label: {
            Text("\(Text(text).foregroundStyle(Theme.muted)) \(Text(L.t("اقرأ الشروط", "Read the terms")).foregroundStyle(Theme.tealText).fontWeight(.semibold))")
                .font(.app(12))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless) // inside a Form only this line reacts, not the whole row
        .sheet(isPresented: $isOpen) { TermsSheet(focus: topic) }
    }
}

/// The terms in a sheet with a Done button.
struct TermsSheet: View {
    var focus: TermsTopic? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TermsView(focus: focus)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button(L.t("تم", "Done")) { dismiss() } }
                }
        }
        .presentationDetents([.large])
        .appLayoutDirection()
    }
}
