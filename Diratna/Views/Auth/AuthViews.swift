// Diratna – F1 · Login, sign-up, verification and interests

import SwiftUI

// MARK: - Splash

/// Splash shown while the app checks the saved session.
/// It looks exactly like the launch screen, so the change between them is not visible.
struct SplashView: View {
    var body: some View {
        ZStack {
            Color("SplashBackground")
            Image("SplashLogo").accessibilityLabel("Diratna")
        }
        .ignoresSafeArea()
    }
}

// MARK: - Shared pieces

/// Arabic / English switch on the login screen.
struct LanguageSwitch: View {
    @AppStorage("lang") private var lang = "ar"
    var body: some View {
        Picker("Language", selection: $lang) {
            Text("AR").tag("ar")
            Text("EN").tag("en")
        }
        .pickerStyle(.segmented)
        .frame(width: 120)
    }
}

/// Text field with icon, error state and optional secure entry.
struct AuthField: View {
    let title: String
    let icon: String
    @Binding var text: String
    var secure = false
    var error: String? = nil
    var keyboard: UIKeyboardType = .default
    var contentType: UITextContentType? = nil
    var ltr = false
    var onEditingEnded: () -> Void = {}

    @State private var reveal = false
    @FocusState private var focused: Bool
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.app(13, .semibold)).foregroundStyle(Theme.ink)
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundStyle(Theme.muted)
                Group {
                    if secure && !reveal {
                        SecureField(title, text: $text, prompt: Text(verbatim: ""))
                    } else {
                        TextField(title, text: $text, prompt: Text(verbatim: ""))
                    }
                }
                .font(.app(15))
                .keyboardType(keyboard)
                .textContentType(contentType)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .environment(\.layoutDirection, ltr ? .leftToRight : direction)
                .focused($focused)
                if secure {
                    Button { reveal.toggle() } label: {
                        Image(systemName: reveal ? "eye.slash" : "eye").foregroundStyle(reveal ? Theme.tealText : Theme.muted)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(reveal ? L.t("إخفاء كلمة المرور", "Hide password") : L.t("إظهار كلمة المرور", "Show password"))
                }
            }
            .padding(.horizontal, 14)
            .frame(minHeight: 54)
            .background(error != nil ? Theme.danger.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(error != nil ? Theme.danger : (focused ? Theme.teal : Theme.line), lineWidth: 1.5))
            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.app(12)).foregroundStyle(Theme.dangerText)
            }
        }
        .onChange(of: focused) { _, isFocused in if !isFocused { onEditingEnded() } }
    }
}

// MARK: - Auth flow container

/// Login and sign-up share one navigation stack.
struct AuthFlowView: View {
    var body: some View {
        NavigationStack {
            LoginView()
                .navigationDestination(for: String.self) { route in
                    if route == "signup" { SignupView() }
                }
        }
    }
}

// MARK: - Login

/// Log in with a username or an email (F1).
struct LoginView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var identifier = ""
    @State private var password = ""
    @State private var showForgot = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack { Spacer(); LanguageSwitch() }
                Image("Logo")
                    .resizable().scaledToFit()
                    .frame(width: 130)
                    .accessibilityLabel(L.t("شعار ديرتنا", "Diratna logo"))
                    .padding(.top, 10)
                Text(L.t("أهلاً فيك في ديرتنا", "Welcome to Diratna")).font(.app(24, .bold))
                Text(L.t("سجّل دخولك واكتشف الفعاليات والأماكن والتجارب في البحرين",
                         "Log in to explore events, places and experiences in Bahrain"))
                    .font(.app(14)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)

                AuthField(title: L.t("اسم المستخدم أو البريد الإلكتروني", "Username or email"), icon: "person",
                          text: $identifier,
                          keyboard: .emailAddress, contentType: .username, ltr: true)
                AuthField(title: L.t("كلمة المرور", "Password"), icon: "key", text: $password, secure: true,
                          error: session.errorMessage, contentType: .password, ltr: true)

                HStack {
                    Spacer()
                    Button { showForgot = true } label: {
                        Text(L.t("نسيت كلمة المرور؟", "Forgot password?")).frame(minHeight: 44)
                    }
                    .font(.app(13, .semibold))
                }

                Button {
                    Task { await session.login(identifier: identifier, password: password) }
                } label: {
                    if session.isBusy { ProgressView().tint(.white) } else { Text(L.t("تسجيل الدخول", "Log in")) }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(session.isBusy)

                SocialSignInButtons()

                HStack(spacing: 4) {
                    Text(L.t("ما عندك حساب؟", "Don't have an account?")).foregroundStyle(Theme.muted)
                    NavigationLink(L.t("سجّل الحين", "Sign up"), value: "signup").fontWeight(.semibold)
                }
                .font(.app(14))
                .padding(.top, 8)
            }
            .padding(24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .background { WavesBackground() }
        .sheet(isPresented: $showForgot) { ForgotPasswordSheet().presentationDetents([.medium]).appLayoutDirection() }
        .onAppear { session.errorMessage = nil }
    }
}

