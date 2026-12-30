// Diratna – F1 · Login, sign-up, verification and interests

import SwiftUI

// MARK: - Splash

/// Splash shown while the app checks the saved session.
/// It looks exactly like the launch screen, so the change between them is not visible.
struct SplashView: View {
    var body: some View {
        ZStack {
            Color("SplashBackground")
            Image("SplashLogo").accessibilityLabel(L.t("ديرتنا", "Diratna"))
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
    /// F1: names start with a capital letter on their own; emails and passwords never do.
    var capitalization: TextInputAutocapitalization = .never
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
                .textInputAutocapitalization(capitalization)
                .autocorrectionDisabled()
                .environment(\.layoutDirection, ltr ? .leftToRight : direction)
                .focused($focused)
                if secure {
                    Button { reveal.toggle() } label: {
                        Image(systemName: reveal ? "eye" : "eye.slash").foregroundStyle(reveal ? Theme.tealText : Theme.muted)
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

/// Log in with an email and a password (F1).
struct LoginView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var identifier = ""
    @State private var password = ""
    @State private var showForgot = false

    var body: some View {
        // One copy of the form, centred when it fits. It scrolls only when it cannot fit (a small
        // phone, large text, or the keyboard is open). Switching between two copies of the form
        // (as ViewThatFits did) made the field lose its keyboard as soon as the keyboard opened.
        GeometryReader { proxy in
            ScrollView {
                form.frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
        }
        .background { WavesBackground() }
        .sheet(isPresented: $showForgot) { ForgotPasswordSheet().presentationDetents([.medium]).appLayoutDirection() }
        .onAppear { session.errorMessage = nil }
    }

    private var form: some View {
        VStack(spacing: 10) {
            HStack { Spacer(); LanguageSwitch() }
            Image("Logo")
                .resizable().scaledToFit()
                .frame(width: 105)
                .accessibilityLabel(L.t("شعار ديرتنا", "Diratna logo"))
            Text(L.t("أهلاً بك في ديرتنا", "Welcome to Diratna")).font(.app(24, .bold))
            Text(L.t("سجّل دخولك واكتشف الفعاليات والأماكن والتجارب في البحرين",
                     "Log in to explore events, places and experiences in Bahrain"))
                .font(.app(14)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)

            AuthField(title: L.t("البريد أو اسم المستخدم", "Email or username"), icon: "person.crop.circle",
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
                Text(L.t("ليس لديك حساب؟", "Don't have an account?")).foregroundStyle(Theme.muted)
                NavigationLink(L.t("إنشاء حساب", "Sign up"), value: "signup").fontWeight(.semibold)
            }
            .font(.app(14))
            .padding(.top, 8)
            TermsNote(L.t("باستخدامك ديرتنا توافق على الشروط.", "By using Diratna you accept the terms."), topic: .account)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
    }
}

/// Sends a password reset link. It can be sent again after 60 seconds.
struct ForgotPasswordSheet: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var message: String?
    @State private var sent = false
    /// When the last link was sent, for the 60-second wait.
    @State private var sentAt: Date?
    @State private var sending = false

    private static let resendSeconds = 60

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
            Text(L.t("نسيت كلمة المرور؟", "Forgot password?")).font(.app(20, .bold))
            Text(L.t("اكتب بريدك الإلكتروني وسنرسل لك رابط تغيير كلمة المرور", "Enter your email and we'll send you a reset link"))
                .font(.app(14)).foregroundStyle(Theme.muted)
            AuthField(title: L.t("البريد الإلكتروني", "Email"), icon: "envelope", text: $email, keyboard: .emailAddress, ltr: true)
            if let message {
                Text(message).font(.app(13)).foregroundStyle(sent ? Theme.tealText : Theme.dangerText)
            }
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let wait = secondsLeft(at: context.date)
                Button {
                    Task { await send() }
                } label: {
                    if sending { ProgressView().tint(.white) }
                    else if wait > 0 { Text(L.t("يمكنك إعادة الإرسال بعد \(L.arabicCount(wait, one: "ثانية واحدة", two: "ثانيتين", few: "ثوانٍ", many: "ثانية"))",
                                               "You can resend in \(wait) s")).monospacedDigit() }
                    else { Text(sentAt == nil ? L.t("أرسل الرابط", "Send link") : L.t("أعد إرسال الرابط", "Send the link again")) }
                }
                .buttonStyle(PrimaryButtonStyle(enabled: !email.isEmpty && wait == 0 && !sending))
                .disabled(email.isEmpty || wait > 0 || sending)
            }
            }
            .padding(24)
        }
        // Sprint 4: the screen only scrolls when it is taller than the phone (for example with big text).
        .scrollBounceBehavior(.basedOnSize)
        .background(Theme.bg)
    }

    private func secondsLeft(at now: Date) -> Int {
        guard let sentAt else { return 0 }
        return max(0, Self.resendSeconds - Int(now.timeIntervalSince(sentAt)))
    }

    private func send() async {
        sending = true
        let result = await session.resetPassword(email: email)
        sending = false
        sent = result.sent
        message = result.message
        if result.sent { sentAt = Date() }
    }
}

// MARK: - Sign up

/// Sign-up form with live validation (F1).
struct SignupView: View {
    @Environment(SessionViewModel.self) private var session
    @State private var form = SignupForm()
    @State private var showTerms = false
    @State private var showPrivacy = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                StepIndicator(step: 1)
                Text(L.t("أنشئ حسابك", "Create your account")).font(.app(24, .bold)).multilineTextAlignment(.center).frame(maxWidth: .infinity)
                Text(L.t("انضم إلى ديرتنا وابدأ رحلتك في البحرين", "Join Diratna and start your journey across Bahrain"))
                    .font(.app(14)).foregroundStyle(Theme.muted).multilineTextAlignment(.center).frame(maxWidth: .infinity)

