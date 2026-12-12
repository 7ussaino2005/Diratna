// Diratna – F6 · Edit the name and phone number

import SwiftUI

/// Edit the name and phone number.
struct EditProfileView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var firstName = ""
    @State private var lastName = ""
    @State private var phone = ""
    @State private var saving = false

    private var isValid: Bool {
        !firstName.trimmingCharacters(in: .whitespaces).isEmpty
            && !lastName.trimmingCharacters(in: .whitespaces).isEmpty
            && SignupForm.isBahrainiMobile(phone)
    }

    var body: some View {
        Form {
            Section {
                TextField(L.t("الاسم الأول", "First name"), text: $firstName)
                TextField(L.t("اسم العائلة", "Last name"), text: $lastName)
                TextField(L.t("رقم الجوال", "Mobile"), text: $phone).keyboardType(.numberPad)
            } footer: {
                if let error = session.errorMessage {
                    Text(error).foregroundStyle(Theme.dangerText)
                } else if !isValid {
                    Text(L.t("اكتب الاسم ورقم بحريني من 8 أرقام", "Enter your name and an 8-digit Bahraini number"))
                }
            }
            Section {
                LabeledContent(L.t("اسم المستخدم", "Username"), value: "@\(session.user?.username ?? "")")
                LabeledContent(L.t("البريد", "Email"), value: session.user?.email ?? "")
            }
        }
        .font(.app(15))
        .navigationTitle(L.t("تعديل البروفايل", "Edit profile"))
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button(L.t("حفظ", "Save")) {
                    Task {
                        saving = true
                        let done = await session.updateProfile(firstName: firstName.trimmingCharacters(in: .whitespaces),
                                                               lastName: lastName.trimmingCharacters(in: .whitespaces),
                                                               phone: phone.filter(\.isNumber))
                        saving = false
                        if done { dismiss() }
                    }
                }
                .disabled(!isValid || saving)
            }
        }
        .onAppear {
            session.errorMessage = nil
            firstName = session.user?.firstName ?? ""
            lastName = session.user?.lastName ?? ""
            phone = session.user?.phone ?? ""
        }
    }
}
