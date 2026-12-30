// Diratna – Terms of use: the sections, the short note shown before an action, and the sheet

import SwiftUI

/// The sections of the terms. Each action in the app points to its own section.
enum TermsTopic: String, CaseIterable, Identifiable {
    case account, booking, meetups, reviews, listings, points, complaints, photos, privacy

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .account: "person.crop.circle"
        case .booking: "ticket"
        case .meetups: "person.3"
        case .reviews: "star.bubble"
        case .listings: "storefront"
        case .points: "gift"
        case .complaints: "exclamationmark.bubble"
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
        case .complaints: L.t("الشكاوى والعقوبات", "Complaints and penalties")
        case .photos: L.t("الصور", "Photos")
        case .privacy: L.t("بياناتك", "Your data")
        }
    }

    var points: [String] {
        switch self {
        case .account:
            [L.t("يُرجى تقديم معلومات صحيحة، واختيار نوع الحساب المناسب لاستخدامكم.",
                 "Please provide accurate information and choose the account type that suits your use."),
             L.t("**كلمة المرور شخصية وسرية**، فنرجو عدم مشاركتها مع أي شخص.",
                 "**Your password is personal and confidential**; please do not share it with anyone."),
             L.t("يحق لإدارة ديرتنا تقييد أي حساب يخالف الشروط أو إيقافه، مع بيان السبب.",
                 "Diratna may restrict or suspend any account that breaches these terms, and will state the reason.")]
        case .booking:
            [L.t("يُرجى التأكد من اليوم والوقت وعدد الأشخاص قبل تأكيد الحجز.",
                 "Please check the day, time and number of people before confirming the booking."),
             L.t("تحدد الجهة المنظمة المواعيد والأسعار، ونرجو التحقق منها قبل الحضور.",
                 "Times and prices are set by the organizer; please check them before attending."),
             L.t("**الحجز نهائي** ولا يمكن إلغاؤه بعد التأكيد، **ولا يُسترد المبلغ في حال عدم الحضور**. وفي حال إلغاء الفعالية من قِبل الجهة المنظمة، يُعاد المبلغ كاملاً.",
                 "**Bookings are final** and cannot be cancelled after confirmation, **and the amount is not refunded in case of non-attendance**. If the organizer cancels the event, the full amount is refunded."),
             L.t("الدفع في هذا الإصدار تجريبي، ولا يُخصم أي مبلغ فعلي.",
                 "Payment in this version is a demo, and no actual amount is charged.")]
        case .meetups:
            [L.t("نرجو احترام جميع المشاركين، والالتزام بالموعد ونقطة التجمع.",
                 "Please respect all participants and keep to the agreed time and meeting point."),
             L.t("كل تجمع مخصص لفئة محددة، فيُرجى اختيار ما يناسبكم.",
                 "Each meetup is intended for a specific group; please choose the one that suits you."),
             L.t("**لإنشاء تجمّعكم الخاص** بحساب مضيف، تواصلوا معنا على \(SupportContact.whatsAppLocal).",
                 "**To create your own meetup** with a host account, contact us on \(SupportContact.whatsAppShown).")]
        case .reviews:
            [L.t("نرجو أن يعبّر التقييم عن تجربة حقيقية، وبأسلوب محترم.",
                 "Reviews should reflect a genuine experience and be written respectfully."),
             L.t("**يُمنع نشر أي إساءة أو معلومات شخصية عن الآخرين أو إعلانات.**",
                 "**Insults, personal information about others and advertising are not permitted.**"),
             L.t("يظهر الاسم الأول للمستخدم مع تقييمه.",
                 "The user's first name appears with their review.")]
        case .listings:
            [L.t("تتحقق إدارة ديرتنا من بيانات الحساب قبل السماح بإرسال أي إعلان.",
                 "Diratna verifies account details before any listing can be submitted."),
             L.t("حسابات المستكشفين لا تضيف إعلانات أو تجمعات؛ **إذا رغبتم في عرض نشاطكم على ديرتنا، تواصلوا معنا على \(SupportContact.whatsAppLocal)** ونرقّي حسابكم إلى مزوّد أو مضيف.",
                 "Explorer accounts cannot add listings or meetups; **to show your activity on Diratna, contact us on \(SupportContact.whatsAppShown)** and we'll upgrade your account to a provider or host."),
             L.t("يجب أن تكون المعلومات والصور **صحيحة ومملوكة لصاحب الإعلان**، أو أن يكون مأذوناً له باستخدامها.",
                 "All information and photos must be **accurate and owned by the advertiser**, or used with permission."),
             L.t("تراجع الإدارة كل إعلان، ويحق لها رفضه مع بيان السبب.",
                 "Diratna reviews every listing and may reject it with a stated reason."),
             L.t("تحدد الإدارة رسوم النشر؛ **يُنشر الإعلان المجاني فور اعتماده، والمدفوع بعد قبول صاحبه للرسوم ودفعها.**",
                 "Diratna sets the publishing fee: **a free listing is published once approved, and a paid listing after its owner accepts and pays the fee.**"),
             L.t("**إرسال أي نشاط وهمي أو نشاط بمعلومات غير صحيحة يعرّض صاحبه للمساءلة القانونية** وإيقاف الحساب.",
                 "**Submitting a fake activity, or one with false information, exposes the sender to legal liability** and account suspension.")]
        case .points:
            [L.t("يحصل المستخدم على **50 نقطة** عن كل حجز، و**20 نقطة** عن أول تقييم لكل تجربة، و**5 نقاط** عن إضافة نشاط إلى سجل الهوايات، بحد أقصى ثلاث مرات في اليوم.",
                 "Users earn **50 points** for each booking, **20 points** for the first review of each experience, and **5 points** for adding an activity to their hobby log, up to three times a day."),
             L.t("**تُستخدم النقاط في قسم المكافآت** للحصول على خصومات، وتُستخدم المكافأة مرة واحدة في حجز واحد.",
                 "**Points are used in the Rewards section** for discounts. A reward is used once, in one booking."),
             L.t("لا يجوز استخدام أكثر من خصم واحد في الحجز الواحد.",
                 "Only one discount may be used per booking."),
             L.t("النقاط والمكافآت صالحة داخل التطبيق فقط، **ولا يمكن استبدالها بمبالغ نقدية**.",
                 "Points and rewards are valid only within the app **and cannot be exchanged for cash**."),
             L.t("**يحق لديرتنا إزالة النقاط** التي يُحصل عليها بإساءة الاستخدام، مثل الحجوزات أو التقييمات الوهمية.",
                 "**Diratna may remove points** earned through abuse, such as fake bookings or fake reviews.")]
        case .complaints:
            [L.t("**يمكنكم تقديم شكوى عن أي نشاط** من صفحته، فتصل مباشرةً إلى إدارة ديرتنا، **ولا تُعرض على المنظّم ولا على أي مستخدم آخر**.",
                 "**You can send a complaint about any activity** from its page. It goes straight to the Diratna administration **and is never shown to the organizer or to other users**."),
             L.t("تراجع الإدارة كل شكوى وترد عليها في «الشكاوى والمقترحات» في ملفكم الشخصي، وعند ثبوت المخالفة تُطبَّق العقوبات بشكل متدرّج: **الأولى إنذار، والثانية إيقاف الإعلان مؤقتاً، والثالثة أو الجسيمة حذف الإعلان** مع إمكانية إيقاف الحساب.",
                 "The administration reviews every complaint and replies in “Complaints & suggestions” in your profile. When a violation is confirmed, penalties are applied step by step: **1st a warning, 2nd a temporary suspension of the listing, 3rd or serious: removal of the listing**, and the account may be suspended."),
             L.t("**الشكوى الكاذبة أو المسيئة مخالفة لهذه الشروط** أيضاً.",
                 "**A false or abusive complaint is also a violation** of these terms.")]
        case .photos:
            [L.t("يُرجى رفع الصور التي تملكونها أو التي يحق لكم استخدامها فقط.",
                 "Please upload only photos that you own or are entitled to use."),
             L.t("**لا يجوز رفع صورة أي شخص دون موافقته.**",
                 "**Photos of other people may not be uploaded without their consent.**")]
        case .privacy:
            [L.t("تُحفظ بيانات الحساب والحجوزات في Firebase، والصور في Cloudinary.",
                 "Account and booking data are stored in Firebase, and photos in Cloudinary."),
             L.t("**لا نبيع بياناتكم**، ونستخدمها لتشغيل خدمات التطبيق فقط.",
                 "**We do not sell your data**; we use it only to operate the app's services.")]
        }
    }
}