/// Sends a password reset link.
struct ForgotPasswordSheet: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var message: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
            Text(L.t("نسيت كلمة المرور؟", "Forgot password?")).font(.app(20, .bold))
            Text(L.t("اكتب بريدك ونرسل لك رابط تغيير كلمة المرور", "Enter your email and we'll send you a reset link"))
                .font(.app(14)).foregroundStyle(Theme.muted)
            AuthField(title: L.t("البريد الإلكتروني", "Email"), icon: "envelope", text: $email, keyboard: .emailAddress, ltr: true)
            if let message { Text(message).font(.app(13)).foregroundStyle(Theme.tealText) }
            Button(L.t("أرسل الرابط", "Send link")) {
                Task { message = await session.resetPassword(email: email) }
            }
            .buttonStyle(PrimaryButtonStyle(enabled: !email.isEmpty))
            .disabled(email.isEmpty)
            }
            .padding(24)
        }
        .background(Theme.bg)
    }
}

// MARK: - Sign up

/// Sign-up form with live validation (F1).
struct SignupView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var form = SignupForm()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                StepIndicator(step: 1)
                Text(L.t("أنشئ حسابك", "Create your account")).font(.app(24, .bold)).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                Text(L.t("انضم لديرتنا وابدأ رحلتك في البحرين", "Join Diratna and start your journey across Bahrain"))
                    .font(.app(14)).foregroundStyle(Theme.muted).multilineTextAlignment(.center).frame(maxWidth: .infinity)

                UserTypePicker(selection: $form.type)

                HStack(alignment: .top, spacing: 10) {
                    AuthField(title: L.t("الاسم الأول", "First name"), icon: "person", text: $form.firstName,
                              error: form.visibleError(.firstName), contentType: .givenName) { form.touched.insert(.firstName) }
                    AuthField(title: L.t("اسم العائلة", "Last name"), icon: "person", text: $form.lastName,
                              error: form.visibleError(.lastName), contentType: .familyName) { form.touched.insert(.lastName) }
                }
                AuthField(title: L.t("اسم المستخدم", "Username"), icon: "at", text: $form.username,
                          error: form.visibleError(.username), contentType: .username, ltr: true) { form.touched.insert(.username) }
                    .onChange(of: form.username) { _, new in form.username = new.lowercased().replacingOccurrences(of: " ", with: "") }
                Text(L.t("حروف إنجليزية صغيرة وأرقام و _ و . بس، من 3 إلى 20", "Lowercase letters, numbers, _ and . only, 3–20 characters"))
                    .font(.app(11)).foregroundStyle(Theme.muted)
                AuthField(title: L.t("البريد الإلكتروني", "Email"), icon: "envelope", text: $form.email,
                          error: form.visibleError(.email), keyboard: .emailAddress, contentType: .emailAddress, ltr: true) { form.touched.insert(.email) }
                AuthField(title: L.t("رقم الجوال (+973)", "Mobile (+973)"), icon: "phone", text: $form.phone,
                          error: form.visibleError(.phone), keyboard: .numberPad, contentType: .telephoneNumber, ltr: true) { form.touched.insert(.phone) }
                AuthField(title: L.t("كلمة المرور", "Password"), icon: "key", text: $form.password, secure: true,
                          error: form.visibleError(.password), contentType: .newPassword, ltr: true) { form.touched.insert(.password) }

                PasswordStrengthView(form: form)

                AuthField(title: L.t("تأكيد كلمة المرور", "Confirm password"), icon: "key", text: $form.confirmPassword, secure: true,
                          error: form.visibleError(.confirm), contentType: .newPassword, ltr: true) { form.touched.insert(.confirm) }

                Toggle(isOn: $form.acceptedTerms) {
                    Text(L.t("أوافق على الشروط والأحكام", "I agree to the terms and conditions")).font(.app(13))
                }
                NavigationLink(L.t("اقرأ الشروط", "Read the terms")) { InfoPageView(kind: .terms) }
                    .font(.app(13, .semibold))
                    .frame(minHeight: 44)
                if let e = form.visibleError(.terms) {
                    Text(e).font(.app(12)).foregroundStyle(Theme.dangerText)
                }

                if let error = session.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle").font(.app(13)).foregroundStyle(Theme.dangerText)
                }

                Button {
                    form.touchAll()
                    guard form.isValid else { return }
                    Task { _ = await session.signUp(form) }
                } label: {
                    if session.isBusy { ProgressView().tint(.white) } else { Text(L.t("إنشاء الحساب", "Create account")) }
                }
                .buttonStyle(PrimaryButtonStyle(enabled: form.isValid))
                .disabled(session.isBusy)

                // Apple and Google fill in the name and email; the type chosen above still applies.
                SocialSignInButtons(type: form.type)
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background { WavesBackground() }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { session.errorMessage = nil }
    }
}

