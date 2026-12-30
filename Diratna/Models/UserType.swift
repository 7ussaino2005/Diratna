// Diratna – F1 · User types

import Foundation

/// What a user can do in the app. The raw value is saved as `role` in `users/{uid}`.
enum UserType: String, CaseIterable, Identifiable {
    case explorer = "user" // the value used by accounts made before user types were added
    case provider, host, admin

    var id: String { rawValue }

    /// The types people can choose when they sign up. Admin is only set in the Firebase console.
    static let signUpChoices: [UserType] = [.explorer, .provider, .host]

    /// Sprint 4: Activity Providers and Community Hosts both organize, so they add listings
    /// after the admin checks their details.
    var isOrganizer: Bool { self == .provider || self == .host }

    var title: String {
        switch self {
        case .explorer: L.t("مستكشف", "Explorer")
        case .provider: L.t("مقدّم أنشطة", "Activity Provider")
        case .host: L.t("منظّم تجمعات", "Community Host")
        case .admin: L.t("مشرف", "Admin")
        }
    }

    var detail: String {
        switch self {
        case .explorer: L.t("اكتشف الأنشطة واحجزها وقيّمها", "Discover, book and review activities")
        case .provider: L.t("أضف محلك وفعالياتك ودوراتك", "Add your shop, events and courses")
        case .host: L.t("نظّم تجمعات وفعاليات للمجتمع", "Organize meetups and community events")
        case .admin: L.t("راجع الطلبات واقبلها أو ارفضها", "Review, approve or reject requests")
        }
    }

    var icon: String {
        switch self {
        case .explorer: "safari"
        case .provider: "storefront"
        case .host: "person.3"
        case .admin: "checkmark.shield"
        }
    }

    /// The requests this type can send for review. Keep equal to `maySend` in firestore.rules.
    var requestKinds: [ListingRequest.Kind] {
        switch self {
        case .explorer: []
        case .provider: [.shop, .event, .activity, .course, .ad]
        case .host: [.gathering, .event]
        case .admin: ListingRequest.Kind.allCases
        }
    }
}