/// One section of the terms as a card. Shown on top of the terms page when it opens from an action.
struct TermsTopicCard: View {
    let topic: TermsTopic
    var highlighted = false

    var body: some View {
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
                    Text(RichText.make(point, size: 14)).font(.app(14)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .overlay {
            if highlighted {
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

/// The terms in a sheet with a Done button. They are the same terms the admin edits,
/// with the section for this action on top.
struct TermsSheet: View {
    var focus: TermsTopic? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TermsPageView(focus: focus)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button(L.t("تم", "Done")) { dismiss() } }
                }
        }
        .presentationDetents([.large])
        .appLayoutDirection()
    }
}

// MARK: - The terms page (Sprint 4)

/// Text with **bold** parts, written between two stars, for the terms, the privacy policy and the warnings.
/// The bold parts use the bold weight of the app font, and can also take their own color.
enum RichText {
    static func make(_ text: String, size: CGFloat, strongColor: Color? = nil) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        guard var result = try? AttributedString(markdown: text, options: options) else { return AttributedString(text) }
        let strongParts = result.runs
            .filter { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true }
            .map(\.range)
        for range in strongParts {
            result[range].font = Font.app(size, .bold)
            if let strongColor { result[range].foregroundColor = strongColor }
        }
        return result
    }
}