/// Cards for choosing Explorer, Activity Provider or Community Host.
struct UserTypePicker: View {
    @Binding var selection: UserType

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L.t("نوع الحساب", "Account type")).font(.app(13, .semibold)).foregroundStyle(Theme.ink)
            ForEach(UserType.signUpChoices) { type in
                let on = selection == type
                Button { selection = type } label: {
                    HStack(spacing: 12) {
                        Image(systemName: type.icon)
                            .foregroundStyle(Theme.tealText)
                            .frame(width: 42, height: 42)
                            .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 12))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(type.title).font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                            Text(type.detail).font(.app(12)).foregroundStyle(Theme.muted)
                        }
                        .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                        Image(systemName: on ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(on ? Theme.tealText : Theme.muted)
                    }
                    .padding(12)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(on ? Theme.teal : Theme.line, lineWidth: 1.5))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
    }
}

/// Shows which of the three sign-up steps the user is on.
struct StepIndicator: View {
    let step: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(1...3, id: \.self) { i in
                Capsule().fill(i <= step ? Theme.teal : Theme.line).frame(width: i == step ? 34 : 22, height: 5)
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityLabel(L.t("الخطوة \(step) من 3", "Step \(step) of 3"))
    }
}

/// Strength bar + live checklist of password rules.
struct PasswordStrengthView: View {
    let form: SignupForm
    private let colors: [Color] = [Theme.line, Theme.danger, .orange, Theme.gold, Color(hex: 0x7CC47F), Theme.success]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                ForEach(1...5, id: \.self) { i in
                    Capsule().fill(i <= form.strength ? colors[form.strength] : Theme.line).frame(height: 5)
                }
                Text(form.strengthLabel).font(.app(12, .semibold)).foregroundStyle(Theme.muted).frame(minWidth: 60)
            }
            FlowLayout(spacing: 6) {
                ForEach(form.rules) { rule in
                    let ok = rule.check(form.password)
                    Label(rule.title, systemImage: ok ? "checkmark.circle.fill" : "circle")
                        .font(.app(11))
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .background(ok ? Theme.success.opacity(0.12) : Theme.card, in: Capsule())
                        .overlay(Capsule().stroke(ok ? Theme.success.opacity(0.4) : Theme.line))
                        .foregroundStyle(ok ? Theme.successText : Theme.muted)
                }
            }
        }
    }
}

/// Simple wrapping layout for chips.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    /// Measures the rows needed for the available width.
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > width, x > 0 { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: width == .infinity ? x : width, height: y + rowHeight)
    }

    /// Places each chip and starts a new row when it does not fit.
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

// MARK: - Verify email

