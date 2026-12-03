// Collects account details and opens verification when the input is valid.
import SwiftUI

struct SignUpView: View {
    @State private var vm = SignUpViewModel()
    @Environment(\.dismiss) private var dismiss
    var onCreate: (String) -> Void = { _ in }

    var body: some View {
        AuthPage {
            AuthBackButton()
            AuthHeading(title: "Create Account",
                        subtitle: "Join Diratna and start your journey across Bahrain.", showsLogo: true)
            AuthField(title: "First Name", icon: "person") {
                TextField("First Name", text: $vm.firstName).textContentType(.givenName)
            }
            AuthField(title: "Last Name", icon: "person") {
                TextField("Last Name", text: $vm.lastName).textContentType(.familyName)
            }
            AuthField(title: "Phone Number", icon: "phone") {
                Text("+973").foregroundStyle(.secondary)
                TextField("Phone Number", text: $vm.phone)
                    .keyboardType(.numberPad).textContentType(.telephoneNumber)
                    .onChange(of: vm.phone) { vm.phone = vm.phoneDigits }
            }
            AuthPasswordField(title: "Password", password: $vm.password,
                              isVisible: $vm.showsPassword, isNewPassword: true)
            AuthPasswordField(title: "Confirm Password", password: $vm.confirmation,
                              isVisible: $vm.showsConfirmation, isNewPassword: true)
            Button("Create Account") { onCreate(vm.fullPhone) }
                .buttonStyle(DiratnaButtonStyle()).disabled(!vm.canContinue)
            Button {
                dismiss()
            } label: {
                HStack(spacing: 4) {
                    Text("Already have an account?").foregroundStyle(.secondary)
                    Text("Log in").bold().foregroundStyle(Color.dTeal)
                }
                .font(.footnote)
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .toolbar(.hidden, for: .navigationBar)
        .tint(.dTeal)
    }
}

#Preview { NavigationStack { SignUpView() } }
