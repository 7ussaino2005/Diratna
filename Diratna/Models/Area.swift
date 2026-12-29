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
        // Capital Governorate
        Area(ar: "المنامة", en: "Manama", latitude: 26.2235, longitude: 50.5876),
        Area(ar: "السيف", en: "Seef", latitude: 26.2330, longitude: 50.5530),
        Area(ar: "الجفير", en: "Juffair", latitude: 26.2125, longitude: 50.6050),
        Area(ar: "العدلية", en: "Adliya", latitude: 26.2140, longitude: 50.5920),
        Area(ar: "الحورة", en: "Hoora", latitude: 26.2340, longitude: 50.5900),
        Area(ar: "القضيبية", en: "Gudaibiya", latitude: 26.2280, longitude: 50.5860),
        Area(ar: "أم الحصم", en: "Umm Al Hassam", latitude: 26.2030, longitude: 50.5950),
        Area(ar: "الماحوز", en: "Mahooz", latitude: 26.2190, longitude: 50.5830),
        Area(ar: "الزنج", en: "Zinj", latitude: 26.2200, longitude: 50.5650),
        Area(ar: "البلاد القديم", en: "Bilad Al Qadeem", latitude: 26.2100, longitude: 50.5500),
        Area(ar: "السنابس", en: "Sanabis", latitude: 26.2290, longitude: 50.5420),
        Area(ar: "جدحفص", en: "Jidhafs", latitude: 26.2170, longitude: 50.5400),
        Area(ar: "الديه", en: "Daih", latitude: 26.2290, longitude: 50.5520),
        Area(ar: "كرباباد", en: "Karbabad", latitude: 26.2330, longitude: 50.5300),
        Area(ar: "خليج البحرين", en: "Bahrain Bay", latitude: 26.2440, longitude: 50.5790),
        Area(ar: "توبلي", en: "Tubli", latitude: 26.1950, longitude: 50.5560),
        Area(ar: "سترة", en: "Sitra", latitude: 26.1550, longitude: 50.6200),
        Area(ar: "النبيه صالح", en: "Nabih Saleh", latitude: 26.1850, longitude: 50.5850),
        // Muharraq Governorate
        Area(ar: "المحرق", en: "Muharraq", latitude: 26.2572, longitude: 50.6119),
        Area(ar: "الحد", en: "Hidd", latitude: 26.2460, longitude: 50.6540),
        Area(ar: "عراد", en: "Arad", latitude: 26.2450, longitude: 50.6300),
        Area(ar: "البسيتين", en: "Busaiteen", latitude: 26.2650, longitude: 50.6050),
        Area(ar: "قلالي", en: "Galali", latitude: 26.2770, longitude: 50.6400),
        Area(ar: "سماهيج", en: "Samaheej", latitude: 26.2750, longitude: 50.6300),
        Area(ar: "الدير", en: "Dair", latitude: 26.2830, longitude: 50.6170),
        Area(ar: "ديار المحرق", en: "Diyar Al Muharraq", latitude: 26.3050, longitude: 50.6300),
        Area(ar: "أمواج", en: "Amwaj", latitude: 26.2900, longitude: 50.6640),
        // Northern Governorate
        Area(ar: "مدينة حمد", en: "Hamad Town", latitude: 26.1153, longitude: 50.5070),
        Area(ar: "البديع", en: "Budaiya", latitude: 26.2153, longitude: 50.4650),
        Area(ar: "سار", en: "Saar", latitude: 26.1890, longitude: 50.4830),
        Area(ar: "الجنبية", en: "Janabiya", latitude: 26.1800, longitude: 50.4850),
        Area(ar: "الدراز", en: "Diraz", latitude: 26.2130, longitude: 50.4750),
        Area(ar: "بني جمرة", en: "Bani Jamra", latitude: 26.2140, longitude: 50.4600),
        Area(ar: "الشاخورة", en: "Shakhura", latitude: 26.2180, longitude: 50.5050),
        Area(ar: "الحملة", en: "Hamala", latitude: 26.1580, longitude: 50.4730),
        Area(ar: "الجسرة", en: "Jasra", latitude: 26.1700, longitude: 50.4600),
        Area(ar: "كرزكان", en: "Karzakan", latitude: 26.1200, longitude: 50.4730),
        Area(ar: "دمستان", en: "Dumistan", latitude: 26.1350, longitude: 50.4700),
        Area(ar: "المالكية", en: "Malkiya", latitude: 26.1050, longitude: 50.4900),
        Area(ar: "مدينة سلمان", en: "Salman City", latitude: 26.1900, longitude: 50.4400),
        // Southern Governorate
        Area(ar: "الرفاع", en: "Riffa", latitude: 26.1300, longitude: 50.5550),
        Area(ar: "مدينة عيسى", en: "Isa Town", latitude: 26.1736, longitude: 50.5478),
        Area(ar: "عالي", en: "A'ali", latitude: 26.1550, longitude: 50.5250),
        Area(ar: "سلماباد", en: "Salmabad", latitude: 26.1700, longitude: 50.5200),
        Area(ar: "عوالي", en: "Awali", latitude: 26.0870, longitude: 50.5480),
        Area(ar: "الصخير", en: "Sakhir", latitude: 26.0325, longitude: 50.5106),
        Area(ar: "الزلاق", en: "Zallaq", latitude: 26.0450, longitude: 50.4870),
        Area(ar: "العرين", en: "Al Areen", latitude: 26.0000, longitude: 50.5050),
        Area(ar: "عسكر", en: "Askar", latitude: 26.0600, longitude: 50.6250),
        Area(ar: "جو", en: "Jaw", latitude: 26.0270, longitude: 50.6150),
        Area(ar: "درة البحرين", en: "Durrat Al Bahrain", latitude: 25.8100, longitude: 50.6050),
        Area(ar: "المعامير", en: "Ma'ameer", latitude: 26.1350, longitude: 50.6150)
    ]

    /// Finds an area by the Arabic name stored in Firestore.
    static func find(_ id: String) -> Area? { all.first { $0.id == id } }

    /// The area name in the current language.
    static func title(for id: String) -> String { find(id)?.title ?? id }
}