                UserTypePicker(selection: $form.type)
                    .onChange(of: form.type) { old, new in
                        // The new type has other questions, so start them without old answers or errors.
                        // The area stays, and between Activity Provider and Community Host so do the
                        // mobile and Instagram.
                        var fresh = AccountDetails()
                        fresh.area = form.details.area
                        if old.isOrganizer && new.isOrganizer {
                            fresh.mobile = form.details.mobile
                            fresh.instagram = form.details.instagram
                        }
                        form.details = fresh
                        form.touched.subtract(SignupForm.organizerFields)
                    }

                HStack(alignment: .top, spacing: 10) {
                    AuthField(title: L.t("الاسم الأول", "First name"), icon: "person", text: $form.firstName,
                              error: form.visibleError(.firstName), contentType: .givenName, capitalization: .words) { form.touched.insert(.firstName) }
                    AuthField(title: L.t("اسم العائلة", "Last name"), icon: "person", text: $form.lastName,
                              error: form.visibleError(.lastName), contentType: .familyName, capitalization: .words) { form.touched.insert(.lastName) }
                }
                AuthField(title: L.t("البريد الإلكتروني", "Email"), icon: "envelope", text: $form.email,
                          error: form.visibleError(.email), keyboard: .emailAddress, contentType: .emailAddress, ltr: true) { form.touched.insert(.email) }
                AccountDetailsFields(type: form.type, details: $form.details,
                                     nameError: form.visibleError(.orgName),
                                     areaError: form.visibleError(.area),
                                     focusError: form.visibleError(.focus),
                                     mobileError: form.visibleError(.mobile),
                                     instagramError: form.visibleError(.instagram),
                                     registrationError: form.visibleError(.registration),
                                     bioError: form.visibleError(.bio)) { form.touched.insert(.orgName) }
                AuthField(title: L.t("كلمة المرور", "Password"), icon: "key", text: $form.password, secure: true,
                          error: form.visibleError(.password), contentType: .newPassword, ltr: true) { form.touched.insert(.password) }

                PasswordStrengthView(form: form)

