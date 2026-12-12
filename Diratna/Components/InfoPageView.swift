// Diratna – About, privacy, terms and contact pages

import SwiftUI

/// About, privacy, terms and contact pages.
struct InfoPageView: View {
    /// Which page to show.
    enum Kind { case about, privacy, terms, contact }
    let kind: Kind

    var body: some View {
        ScrollView {
            Text(text)
                .font(.app(15))
                .lineSpacing(6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle(title)
    }

    private var title: String {
        switch kind {
        case .about: L.t("عن التطبيق", "About")
        case .privacy: L.t("سياسة الخصوصية", "Privacy policy")
        case .terms: L.t("شروط الاستخدام", "Terms of use")
        case .contact: L.t("تواصل معنا", "Contact us")
        }
    }

    /// Credits that the photo licences ask for. The full list with links is in README.md.
    private var photoCredits: String {
        L.t("الصور من Wikimedia Commons:", "Photos from Wikimedia Commons:") + """

        Zairon (CC BY-SA 4.0)
        Think Heritage / Melanie Münzner (CC BY-SA 1.0)
        Gabby Canonizado (CC BY 2.0)
        Abdulla Al Muhairi (CC BY 2.0)
        Wikiklrsc (CC BY-SA 3.0)
        Ahmed Ali (CC BY 3.0)
        """
    }

    private var text: String {
        switch kind {
        case .about:
            L.t("ديرتنا يجمع كل اللي يصير في البحرين في مكان واحد: الفعاليات، الأنشطة، الدورات، التجمعات والافتتاحات الجديدة.\n\nمشروع IT8108 – Group 03.\n\n\(photoCredits)",
                "Diratna brings everything happening in Bahrain into one place: events, activities, courses, meetups and new openings.\n\nIT8108 project – Group 03.\n\n\(photoCredits)")
        case .privacy:
            L.t("نحفظ حسابك وحجوزاتك في Firebase، والصور اللي ترفعها في Cloudinary. اسمك الأول يطلع مع تعليقاتك. ما نبيع بياناتك، ونستخدمها بس عشان يشتغل التطبيق.",
                "Your account and bookings are stored in Firebase, and photos you upload are stored in Cloudinary. Your first name appears with your reviews. We don't sell your data and only use it to run the app.")
        case .terms:
            L.t("باستخدامك التطبيق توافق على كتابة تعليقات محترمة ومعلومات صحيحة. الحجوزات تخضع لسياسة كل جهة منظمة.",
                "By using the app you agree to post respectful reviews and accurate information. Bookings follow each organizer's policy.")
        case .contact:
            L.t("فريق ديرتنا – IT8108 Group 03\nبوليتكنك البحرين، مدينة عيسى\n\nللملاحظات: github.com/7ussaino2005/Diratna/issues",
                "The Diratna team – IT8108 Group 03\nBahrain Polytechnic, Isa Town\n\nFeedback: github.com/7ussaino2005/Diratna/issues")
        }
    }
}
