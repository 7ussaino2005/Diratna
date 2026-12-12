// Diratna – F6 · Saved items

import SwiftUI

/// Items the user saved.
struct SavedView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(CatalogViewModel.self) private var catalog

    var body: some View {
        let saved = catalog.items.filter { session.user?.saved.contains($0.id) ?? false }
        List(saved) { item in
            NavigationLink(value: item) { ItemRow(item: item) }
                .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .overlay {
            if saved.isEmpty { EmptyStateView(icon: "bookmark", title: L.t("ما حفظت شي للحين", "Nothing saved yet"), illustration: "illustration_heritage_houses") }
        }
        .navigationTitle(L.t("المحفوظات", "Saved"))
    }
}