                AuthField(title: L.t("تأكيد كلمة المرور", "Confirm password"), icon: "key", text: $form.confirmPassword, secure: true,
                          error: form.visibleError(.confirm), contentType: .newPassword, ltr: true) { form.touched.insert(.confirm) }

                Toggle(isOn: $form.acceptedTerms) {
                    Text(L.t("أوافق على شروط الاستخدام وسياسة الخصوصية", "I agree to the terms of use and the privacy policy")).font(.app(13))
                }
                .onChange(of: form.acceptedTerms) { form.touched.insert(.terms) }
                HStack(spacing: 16) {
                    Button { showTerms = true } label: {
                        Label(L.t("اقرأ الشروط", "Read the terms"), systemImage: "doc.text")
                            .font(.app(13, .semibold))
                            .frame(minHeight: 44)
                    }
                    .sheet(isPresented: $showTerms) { TermsSheet(focus: form.type.isOrganizer ? .listings : .account) }
                    Button { showPrivacy = true } label: {
                        Label(L.t("اقرأ سياسة الخصوصية", "Read the privacy policy"), systemImage: "lock.shield")
                            .font(.app(13, .semibold))
                            .frame(minHeight: 44)
                    }
                    .sheet(isPresented: $showPrivacy) { PrivacySheet() }
                }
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
                SocialSignInButtons(type: form.type, details: form.details)
                    .disabled(!form.canUseSocial)
                    .opacity(form.canUseSocial ? 1 : 0.4)
                if !form.canUseSocial {
                    Text(form.acceptedTerms
                         ? L.t("املأ بيانات نشاطك أعلاه للمتابعة بـ Apple أو Google.", "Fill in your activity details above to continue with Apple or Google.")
                         : L.t("وافق على الشروط وسياسة الخصوصية أعلاه للمتابعة بـ Apple أو Google.", "Accept the terms and the privacy policy above to continue with Apple or Google."))
                        .font(.app(12)).foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center).frame(maxWidth: .infinity)
                }
                TermsNote(L.t("المتابعة بـ Apple أو Google تعني موافقتك على الشروط.", "Continuing with Apple or Google means you accept the terms."),
                          topic: .account)
            }
            .padding(24)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        // Sprint 4: the screen only scrolls when it is taller than the phone (for example with big text).
        .scrollBounceBehavior(.basedOnSize)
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

