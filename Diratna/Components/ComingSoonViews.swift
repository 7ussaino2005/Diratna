// Diratna – Placeholders for features that another member is building

import SwiftUI

/// Replaced by the outing planner (F4).
struct PlannerView: View {
    var body: some View { ComingSoonView(title: L.t("خطط طلعتك", "Plan your outing"), icon: "sparkles") }
}

/// Replaced by "Pick for me" (F4).
struct LuckyPickView: View {
    var body: some View { ComingSoonView(title: L.t("اختار لي", "Pick for me"), icon: "dice") }
}

/// Tells the user that a feature is not ready yet.
struct ComingSoonView: View {
    let title: String
    let icon: String
    var body: some View {
        ContentUnavailableView(title, systemImage: icon, description: Text(L.t("قريباً", "Coming soon")))
    }
}
