// Diratna – F1 · Fields that change with the account type

import SwiftUI

/// The questions for one account type. Used by sign-up and by "Edit profile".
struct AccountDetailsFields: View {
    let type: UserType
    @Binding var details: AccountDetails
    var nameError: String? = nil
    var areaError: String? = nil
    var focusError: String? = nil
    var onNameEnded: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title = AccountDetails.nameTitle(for: type) {
                AuthField(title: title, icon: type.icon, text: $details.name, error: nameError,
                          contentType: .organizationName, onEditingEnded: onNameEnded)
            }
            ChoiceField(title: AccountDetails.focusTitle(for: type), icon: "sparkles",
                        choices: AccountDetails.choices(for: type), selection: $details.focus, error: focusError)
            ChoiceField(title: type == .explorer ? L.t("منطقتك", "Your area") : L.t("المنطقة", "Area"), icon: "mappin.and.ellipse",
                        choices: Area.all.map { .init(id: $0.id, title: $0.title) },
                        selection: $details.area, error: areaError)
            if type == .provider {
                AuthField(title: L.t("رقم السجل التجاري (اختياري)", "CR number (optional)"), icon: "doc.text",
                          text: $details.registration, keyboard: .numbersAndPunctuation, ltr: true)
                    .onChange(of: details.registration) { _, new in
                        // Digits and dashes only, such as 12345-1. Arabic digits (١٢٣) are saved as 123.
                        details.registration = String(new.compactMap { character -> String? in
                            character == "-" ? "-" : character.wholeNumberValue.flatMap { (0...9).contains($0) ? String($0) : nil }
                        }.joined().prefix(15))
                    }
            }
        }
    }
}

/// A menu that looks like `AuthField`.
struct ChoiceField: View {
    let title: String
    let icon: String
    let choices: [AccountDetails.Choice]
    @Binding var selection: String
    var error: String? = nil

    private var chosen: String? { choices.first { $0.id == selection }?.title }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundStyle(Theme.ink)
            Menu {
                Picker(title, selection: $selection) {
                    ForEach(choices) { Text($0.title).tag($0.id) }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: icon).foregroundStyle(Theme.muted)
                    Text(chosen ?? L.t("اختار", "Choose"))
                        .font(.app(15)).foregroundStyle(chosen == nil ? Theme.muted : Theme.ink)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.up.chevron.down").font(.system(size: 12)).foregroundStyle(Theme.muted)
                }
                .padding(.horizontal, 14)
                .frame(minHeight: 54)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(error != nil ? Theme.danger : Theme.line, lineWidth: 1.5))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(title)
            .accessibilityValue(chosen ?? L.t("ما اخترت", "Not chosen"))
            if let error {
                Label(error, systemImage: "exclamationmark.circle").font(.app(12)).foregroundStyle(Theme.dangerText)
            }
        }
    }
}