/// F1: "Check your email" after sign-up. Shows the address, opens the Mail app, checks the link,
/// resends it once a minute, and lets the person start again with another email.
struct VerifyEmailView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.openURL) private var openURL
    @State private var viewModel = VerifyEmailViewModel()
    @State private var showChangeEmail = false

    private var email: String { session.user?.email ?? "" }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                StepIndicator(step: 2)
                Image("Logo")
                    .resizable().scaledToFit()
                    .frame(width: 84)
                    .accessibilityLabel(L.t("شعار ديرتنا", "Diratna logo"))
                    .padding(.top, 6)
                envelope
                VStack(spacing: 8) {
                    Text(L.t("تحقّق من بريدك الإلكتروني", "Check your email"))
                        .font(.app(24, .bold))
                        .multilineTextAlignment(.center)
                        .accessibilityAddTraits(.isHeader)
                    Text(L.t("أرسلنا رابط التأكيد إلى", "We sent a verification link to"))
                        .font(.app(14)).foregroundStyle(Theme.muted)
                    emailChip
                    Text(L.t("اضغط على الرابط في الرسالة لتأكيد حسابك، ثم عُد إلى هنا وتابع.",
                             "Tap the link in the email to verify your account, then come back here and continue."))
                        .font(.app(14)).foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let notice = viewModel.notice {
                    VerifyNotice(notice: notice)
                        .transition(.opacity)
                }
                VStack(spacing: 12) {
                    Button(action: openMail) {
                        HStack(spacing: 8) {
                            Image(systemName: "envelope.open.fill").accessibilityHidden(true)
                            Text(L.t("فتح تطبيق البريد", "Open Mail app"))
                        }
                        .font(.app(16, .semibold))
                        .foregroundStyle(Theme.tealText)
                        .frame(maxWidth: .infinity, minHeight: 52)
                        .background(Theme.tealLight, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    Button {
                        Task { await viewModel.checkVerified(session) }
                    } label: {
                        if viewModel.isChecking {
                            ProgressView().tint(.white)
                                .accessibilityLabel(L.t("جارٍ التحقق", "Checking"))
                        } else {
                            Text(L.t("أكّدت بريدي، متابعة", "I've verified, continue"))
                        }
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(viewModel.isChecking)
                }
                resendButton
                Text(L.t("لم تجد الرسالة؟ تحقّق من مجلد الرسائل غير المرغوب فيها.", "Can't find it? Check your spam or junk folder."))
                    .font(.app(12)).foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                Divider().padding(.vertical, 2)
                Button(L.t("البريد غير صحيح؟ غيّره", "Wrong email? Change it")) { showChangeEmail = true }
                    .font(.app(14, .semibold))
                    .foregroundStyle(Theme.tealText)
                    .frame(minHeight: 44)
                HStack(spacing: 28) {
                    Button(L.t("لاحقاً", "Later")) { session.skipVerification() }
                        .foregroundStyle(Theme.muted)
                    Button(L.t("تسجيل الخروج", "Log out")) { session.logout() }
                        .foregroundStyle(Theme.muted)
                }
                .font(.app(13))
                .frame(minHeight: 44)
            }
            .padding(24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
            .animation(.easeOut(duration: 0.2), value: viewModel.notice)
        }
        // Sprint 4: the screen only scrolls when it is taller than the phone (for example with big text).
        .scrollBounceBehavior(.basedOnSize)
        .background { WavesBackground() }
        .onAppear { viewModel.start(uid: session.user?.id) }
        // VoiceOver reads each new message (sent, not verified yet, a problem) as it appears.
        .onChange(of: viewModel.notice) { _, notice in
            if let notice { AccessibilityNotification.Announcement(notice.text).post() }
        }
        .sheet(isPresented: $showChangeEmail) {
            ChangeEmailSheet(email: email, viewModel: viewModel)
        }
    }

    // MARK: Parts

    private var envelope: some View {
        ZStack(alignment: .topTrailing) {
            Image(systemName: "envelope.fill")
                .font(.system(size: 38))
                .foregroundStyle(Theme.tealText)
                .frame(width: 92, height: 92)
                .background(Theme.tealLight, in: Circle())
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 24))
                .foregroundStyle(.white, Theme.gold)
                .offset(x: 2, y: -2)
        }
        .accessibilityHidden(true)
    }

    private var emailChip: some View {
        HStack(spacing: 6) {
            Image(systemName: "at").font(.app(13, .semibold)).accessibilityHidden(true)
            Text(email).font(.app(15, .semibold)).lineLimit(1).truncationMode(.middle)
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Theme.card, in: Capsule())
        .overlay(Capsule().stroke(Theme.line, lineWidth: 1))
        .environment(\.layoutDirection, .leftToRight) // an email address always reads left to right
        .accessibilityLabel(L.t("البريد: \(email)", "Email: \(email)"))
    }

    /// "Resend email", or the seconds left before it can be sent again.
    private var resendButton: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let wait = viewModel.secondsLeft(at: context.date)
            Button {
                Task { await viewModel.resend(session) }
            } label: {
                if viewModel.isResending {
                    ProgressView()
                } else if wait > 0 {
                    Text(L.t("يمكنك إعادة الإرسال بعد \(L.arabicCount(wait, one: "ثانية واحدة", two: "ثانيتين", few: "ثوانٍ", many: "ثانية"))",
                             "You can resend in \(wait)s"))
                        .monospacedDigit()
                } else {
                    Text(L.t("لم تصلك الرسالة؟ أعد الإرسال", "Didn't get it? Resend email"))
                }
            }
            .font(.app(14, .semibold))
            .foregroundStyle(wait > 0 ? Theme.muted : Theme.tealText)
            .frame(minHeight: 44)
            .disabled(wait > 0 || viewModel.isResending)
        }
    }

    private func openMail() {
        guard let url = URL(string: "message://") else { return }
        openURL(url) { accepted in
            if !accepted {
                viewModel.notice = .warning(L.t("تعذّر فتح تطبيق البريد. يُرجى فتح تطبيق بريدك الإلكتروني بنفسك.",
                                                "Couldn't open the Mail app. Please open your email app yourself."))
            }
        }
    }
}

