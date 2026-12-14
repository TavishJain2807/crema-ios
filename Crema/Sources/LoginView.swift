import SwiftUI

struct LoginView: View {
    @EnvironmentObject private var store: CremaStore
    @ObservedObject private var settings = AppSettings.shared

    @State private var isRegister = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var isBusy = false
    @State private var errorMessage = ""
    @State private var noticeMessage = ""
    @State private var googleAvailable = false
    @State private var showServerSheet = false

    private let oauthCoordinator = GoogleOAuthCoordinator()

    var body: some View {
        ZStack {
            CremaTheme.cream.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    storyHeroCard

                    CremaCard(padding: 20) {
                        VStack(alignment: .leading, spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(isRegister ? "Join the journal" : "Welcome back")
                                    .font(.system(size: 26, weight: .medium, design: .serif))
                                    .foregroundStyle(CremaTheme.ink)
                                Text(isRegister ? "Create your account to track every cup." : "Sign in to your coffee log.")
                                    .font(.subheadline)
                                    .foregroundStyle(CremaTheme.muted)
                            }

                            HStack(spacing: 24) {
                                authTabButton("Sign in", active: !isRegister) {
                                    withAnimation(.easeInOut(duration: 0.18)) { isRegister = false }
                                }
                                authTabButton("Request account", active: isRegister) {
                                    withAnimation(.easeInOut(duration: 0.18)) { isRegister = true }
                                }
                                Spacer()
                            }
                            .overlay(alignment: .bottom) {
                                Rectangle().fill(CremaTheme.line).frame(height: 1)
                            }

                            if !noticeMessage.isEmpty {
                                Text(noticeMessage)
                                    .font(.subheadline)
                                    .foregroundStyle(CremaTheme.olive)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(CremaTheme.oliveWash)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            if !errorMessage.isEmpty {
                                Text(errorMessage)
                                    .font(.subheadline)
                                    .foregroundStyle(.red)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(Color.red.opacity(0.08))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            if isRegister {
                                labeledField("NAME") {
                                    TextField("Your name", text: $name)
                                        .textContentType(.name)
                                }
                            }

                            labeledField("EMAIL") {
                                TextField("you@example.com", text: $email)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .keyboardType(.emailAddress)
                                    .textContentType(.emailAddress)
                            }

                            labeledField("PASSWORD") {
                                SecureField(isRegister ? "At least 8 characters" : "Password", text: $password)
                                    .textContentType(isRegister ? .newPassword : .password)
                            }

                            Button {
                                Task { await submit() }
                            } label: {
                                HStack {
                                    if isBusy { ProgressView().tint(.white) }
                                    Text(isRegister ? "Request account" : "Sign in")
                                        .fontWeight(.semibold)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(CremaTheme.copper)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .disabled(isBusy)

                            if googleAvailable && !isRegister {
                                HStack(spacing: 12) {
                                    Rectangle().fill(CremaTheme.line).frame(height: 1)
                                    Text("OR")
                                        .font(.caption2.weight(.semibold))
                                        .tracking(1)
                                        .foregroundStyle(CremaTheme.muted)
                                    Rectangle().fill(CremaTheme.line).frame(height: 1)
                                }

                                Button {
                                    Task { await signInWithGoogle() }
                                } label: {
                                    HStack(spacing: 8) {
                                        Image(systemName: "g.circle.fill")
                                            .font(.title3)
                                        Text("Continue with Google")
                                            .fontWeight(.medium)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(CremaTheme.cream)
                                    .foregroundStyle(CremaTheme.ink)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(CremaTheme.line, lineWidth: 1)
                                    )
                                }
                                .disabled(isBusy)
                            }
                        }
                    }

                    Button {
                        showServerSheet = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "server.rack")
                            Text("Server: \(settings.baseURL.host ?? settings.baseURL.absoluteString)")
                        }
                        .font(.caption)
                        .foregroundStyle(CremaTheme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 32)
            }
        }
        .task {
            googleAvailable = await CremaAPIClient.shared.googleEnabled()
        }
        .sheet(isPresented: $showServerSheet) {
            ServerConfigSheet()
        }
    }

    private var storyHeroCard: some View {
        ZStack(alignment: .topTrailing) {
            EspressoRippleRings()
                .offset(x: 90, y: -90)

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.title2)
                        .foregroundStyle(CremaTheme.heroClay)
                    Text("Crema")
                        .font(.system(size: 26, weight: .semibold, design: .serif))
                        .foregroundStyle(CremaTheme.espressoText)
                }

                (Text("A quiet place for ")
                    + Text("every shot").italic().foregroundColor(CremaTheme.heroClay)
                    + Text(" worth remembering."))
                    .font(.system(size: 28, weight: .regular, design: .serif))
                    .foregroundStyle(CremaTheme.espressoText)

                VStack(alignment: .leading, spacing: 6) {
                    storyBullet("Dose, yield, grind & live dial-in coaching")
                    storyBullet("Bean cellar with remaining shots & roast age")
                    storyBullet("Home Assistant & instant NFC tag shortcuts")
                }
                .padding(.top, 4)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(CremaTheme.espressoHero)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private func storyBullet(_ text: String) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(CremaTheme.heroClay)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.caption)
                .foregroundStyle(CremaTheme.espressoText.opacity(0.78))
        }
    }

    private func authTabButton(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            errorMessage = ""
            noticeMessage = ""
            action()
        } label: {
            VStack(spacing: 10) {
                Text(title)
                    .font(.subheadline.weight(active ? .semibold : .regular))
                    .foregroundStyle(active ? CremaTheme.ink : CremaTheme.muted)
                Rectangle()
                    .fill(active ? CremaTheme.copper : .clear)
                    .frame(height: 2)
            }
        }
    }

    private func labeledField<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 11, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(CremaTheme.muted)
            content()
                .padding(12)
                .background(CremaTheme.cream)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(CremaTheme.line, lineWidth: 1)
                )
        }
    }

    private func submit() async {
        errorMessage = ""
        noticeMessage = ""
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, !password.isEmpty else {
            errorMessage = "Enter your email and password."
            return
        }
        isBusy = true
        defer { isBusy = false }

        do {
            if isRegister {
                let res = try await CremaAPIClient.shared.register(
                    name: name.trimmingCharacters(in: .whitespacesAndNewlines),
                    email: trimmedEmail,
                    password: password
                )
                if res.pending == true {
                    isRegister = false
                    noticeMessage = res.message ?? "Request sent — sign in once approved."
                    return
                }
                if let u = res.user {
                    await store.finishAuth(with: u)
                    store.showToast("Welcome to Crema")
                }
            } else {
                let res = try await CremaAPIClient.shared.login(email: trimmedEmail, password: password)
                if let u = res.user {
                    await store.finishAuth(with: u)
                    store.showToast("Welcome back")
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func signInWithGoogle() async {
        guard let url = CremaAPIClient.shared.googleStartURL() else { return }
        errorMessage = ""
        isBusy = true
        defer { isBusy = false }

        do {
            let code = try await oauthCoordinator.signIn(startURL: url)
            let res = try await CremaAPIClient.shared.exchangeGoogleCode(code)
            if let u = res.user {
                await store.finishAuth(with: u)
                store.showToast("Signed in with Google")
            }
        } catch {
            let nsErr = error as NSError
            if nsErr.domain == "com.apple.AuthenticationServices.WebAuthenticationSession" && nsErr.code == 1 {
                return
            }
            errorMessage = error.localizedDescription
        }
    }
}

struct ServerConfigSheet: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var settings = AppSettings.shared
    @EnvironmentObject private var store: CremaStore

    var body: some View {
        NavigationStack {
            Form {
                Section("Connection") {
                    Picker("Server", selection: $settings.serverModeRaw) {
                        ForEach(ServerMode.allCases) { mode in
                            Text(mode.label).tag(mode.rawValue)
                        }
                    }
                    if settings.serverMode == .custom {
                        TextField("https://coffee.tavishj.site", text: $settings.customServerURL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                    }
                }
                Section {
                    Text("Current endpoint: \(settings.baseURL.absoluteString)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Server")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        Task { await store.checkForUpdate() }
                        dismiss()
                    }
                }
            }
        }
    }
}
