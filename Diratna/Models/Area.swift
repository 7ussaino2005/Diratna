// Diratna – F9 · Areas of Bahrain

import Foundation

/// Areas of Bahrain a shop can choose, with a map position for the published item (F9).
struct Area: Identifiable, Hashable {
    let ar: String
    let en: String
    let latitude: Double
    let longitude: Double

    var id: String { ar }   // the Arabic name is what Firestore stores
    var title: String { L.t(ar, en) }

    static let all: [Area] = [
        Area(ar: "المنامة", en: "Manama", latitude: 26.2235, longitude: 50.5876),
        Area(ar: "المحرق", en: "Muharraq", latitude: 26.2572, longitude: 50.6119),
        Area(ar: "الرفاع", en: "Riffa", latitude: 26.1300, longitude: 50.5550),
        Area(ar: "مدينة عيسى", en: "Isa Town", latitude: 26.1736, longitude: 50.5478),
        Area(ar: "مدينة حمد", en: "Hamad Town", latitude: 26.1153, longitude: 50.5070),
        Area(ar: "السيف", en: "Seef", latitude: 26.2330, longitude: 50.5530),
        Area(ar: "البديع", en: "Budaiya", latitude: 26.2153, longitude: 50.4650),
        Area(ar: "الصخير", en: "Sakhir", latitude: 26.0325, longitude: 50.5106),
        Area(ar: "الزلاق", en: "Zallaq", latitude: 26.0450, longitude: 50.4870),
        Area(ar: "أمواج", en: "Amwaj", latitude: 26.2900, longitude: 50.6640),
        Area(ar: "سار", en: "Saar", latitude: 26.1890, longitude: 50.4830)
    ]

    /// Finds an area by the Arabic name stored in Firestore.
    static func find(_ id: String) -> Area? { all.first { $0.id == id } }

    /// The area name in the current language.
    static func title(for id: String) -> String { find(id)?.title ?? id }
}