/// A message above the buttons: sent (teal), not verified yet (gold) or a problem (red).
private struct VerifyNotice: View {
    let notice: VerifyEmailViewModel.Notice

    private var style: (icon: String, text: String, color: Color, fill: Color) {
        switch notice {
        case .info(let text): ("checkmark.circle.fill", text, Theme.tealText, Theme.teal)
        case .warning(let text): ("hourglass", text, Theme.goldText, Theme.gold)
        case .problem(let text): ("exclamationmark.triangle.fill", text, Theme.dangerText, Theme.danger)
        }
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: style.icon).accessibilityHidden(true)
            Text(style.text).fixedSize(horizontal: false, vertical: true)
        }
        .font(.app(13, .semibold))
        .foregroundStyle(style.color)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(style.fill.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// "Wrong email?": removes the new, unverified account after checking the password, so the person
/// can sign up again with the right email. Logging out instead keeps the account.
private struct ChangeEmailSheet: View {
    let email: String
    let viewModel: VerifyEmailViewModel

    @Environment(SessionViewModel.self) private var session
    @Environment(\.dismiss) private var dismiss
    @State private var password = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(L.t("لاستخدام بريد آخر، يُحذف هذا الحساب غير المؤكَّد (\(email))، ثم يمكنك إنشاء حساب جديد بالبريد الصحيح.",
                             "To use a different email, this unverified account (\(email)) is removed. You can then sign up again with the right email."))
                        .font(.app(14))
                }
                Section {
                    SecureField(L.t("كلمة المرور", "Password"), text: $password)
                        .textContentType(.password)
                        .submitLabel(.done)
                } header: {
                    Text(L.t("أكّد بكلمة المرور", "Confirm with your password"))
                } footer: {
                    if let problem = viewModel.changeEmailProblem {
                        Text(problem).foregroundStyle(Theme.dangerText)
                    }
                }
                Section {
                    Button(role: .destructive) {
                        Task { await remove() }
                    } label: {
                        if viewModel.isChangingEmail {
                            ProgressView().frame(maxWidth: .infinity)
                        } else {
                            Text(L.t("حذف الحساب والتسجيل من جديد", "Remove and sign up again")).frame(maxWidth: .infinity)
                        }
                    }
                    .frame(minHeight: 44)
                    .disabled(password.isEmpty || viewModel.isChangingEmail)
                }
                Section {
                    Button(L.t("تسجيل الخروج فقط", "Just log out")) { session.logout() }
                        .frame(minHeight: 44)
                        .disabled(viewModel.isChangingEmail)
                } footer: {
                    Text(L.t("تسجيل الخروج يُبقي الحساب، ويمكنك تأكيده لاحقاً.", "Logging out keeps the account; you can verify it later."))
                }
            }
            .font(.app(15))
            .navigationTitle(L.t("تغيير البريد", "Change email"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L.t("إلغاء", "Cancel")) { dismiss() }.disabled(viewModel.isChangingEmail)
                }
            }
        }
        .appLayoutDirection()
        .interactiveDismissDisabled(viewModel.isChangingEmail)
        .onAppear { viewModel.changeEmailProblem = nil }
        .onChange(of: viewModel.changeEmailProblem) { _, problem in
            if let problem { AccessibilityNotification.Announcement(problem).post() }
        }
    }

    /// On success the session signs out and the app goes back to the start, which closes this sheet.
    private func remove() async {
        _ = await viewModel.changeEmail(session, password: password)
    }
}

// MARK: - Interests (onboarding)

