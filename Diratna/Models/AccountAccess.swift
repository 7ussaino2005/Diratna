// Diratna – F10 · Account access: active, restricted or banned

import Foundation

/// What an account is allowed to do. An admin sets it in the admin panel (F10).
/// Saved in `users/{uid}` as "status". A profile without the field is active.
enum AccountStatus: String, CaseIterable, Identifiable {
    case active, restricted, banned

    var id: String { rawValue }

    var title: String {
        switch self {
        case .active: L.t("نشط", "Active")
        case .restricted: L.t("مقيّد", "Restricted")
        case .banned: L.t("محظور", "Banned")
        }
    }

    /// One line that tells the admin what the status means.
    var detail: String {
        switch self {
        case .active: L.t("يستخدم التطبيق كامل", "Uses the whole app")
        case .restricted: L.t("يتصفح ويحفظ بس", "Can only browse and save")
        case .banned: L.t("ما يقدر يستخدم التطبيق", "Cannot use the app")
        }
    }

    var icon: String {
        switch self {
        case .active: "checkmark.circle.fill"
        case .restricted: "exclamationmark.triangle.fill"
        case .banned: "nosign"
        }
    }

    /// What the account loses with this status.
    /// Keep equal to `limited()` and `banned()` in firestore.rules.
    var blocked: [String] {
        switch self {
        case .active: []
        case .restricted: [L.t("الحجز والتسجيل في الأنشطة", "Booking or joining activities"),
                           L.t("كتابة التقييمات", "Writing reviews"),
                           L.t("إرسال طلبات الإعلانات", "Sending listings for review"),
                           L.t("استبدال المكافآت", "Redeeming rewards"),
                           L.t("كسب النقاط", "Earning points")]
        case .banned: [L.t("كل شي: التطبيق يعرض رسالة الحظر بس", "Everything: the app only shows the ban notice")]
        }
    }
}

/// Ready-made reasons the admin can tick. They are saved as codes, so every person
/// reads them in their own language. Keep equal to `hasReason()` in firestore.rules.
enum AccessReason: String, CaseIterable, Identifiable {
    case fakeListing, abusiveReview, spam, noShow, terms

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fakeListing: L.t("إعلانات مضللة أو غير صحيحة", "Fake or misleading listings")
        case .abusiveReview: L.t("تقييمات مسيئة", "Abusive or offensive reviews")
        case .spam: L.t("سبام أو طلبات متكررة", "Spam or repeated requests")
        case .noShow: L.t("حجوزات بدون حضور", "Booking and not showing up")
        case .terms: L.t("مخالفة شروط الاستخدام", "Breaking the terms of use")
        }
    }
}

/// How long a restriction lasts. A ban has no end date: an admin has to lift it.
enum RestrictionLength: String, CaseIterable, Identifiable {
    case week, month, open

    var id: String { rawValue }

    var title: String {
        switch self {
        case .week: L.t("7 أيام", "7 days")
        case .month: L.t("30 يوم", "30 days")
        case .open: L.t("لين أرفعه", "Until I lift it")
        }
    }

    /// The day the restriction ends by itself, or nil when an admin has to lift it.
    var end: Date? {
        switch self {
        case .week: Calendar.current.date(byAdding: .day, value: 7, to: Date())
        case .month: Calendar.current.date(byAdding: .day, value: 30, to: Date())
        case .open: nil
        }
    }
}

/// The access saved on a profile: the status, why, until when, and who set it.
struct AccountAccess: Hashable {
    /// The longest note the rules accept. The rules count UTF-16 units (an emoji is two, and so is
    /// a letter with a diacritic), so `clip` counts the same way.
    static let noteLimit = 300

    /// Cuts a note to the length the rules accept, without cutting a letter in half.
    static func clip(_ note: String) -> String {
        var clean = ""
        var units = 0
        for letter in note { // one pass, so a very long pasted text stays fast
            units += letter.utf16.count
            if units > noteLimit { break }
            clean.append(letter)
        }
        return clean
    }

    var status: AccountStatus = .active
    var reasons: [AccessReason] = []
    var note: String = ""        // extra words from the admin
    var until: Date? = nil       // only a restriction can have an end date
    var changedAt: Date? = nil
    var changedBy: String? = nil // uid of the admin who set it

    /// The status that counts right now: a restriction with an end date stops by itself.
    var current: AccountStatus {
        if status == .restricted, let until, until <= Date() { return .active }
        return status
    }

    /// The ticked reasons and the note as one line, in the reader's language.
    var reasonText: String {
        let list = reasons.map(\.title).joined(separator: L.t("، ", ", "))
        return [list, note].filter { !$0.isEmpty }.joined(separator: ": ")
    }
}
