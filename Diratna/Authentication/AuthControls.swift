// Shares the adaptive authentication layout, branded controls and field styling.
import SwiftUI

struct AuthPage<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        Form {
            VStack(alignment: .leading, spacing: 16) { content }
                .padding(24)
                .padding(.bottom, 100)
                .frame(maxWidth: 500)
                .frame(maxWidth: .infinity)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .wavesBackground()
        .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
    }
}

struct AuthBackButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button {
            dismiss()
        } label: {
            Image(systemName: "chevron.left")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.dNavy)
                .frame(width: 44, height: 44)
                .background(Color(.systemBackground), in: Circle())
                .overlay { Circle().strokeBorder(Color(.separator)) }
                .shadow(color: .black.opacity(0.08), radius: 3, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Back")
    }
}

struct AuthHeading: View {
    let title: String
    let subtitle: String
    var showsLogo = false
    var leading = false
    var topPadding: CGFloat = 0

    var body: some View {
        VStack(alignment: leading ? .leading : .center, spacing: 8) {
            if showsLogo {
                Image("Logo").resizable().scaledToFit().frame(width: 68)
                    .accessibilityHidden(true)
            }
            Text(title).font(.title.bold()).foregroundStyle(Color.dNavy)
                .accessibilityAddTraits(.isHeader)
            Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
        }
        .multilineTextAlignment(leading ? .leading : .center)
        .frame(maxWidth: .infinity, alignment: leading ? .leading : .center)
        .padding(.top, topPadding)
        .padding(.bottom, 14)
    }
}

struct AuthField<Content: View>: View {
    let title: String
    let icon: String
    var hasError = false
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.subheadline.bold()).accessibilityHidden(true)
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundStyle(.secondary).accessibilityHidden(true)
                content
            }
            .padding(.horizontal, 12)
            .frame(minHeight: 50)
            .background(hasError ? Color.dRed.opacity(0.08) : Color(.systemBackground),
                        in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(hasError ? Color.dRed : Color(.separator), lineWidth: 1.5)
                    .allowsHitTesting(false)
            }
        }
    }
}

struct AuthPasswordField: View {
    let title: String
    @Binding var password: String
    @Binding var isVisible: Bool
    var hasError = false
    var isNewPassword = false

    var body: some View {
        AuthField(title: title, icon: "lock", hasError: hasError) {
            Group {
                if isVisible { TextField(title, text: $password) }
                else { SecureField(title, text: $password) }
            }
            .textContentType(isNewPassword ? .newPassword : .password)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            Button {
                isVisible.toggle()
            } label: {
                Image(systemName: isVisible ? "eye" : "eye.slash")
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .accessibilityLabel(isVisible ? "Hide \(title.lowercased())" : "Show \(title.lowercased())")
        }
    }
}

struct DiratnaButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, minHeight: 50)
            .contentShape(Rectangle())
            .background(Color.dTeal.opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45),
                        in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview("Authentication controls") {
    NavigationStack {
        AuthPage {
            AuthHeading(title: "Welcome to Diratna", subtitle: "Authentication controls", showsLogo: true)
            AuthField(title: "Email", icon: "envelope") { TextField("Email", text: .constant("")) }
            AuthPasswordField(title: "Password", password: .constant(""), isVisible: .constant(false))
            Button("Log In") {}.buttonStyle(DiratnaButtonStyle())
        }
    }
}