/// The user picks the categories they like, on photo cards.
struct InterestsView: View {
    @Environment(SessionViewModel.self) private var session
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var selected: Set<ItemCategory> = []
    @State private var saving = false

    /// Two columns, or one when the text is very large.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 12), count: textSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                StepIndicator(step: 3)
                Text(L.t("مرحباً \(session.user?.firstName ?? "")! ماذا تحب؟", "Hi \(session.user?.firstName ?? "")! What do you enjoy?"))
                    .font(.app(24, .bold)).multilineTextAlignment(.center)
                Text(L.t("اختر شيئاً واحداً أو أكثر لنقترح عليك أشياء تناسبك", "Choose one or more so we can suggest things for you"))
                    .font(.app(14)).foregroundStyle(Theme.muted).multilineTextAlignment(.center)
                    .padding(.bottom, 6)
                card(.events, height: 150)
                LazyVGrid(columns: columns, spacing: 12) {
                    ForEach(ItemCategory.allCases.filter { $0 != .events }) { card($0, height: 170) }
                }
            }
            .padding(20)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        // Sprint 4: the screen only scrolls when it is taller than the phone (for example with big text).
        .scrollBounceBehavior(.basedOnSize)
        .background { WavesBackground() }
        .safeAreaInset(edge: .bottom) { startBar }
        .sensoryFeedback(.selection, trigger: selected)
    }

    private func card(_ category: ItemCategory, height: CGFloat) -> some View {
        InterestCard(category: category, isOn: selected.contains(category), height: height) {
            withAnimation(.snappy) {
                if selected.contains(category) { selected.remove(category) } else { selected.insert(category) }
            }
        }
    }

    /// Stays on screen, so the button is never hidden under the cards.
    private var startBar: some View {
        VStack(spacing: 6) {
            if let error = session.errorMessage {
                Text(error).font(.app(12)).foregroundStyle(Theme.dangerText).multilineTextAlignment(.center)
            }
            Button {
                Task {
                    saving = true
                    await session.saveInterests(ItemCategory.allCases.filter(selected.contains).map(\.rawValue))
                    saving = false
                }
            } label: {
                if saving {
                    ProgressView().tint(.white)
                } else {
                    Text(selected.isEmpty ? L.t("اختر قسماً واحداً على الأقل", "Choose at least one")
                                          : L.t("لنبدأ (\(selected.count))", "Let's go (\(selected.count))"))
                }
            }
            .buttonStyle(PrimaryButtonStyle(enabled: !selected.isEmpty))
            .disabled(selected.isEmpty || saving)
        }
        .padding(.horizontal, 20).padding(.vertical, 10)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
}

/// A category photo that can be switched on and off.
struct InterestCard: View {
    let category: ItemCategory
    let isOn: Bool
    let height: CGFloat
    let action: () -> Void

    private let shape = RoundedRectangle(cornerRadius: 24, style: .continuous)

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Image(systemName: category.icon)
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(category.tint)
                        .frame(width: 40, height: 40)
                        .background(category.color, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    Spacer()
                    Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 26))
                        .foregroundStyle(.white, isOn ? Theme.teal : .white)
                        .shadow(color: .black.opacity(0.4), radius: 3)
                }
                Spacer(minLength: 10)
                Text(category.title).font(.app(18, .bold)).minimumScaleFactor(0.8)
                Text(category.subtitle).font(.app(11, .medium)).opacity(0.95).lineLimit(3)
            }
            .multilineTextAlignment(.leading)
            .foregroundStyle(.white)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
            .background {
                Color.clear
                    .overlay { Image(category.photo).resizable().scaledToFill() }
                    .overlay {
                        // Dark enough at the bottom for white text on any photo.
                        LinearGradient(colors: [.black.opacity(0.05), category.color.opacity(0.45), .black.opacity(0.85)],
                                       startPoint: .top, endPoint: .bottom)
                    }
                    .clipped()
            }
            .clipShape(shape)
            .overlay { shape.strokeBorder(isOn ? Theme.teal : .clear, lineWidth: 4) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(category.title)
        .accessibilityHint(category.subtitle)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }
}
