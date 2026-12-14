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
                VStack(alignment: .leading, spacing: 22) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            Image(systemName: "cup.and.saucer.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(CremaTheme.copper)
                            Text("Crema")
                                .font(.system(size: 36, weight: .semibold, design: .serif))
                                .foregroundStyle(CremaTheme.ink)
                        }
                        Text("A quiet place to keep track of every shot, bag of beans, and cup worth remembering.")
                            .font(.subheadline)
                            .foregroundStyle(CremaTheme.muted)
                    }
                    .padding(.top, 20)

                    Picker("", selection: $isRegister) {
                        Text("Sign in").tag(false)
                        Text("Create account").tag(true)
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: isRegister) { _ in
                        errorMessage = ""
                        noticeMessage = ""
                    }

                    CremaCard(padding: 18) {
                        VStack(alignment: .leading, spacing: 14) {
                            if !noticeMessage.isEmpty {
                                Text(noticeMessage)
                                    .font(.subheadline)
                                    .foregroundStyle(CremaTheme.okGreen)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(CremaTheme.okGreen.opacity(0.1))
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
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Name")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(CremaTheme.muted)
                                    TextField("Your name", text: $name)
                                        .textContentType(.name)
                                        .padding(12)
                                        .background(CremaTheme.cream)
                                        .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Email")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(CremaTheme.muted)
                                TextField("you@example.com", text: $email)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                                    .keyboardType(.emailAddress)
                                    .textContentType(.emailAddress)
                                    .padding(12)
                                    .background(CremaTheme.cream)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Password")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(CremaTheme.muted)
                                SecureField(isRegister ? "At least 8 characters" : "Password", text: $password)
                                    .textContentType(isRegister ? .newPassword : .password)
                                    .padding(12)
                                    .background(CremaTheme.cream)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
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
                                .padding(.vertical, 13)
                                .background(CremaTheme.copper)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                            }
                            .disabled(isBusy)

                            if googleAvailable && !isRegister {
                                HStack {
                                    Rectangle().fill(CremaTheme.line).frame(height: 1)
                                    Text("or").font(.caption).foregroundStyle(CremaTheme.muted)
                                    Rectangle().fill(CremaTheme.line).frame(height: 1)
                                }
                                .padding(.vertical, 2)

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
                                    .padding(.vertical, 12)
                                    .background(CremaTheme.creamDeep)
                                    .foregroundStyle(CremaTheme.ink)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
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
                .padding(.horizontal, 20)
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