/// Reads the terms text (and the privacy policy) into parts. A new part starts at a blank line or at a
/// numbered line ("2. …"). A part written as "2. Title:" shows its number and title, and under it a line
/// that starts with "- " is a sub-clause (2.1, 2.2…). Any other text the admin writes is still shown,
/// one part per card.
enum TermsDocument {
    struct Term: Identifiable {
        let id: Int
        let number: String?
        let title: String?
        let body: String

        /// The term about fake activities, shown in red.
        var isWarning: Bool {
            let words = (title ?? body).lowercased()
            return words.contains("fake") || words.contains("وهمي")
        }
    }

    /// One line of a part: a paragraph, or a sub-clause with its place (1, 2, 3…).
    struct Line {
        let text: String
        let clause: Int?
    }

    static func parts(of text: String) -> [Term] {
        // Text pasted from Windows ends its lines with "\r\n", which would read as a blank line after every line.
        let text = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        var paragraphs: [String] = []
        var current = ""
        for raw in text.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || isNumbered(line) {
                if !current.isEmpty { paragraphs.append(current) }
                current = line
            } else {
                current = current.isEmpty ? line : current + "\n" + line
            }
        }
        if !current.isEmpty { paragraphs.append(current) }
        // "2. Title:" alone, then a blank line, then its text: the text stays under its title.
        var joined: [String] = []
        for paragraph in paragraphs {
            if let last = joined.last, isTitleOnly(last), !isNumbered(paragraph) {
                joined[joined.count - 1] = last + "\n" + paragraph
            } else {
                joined.append(paragraph)
            }
        }
        return joined.enumerated().map { index, paragraph in term(paragraph, id: index) }
    }

    /// The lines of a part's text, with the sub-clauses counted in order.
    static func lines(of body: String) -> [Line] {
        var result: [Line] = []
        var clauses = 0
        for raw in body.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            guard !line.isEmpty else { continue }
            if let clause = clauseText(line) {
                clauses += 1
                result.append(Line(text: clause, clause: clauses))
            } else {
                result.append(Line(text: line, clause: nil))
            }
        }
        return result
    }

    /// About how long the text takes to read, at 200 words a minute.
    static func readingMinutes(_ text: String) -> Int {
        max(1, Int((Double(text.split(whereSeparator: \.isWhitespace).count) / 200).rounded(.up)))
    }

    /// True for a line that starts with a number and a dot, such as "7. Reviews: …".
    private static func isNumbered(_ line: String) -> Bool {
        let digits = line.prefix { $0.isNumber }
        guard !digits.isEmpty, let mark = line.dropFirst(digits.count).first else { return false }
        return mark == "." || mark == ")"
    }

    /// A numbered line with only a title, such as "2. Bookings:".
    private static func isTitleOnly(_ paragraph: String) -> Bool {
        isNumbered(paragraph) && !paragraph.contains("\n") && paragraph.hasSuffix(":")
    }

    /// The text of a sub-clause line ("- …" or "• …"), or nil for a plain line.
    private static func clauseText(_ line: String) -> String? {
        for mark in ["- ", "• "] where line.hasPrefix(mark) {
            return String(line.dropFirst(mark.count)).trimmingCharacters(in: .whitespaces)
        }
        return nil
    }

    private static func term(_ paragraph: String, id: Int) -> Term {
        guard isNumbered(paragraph) else { return Term(id: id, number: nil, title: nil, body: paragraph) }
        let digits = String(paragraph.prefix { $0.isNumber })
        let rest = paragraph.dropFirst(digits.count + 1).trimmingCharacters(in: .whitespaces)
        // "Title: text": the title is on the first line, before a colon, and short enough to be one.
        let firstLine = rest.prefix { $0 != "\n" }
        if let colon = firstLine.firstIndex(of: ":"), firstLine.distance(from: firstLine.startIndex, to: colon) <= 70 {
            let title = firstLine[..<colon].trimmingCharacters(in: .whitespaces)
            let body = rest[rest.index(after: colon)...].trimmingCharacters(in: .whitespacesAndNewlines)
            if !title.isEmpty, !body.isEmpty { return Term(id: id, number: digits, title: title, body: sentence(body)) }
        }
        return Term(id: id, number: digits, title: nil, body: rest)
    }

    /// The text under a title starts its own sentence, so its first letter becomes a capital (English).
    private static func sentence(_ text: String) -> String {
        text.prefix(1).uppercased() + text.dropFirst()
    }
}

