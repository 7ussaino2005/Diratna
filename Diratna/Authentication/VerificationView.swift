// Displays four code boxes backed by a single accessible SMS-code input.
import SwiftUI

struct VerificationView: View {
    let phone: String
    var onVerified: () -> Void = {}
    @State private var vm = VerificationViewModel()
    @FocusState private var codeFocused: Bool

    var body: some View {
        AuthPage {
            AuthBackButton()
            AuthHeading(title: "Verify Your Account", subtitle: "Enter the 4-digit code sent by SMS to \(phone)")
            ZStack {
                HStack(spacing: 12) {
                    ForEach(0..<4) { index in
                        let digits = Array(vm.digits)
                        Text(digits.indices.contains(index) ? String(digits[index]) : " ")
                            .font(.title2.monospacedDigit())
                            .frame(maxWidth: 58, minHeight: 54)
                            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12))
                            .overlay {
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(index == digits.count && codeFocused ? Color.dTeal : Color(.separator))
                            }
                    }
                }
                .accessibilityHidden(true)
                TextField("4-digit verification code", text: $vm.code, prompt: Text(verbatim: ""))
                    .keyboardType(.numberPad)
                    .textContentType(.oneTimeCode)
                    .focused($codeFocused)
                    .foregroundStyle(.clear)
                    .tint(.clear)
                    .onChange(of: vm.code) { vm.code = vm.digits }
                    .frame(minHeight: 54)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 42)
            Button("Verify") {
                codeFocused = false
                onVerified()
            }
                .buttonStyle(DiratnaButtonStyle()).disabled(!vm.canVerify)
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let remaining = vm.secondsRemaining(at: context.date)
                Button(remaining == 0 ? "Resend Code" : "Resend Code (\(remaining)s)") {
                    vm.resend()
                    codeFocused = true
                }
                .disabled(remaining > 0)
                .font(.footnote.bold())
                .frame(maxWidth: .infinity, minHeight: 44)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .tint(.dTeal)
    }
}

#Preview { NavigationStack { VerificationView(phone: "+973 36000000") } }
