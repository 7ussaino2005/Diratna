// Diratna – F1 · Fields that change with the account type

import SwiftUI

/// The questions for one account type. Used by sign-up and by "Edit profile".
/// Explorer: who they go out with and their area. Activity Provider: business name, what they offer and area.
/// Community Host: community name, who the meetups are for and area. Sprint 4 adds, for both of these,
/// a mobile number, Instagram, and a CR number (Activity Provider) or a note about their experience
/// (trainer or Community Host).
struct AccountDetailsFields: View {
    let type: UserType
    @Binding var details: AccountDetails
    var nameError: String? = nil
    var areaError: String? = nil
    var focusError: String? = nil
    var mobileError: String? = nil
    var instagramError: String? = nil
    var registrationError: String? = nil
    var bioError: String? = nil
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
            if type.isOrganizer {
                AuthField(title: L.t("رقم الجوال", "Mobile number"), icon: "phone", text: $details.mobile, error: mobileError,
                          keyboard: .phonePad, contentType: .telephoneNumber, ltr: true)
                    .onChange(of: details.mobile) { _, new in
                        // Digits and + only. Arabic digits (٣٦٦) are saved as 366.
                        let digits = AccountDetails.phoneDigits(new)
                        if digits != new { details.mobile = digits }
                    }
                AuthField(title: L.t("الإنستغرام (اختياري)", "Instagram (optional)"), icon: "at", text: $details.instagram,
                          error: instagramError, keyboard: .asciiCapable, ltr: true)
                if details.needsRegistration(for: type) {
                    AuthField(title: L.t("رقم السجل التجاري", "Commercial registration (CR) number"), icon: "doc.text",
                              text: $details.registration, error: registrationError, keyboard: .numbersAndPunctuation, ltr: true)
                        .onChange(of: details.registration) { _, new in
                            // Digits and dashes only, such as 12345-1. Arabic digits (١٢٣) are saved as 123.
                            details.registration = String(new.compactMap { character -> String? in
                                character == "-" ? "-" : character.wholeNumberValue.flatMap { (0...9).contains($0) ? String($0) : nil }
                            }.joined().prefix(15))
                        }
                } else if details.needsBio(for: type) {
                    AuthTextArea(title: L.t("نبذة عن خبرتك", "About your experience"),
                                 prompt: type == .host
                                    ? L.t("مثال: أنظّم جولات مشي أسبوعية لكبار السن منذ 3 سنوات", "e.g. I have run weekly walks for seniors for 3 years")
                                    : L.t("مثال: مدرب سباحة معتمد منذ 5 سنوات", "e.g. A certified swimming coach for 5 years"),
                                 text: $details.bio, maxLength: AccountDetails.maxBioLength, error: bioError)
                }
            }
        }
    }
}

/// A few lines of text that look like `AuthField`, with a character count.
struct AuthTextArea: View {
    let title: String
    let prompt: String
    @Binding var text: String
    let maxLength: Int
    var error: String? = nil
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundStyle(Theme.ink)
            TextField(title, text: $text, prompt: Text(prompt), axis: .vertical)
                .font(.app(15))
                .lineLimit(3...6)
                .focused($focused)
                .padding(14)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(error != nil ? Theme.danger : (focused ? Theme.teal : Theme.line), lineWidth: 1.5))
                .onChange(of: text) { _, new in if new.count > maxLength { text = String(new.prefix(maxLength)) } }
            HStack {
                if let error {
                    Label(error, systemImage: "exclamationmark.circle").foregroundStyle(Theme.dangerText)
                }
                Spacer()
                Text("\(text.count)/\(maxLength)").foregroundStyle(Theme.muted).monospacedDigit()
            }
            .font(.app(12))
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
                    Text(chosen ?? L.t("اختر", "Choose"))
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
            .accessibilityValue(chosen ?? L.t("لم يتم الاختيار", "Not chosen"))
            if let error {
                Label(error, systemImage: "exclamationmark.circle").font(.app(12)).foregroundStyle(Theme.dangerText)
            }
        }
    }
}