/// The top of the terms page and of the privacy policy: what the page is, how many sections it has
/// and how long it takes to read.
struct TermsHeader: View {
    var icon = "doc.text.fill"
    var title: String? = nil
    var subtitle: String? = nil
    let count: Int
    let minutes: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.title2).foregroundStyle(Theme.gold)
                .frame(width: 50, height: 50)
                .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
                .accessibilityHidden(true)
            Text(title ?? L.t("شروط استخدام تطبيق ديرتنا", "Diratna terms of use"))
                .font(.app(22, .bold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle ?? L.t("يُرجى قراءة هذه الشروط بعناية، إذ يُعدّ استخدامكم للتطبيق موافقةً عليها.",
                                 "Please read these terms carefully. Your use of the app constitutes your acceptance of them."))
                .font(.app(14)).opacity(0.92)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                chip("list.number", countText)
                chip("clock", minutesText)
            }
            .padding(.top, 2)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background {
            ZStack(alignment: .bottom) {
                Theme.headerGradient
                WaveShape(start: 0.55, end: 0.3).fill(.white.opacity(0.08)).frame(height: 60)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private var countText: String {
        L.t(count == 1 ? "بند واحد" : count == 2 ? "بندان" : count <= 10 ? "\(count) بنود" : "\(count) بنداً",
            L.plural(count, "section", "sections"))
    }

    private var minutesText: String {
        L.t(minutes == 1 ? "دقيقة واحدة للقراءة" : minutes == 2 ? "دقيقتان للقراءة"
                : minutes <= 10 ? "\(minutes) دقائق للقراءة" : "\(minutes) دقيقة للقراءة",
            "\(minutes) min read")
    }

    private func chip(_ icon: String, _ text: String) -> some View {
        Label(text, systemImage: icon)
            .font(.app(12, .semibold))
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.white.opacity(0.16), in: Capsule())
    }
}