/// Waits for the user to open the link Firebase sent by email.
struct VerifyEmailView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var message: String?
    @State private var checking = false

    var body: some View {
        ScrollView {
        VStack(spacing: 16) {
            StepIndicator(step: 2)
            Image(systemName: "envelope.badge")
                .font(.system(size: 40))
                .foregroundStyle(Theme.tealText)
                .frame(width: 84, height: 84)
                .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 26))
                .padding(.top, 30)
            Text(L.t("تأكيد البريد الإلكتروني", "Verify your email")).font(.app(24, .bold))
            Text(L.t("أرسلنا رابط تأكيد على", "We sent a verification link to"))
                .font(.app(14)).foregroundStyle(Theme.muted)
            Text(session.user?.email ?? "").font(.app(15, .semibold))
            Text(L.t("افتح الإيميل واضغط الرابط، بعدين ارجع هني.", "Open the email, tap the link, then come back here."))
                .font(.app(13)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
            if let message { Text(message).font(.app(13)).foregroundStyle(Theme.goldText).multilineTextAlignment(.center) }
            Button {
                Task {
                    checking = true
                    let verified = await session.checkEmailVerified()
                    if !verified {
                        message = L.t("للحين ما تأكد البريد", "Email not verified yet")
                    }
                    checking = false
                }
            } label: {
                if checking { ProgressView().tint(.white) } else { Text(L.t("أكدت بريدي", "I've verified")) }
            }
            .buttonStyle(PrimaryButtonStyle())
            Button(L.t("إعادة إرسال الرابط", "Resend link")) { Task { message = await session.resendVerification() } }
                .font(.app(14, .semibold))
                .frame(minHeight: 44)
            Button(L.t("بعدين", "Later")) { session.skipVerification() }
                .font(.app(13)).foregroundStyle(Theme.muted)
                .frame(minHeight: 44)
            Button(L.t("تسجيل الخروج", "Log out")) { session.logout() }
                .font(.app(13)).frame(minHeight: 44)
        }
        .padding(24)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        }
        .background { WavesBackground() }
    }
}

// MARK: - Interests (onboarding)

/// The user picks the categories they like.
struct InterestsView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var selected: Set<String> = [ItemCategory.events.rawValue]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                StepIndicator(step: 3)
                Text(L.t("هلا \(session.user?.firstName ?? "")! شنو تحب؟", "Hi \(session.user?.firstName ?? "")! What do you enjoy?"))
                    .font(.app(22, .bold)).frame(maxWidth: .infinity)
                Text(L.t("اختار شي واحد أو أكثر عشان نقترح لك أشياء تناسبك", "Choose one or more so we can suggest things for you"))
                    .font(.app(14)).foregroundStyle(Theme.muted).frame(maxWidth: .infinity).multilineTextAlignment(.center)
                ForEach(ItemCategory.allCases) { category in
                    let on = selected.contains(category.rawValue)
                    Button {
                        if on { selected.remove(category.rawValue) } else { selected.insert(category.rawValue) }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: category.icon)
                                .foregroundStyle(category.tint)
                                .frame(width: 50, height: 50)
                                .background(category.color, in: RoundedRectangle(cornerRadius: 15))
                            VStack(alignment: .leading) {
                                Text(category.title).font(.app(15, .semibold)).foregroundStyle(Theme.ink)
                                Text(category.subtitle).font(.app(12)).foregroundStyle(Theme.muted)
                            }
                            Spacer()
                            Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                .font(.title2).foregroundStyle(on ? Theme.tealText : Theme.muted)
                        }
                        .padding(14)
                        .background(on ? Theme.tealLight : Theme.card, in: RoundedRectangle(cornerRadius: 18))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(on ? Theme.teal : Theme.line, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
                if let error = session.errorMessage { Text(error).font(.app(13)).foregroundStyle(Theme.dangerText) }
                Button(L.t("يلا نبدأ", "Let's go")) {
                    Task { await session.saveInterests(Array(selected)) }
                }
                .buttonStyle(PrimaryButtonStyle(enabled: !selected.isEmpty))
                .disabled(selected.isEmpty)
                .padding(.top, 8)
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background { WavesBackground() }
    }
}