/// One term as a card: its number, title and sub-clauses. The term about fake activities is shown in red.
struct TermRow: View {
    let term: TermsDocument.Term

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(term.number ?? "•")
                .font(.app(14, .bold))
                .foregroundStyle(term.isWarning ? Theme.dangerText : Theme.tealText)
                .frame(width: 32, height: 32)
                .background((term.isWarning ? Theme.danger : Theme.teal).opacity(0.12), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                if let title = term.title {
                    Text(RichText.make(title, size: 15)).font(.app(15, .bold)).foregroundStyle(term.isWarning ? Theme.dangerText : Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                TermsClauses(text: term.body, number: term.number,
                             strongColor: term.isWarning ? Theme.dangerText : Theme.ink,
                             accent: term.isWarning ? Theme.dangerText : Theme.tealText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
        .overlay {
            if term.isWarning {
                RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.danger.opacity(0.45), lineWidth: 1.5)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// The text of a term: plain lines as paragraphs, and "- " lines as sub-clauses, numbered after their term
/// (3.1, 3.2…) or shown with a dot when there is no number. **Bold** parts are shown in bold.
struct TermsClauses: View {
    let text: String
    var number: String? = nil
    var strongColor: Color = Theme.ink
    var accent: Color = Theme.tealText

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(TermsDocument.lines(of: text).enumerated()), id: \.offset) { _, line in
                if let clause = line.clause {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(number.map { "\($0).\(clause)" } ?? "•")
                            .font(.app(number == nil ? 16 : 12, .semibold)).foregroundStyle(accent)
                            .fixedSize()
                            .frame(minWidth: number == nil ? 10 : 28, alignment: .leading)
                        paragraph(line.text)
                    }
                } else {
                    paragraph(line.text)
                }
            }
        }
    }

    private func paragraph(_ text: String) -> some View {
        Text(RichText.make(text, size: 14, strongColor: strongColor))
            .font(.app(14))
            .foregroundStyle(Theme.ink.opacity(0.85))
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Sprint 4: the warning for Activity Providers and Community Hosts, stated plainly: a fake activity
/// has legal consequences.
struct FakeListingWarning: View {
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title3).foregroundStyle(Theme.danger)
                .frame(width: 40, height: 40)
                .background(Theme.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text(L.t("تحذير لمقدمي الأنشطة ومنظمي التجمعات", "Warning to Activity Providers and Community Hosts"))
                    .font(.app(15, .bold)).foregroundStyle(Theme.dangerText)
                    .fixedSize(horizontal: false, vertical: true)
                TermsClauses(text: AppTexts.fakeListingWarning, strongColor: Theme.dangerText, accent: Theme.danger)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.danger.opacity(0.07), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Theme.danger.opacity(0.35), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// The end of the terms page and of the privacy policy: where to ask about them.
struct TermsFooter: View {
    var question: String? = nil

    var body: some View {
        NavigationLink { ContactSupportView() } label: {
            HStack(spacing: 12) {
                Image(systemName: "questionmark.bubble.fill")
                    .foregroundStyle(Theme.tealText)
                    .frame(width: 38, height: 38)
                    .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(question ?? L.t("هل لديكم استفسار حول الشروط؟", "Have a question about the terms?"))
                        .font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(L.t("يسعد فريق الدعم بخدمتكم", "Our support team will be glad to help"))
                        .font(.app(13)).foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.footnote.weight(.bold)).foregroundStyle(Theme.muted)
                    .accessibilityHidden(true)
            }
            .card()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, 4)
    }
}
