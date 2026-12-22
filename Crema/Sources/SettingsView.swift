import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: CremaStore
    @ObservedObject private var settings = AppSettings.shared

    // Profile & defaults
    @State private var nameText = ""
    @State private var prefMachine = ""
    @State private var prefGrinder = ""
    @State private var prefBasket = ""
    @State private var prefDose = ""
    @State private var prefYield = ""
    @State private var prefTemp = ""
    @State private var prefMilkType = ""
    @State private var prefMilkVolume = ""
    @State private var prefStyle = ""

    // Home Assistant read-only token
    @State private var readTokenStatus: ReadTokenStatus?
    @State private var revealedReadToken: String?

    // NFC automation link builder
    @State private var nfcCafeMode = false
    @State private var nfcMethod = ""
    @State private var nfcBeanId: Int? = nil
    @State private var nfcAutoTimer = false

    // Admin
    @State private var adminReg: AdminRegistrationResponse?

    // Sheets & confirmations
    @State private var showNFCWriter = false
    @State private var showRecap = false
    @State private var showRatioCalc = false
    @State private var showPasswordSheet = false
    @State private var showServerSheet = false
    @State private var confirmSignOut = false

    var body: some View {
        NavigationStack {
            ZStack {
                CremaTheme.cream.ignoresSafeArea()

                Form {
                    profileSection
                    nfcSection
                    toolsSection
                    defaultsSection
                    homeAssistantSection
                    appUpdatesSection
                    if store.user?.admin == true {
                        homelabBarSection
                        adminSection
                    }
                    accountSection
                }
                .scrollContentBackground(.hidden)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Settings")
                        .font(.system(size: 19, weight: .semibold, design: .serif))
                        .foregroundStyle(CremaTheme.ink)
                }
            }
            .task {
                loadUserFields()
                await loadExtras()
            }
            .sheet(isPresented: $showNFCWriter) {
                NFCWriterSheet()
            }
            .sheet(isPresented: $showRecap) {
                MonthRecapSheet()
            }
            .sheet(isPresented: $showRatioCalc) {
                RatioCalculatorSheet()
            }
            .sheet(isPresented: $showPasswordSheet) {
                ChangePasswordSheet()
            }
            .sheet(isPresented: $showServerSheet) {
                ServerConfigSheet()
            }
            .alert("Sign out?", isPresented: $confirmSignOut) {
                Button("Cancel", role: .cancel) {}
                Button("Sign out", role: .destructive) {
                    Task { await store.signOut() }
                }
            } message: {
                Text("Your shots and beans stay synced on your home server.")
            }
        }
    }

    private var profileSection: some View {
        Section("Profile") {
            TextField("Display name", text: $nameText)
            if let email = store.user?.email {
                HStack {
                    Text("Email")
                    Spacer()
                    Text(email).foregroundStyle(.secondary)
                }
            }
            Button("Save name") {
                Task {
                    do {
                        _ = try await CremaAPIClient.shared.updateName(nameText)
                        await store.refreshSilently()
                        store.showToast("Profile updated")
                    } catch {
                        store.showToast(error.localizedDescription, isError: true)
                    }
                }
            }
            .foregroundStyle(CremaTheme.copper)
        }
    }

    private var nfcSection: some View {
        Section {
            Button {
                showNFCWriter = true
            } label: {
                Label("Program NFC Sticker (Write In-App)", systemImage: "wave.3.right.circle.fill")
                    .fontWeight(.semibold)
            }
            .foregroundStyle(CremaTheme.copper)

            VStack(alignment: .leading, spacing: 4) {
                Text("Quick Shortcut URL")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(nfcNativeURL)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
            }

            Button {
                UIPasteboard.general.string = nfcNativeURL
                store.hapticSuccess()
                store.showToast("Copied \(nfcNativeURL)")
            } label: {
                Label("Copy crema:// Shortcut URL", systemImage: "doc.on.doc")
            }

            Button {
                if let url = URL(string: "shortcuts://") {
                    UIApplication.shared.open(url)
                }
            } label: {
                Label("Open Apple Shortcuts", systemImage: "bolt.horizontal.circle")
            }
        } header: {
            Text("NFC Tag Writer & Automation")
        } footer: {
            Text("Program blank NTAG tags directly inside Crema (requires paid Apple Developer CoreNFC entitlement) or copy crema://log into Apple Shortcuts → Automation → NFC for free Apple ID profiles.")
        }
    }

    private var toolsSection: some View {
        Section("Tools") {
            Button {
                showRecap = true
            } label: {
                Label("Month in Review (Share Card)", systemImage: "sparkles.rectangle.stack")
            }
            .foregroundStyle(CremaTheme.copper)

            Button {
                showRatioCalc = true
            } label: {
                Label("Brew Ratio Calculator", systemImage: "slider.horizontal.below.square.filled.and.square")
            }
            .foregroundStyle(CremaTheme.ink)
        }
    }

    private var defaultsSection: some View {
        Section("Recipe & Gear Defaults") {
            TextField("Machine", text: $prefMachine)
            TextField("Grinder", text: $prefGrinder)
            TextField("Basket", text: $prefBasket)
            TextField("Default dose (g)", text: $prefDose).keyboardType(.decimalPad)
            TextField("Default yield (g)", text: $prefYield).keyboardType(.decimalPad)
            TextField("Default temperature (°C)", text: $prefTemp).keyboardType(.decimalPad)
            Picker("Default milk", selection: $prefMilkType) {
                ForEach(CremaDomain.milkTypes, id: \.self) { m in
                    Text(m.isEmpty ? "Not specified" : m).tag(m)
                }
            }
            TextField("Default milk volume (ml)", text: $prefMilkVolume).keyboardType(.decimalPad)
            Picker("Espresso style", selection: $prefStyle) {
                Text("None").tag("")
                ForEach(CremaDomain.espressoStyles) { st in
                    Text("\(st.label) (\(Int(st.dose))→\(Int(st.yield))g · \(Int(st.time))s)").tag(st.id)
                }
            }
            Button("Save defaults") {
                Task { await savePreferences() }
            }
            .foregroundStyle(CremaTheme.copper)
        }
    }

    private var homeAssistantSection: some View {
        Section {
            if let revealedReadToken {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Copy now — shown only once")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(CremaTheme.warnAmber)
                    Text(revealedReadToken)
                        .font(.system(.caption, design: .monospaced))
                        .textSelection(.enabled)
                    Button("Copy read token") {
                        UIPasteboard.general.string = revealedReadToken
                        store.showToast("Token copied")
                    }
                    .foregroundStyle(CremaTheme.copper)
                }
            } else if let status = readTokenStatus {
                HStack {
                    Text("Read-only token")
                    Spacer()
                    Text(status.active ? "Active" : "Not created")
                        .foregroundStyle(status.active ? CremaTheme.okGreen : .secondary)
                }
            }

            Button(readTokenStatus?.active == true ? "Replace HA token" : "Create HA read token") {
                Task {
                    do {
                        let tok = try await CremaAPIClient.shared.issueReadToken()
                        self.revealedReadToken = tok
                        self.readTokenStatus = try? await CremaAPIClient.shared.fetchReadTokenStatus()
                        store.showToast("Read token generated")
                    } catch {
                        store.showToast(error.localizedDescription, isError: true)
                    }
                }
            }
            .foregroundStyle(CremaTheme.copper)

            if readTokenStatus?.active == true {
                Button("Revoke HA token", role: .destructive) {
                    Task {
                        self.readTokenStatus = try? await CremaAPIClient.shared.revokeReadToken()
                        self.revealedReadToken = nil
                        store.showToast("Read token revoked")
                    }
                }
            }
        } header: {
            Text("Home Assistant (HACS)")
        } footer: {
            Text("Exposes read-only shot stats at /api/stats for Crema for Home Assistant.")
        }
    }

    private var appUpdatesSection: some View {
        Section("App & Updates (AltStore / SideStore)") {
            HStack {
                Text("Installed")
                Spacer()
                Text("v\(AppVersion.currentString) (\(AppVersion.currentBuild))")
                    .foregroundStyle(.secondary)
            }
            if let ios = store.latestRelease?.ios {
                HStack {
                    Text("Latest on server")
                    Spacer()
                    Text("v\(ios.version) (\(ios.build))")
                        .foregroundStyle(store.hasNewerRelease ? CremaTheme.copper : .secondary)
                }
            }
            Button {
                if let urlStr = store.latestRelease?.altstoreAddUrl, let url = URL(string: urlStr),
                   UIApplication.shared.canOpenURL(url) {
                    UIApplication.shared.open(url)
                } else if let urlStr = store.latestRelease?.sidestoreAddUrl, let url = URL(string: urlStr),
                          UIApplication.shared.canOpenURL(url) {
                    UIApplication.shared.open(url)
                } else if let src = store.latestRelease?.altstoreSourceUrl {
                    UIPasteboard.general.string = src
                    store.showToast("Copied source URL")
                }
            } label: {
                Label("Add / Update in AltStore", systemImage: "square.and.arrow.down")
            }
            .foregroundStyle(CremaTheme.copper)

            Button {
                if let urlStr = store.latestRelease?.sidestoreAddUrl, let url = URL(string: urlStr),
                   UIApplication.shared.canOpenURL(url) {
                    UIApplication.shared.open(url)
                } else if let src = store.latestRelease?.altstoreSourceUrl {
                    UIPasteboard.general.string = src
                    store.showToast("Copied SideStore source URL")
                }
            } label: {
                Label("Open in SideStore", systemImage: "arrow.triangle.2.circlepath")
            }

            Button("Check for update") {
                Task {
                    await store.checkForUpdate()
                    store.showToast(store.hasNewerRelease ? "Update available!" : "You're on the latest build")
                }
            }
        }
    }

    private var homelabBarSection: some View {
        Section("Homelab Bar") {
            NavigationLink {
                CoffeeBarView()
            } label: {
                Label("Coffee Bar & Guest PIN", systemImage: "cup.and.saucer")
                    .foregroundStyle(CremaTheme.ink)
            }
            if let barURL = URL(string: "https://homebar.tavishj.site") {
                Link(destination: barURL) {
                    Label("Open live bar (homebar.tavishj.site)", systemImage: "safari")
                }
                .foregroundStyle(CremaTheme.copper)
            }
        }
    }

    private var adminSection: some View {
        Section("Admin Approval Queue") {
            if let adminReg {
                Toggle("Require approval for sign-ups", isOn: Binding(
                    get: { adminReg.registrationApproval },
                    set: { next in
                        Task {
                            try? await CremaAPIClient.shared.setRegistrationApproval(next)
                            self.adminReg = try? await CremaAPIClient.shared.fetchAdminRegistration()
                        }
                    }
                ))
                .tint(CremaTheme.copper)

                if adminReg.pending.isEmpty {
                    Text("No requests waiting")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(adminReg.pending) { req in
                        HStack {
                            VStack(alignment: .leading) {
                                Text(req.name).font(.subheadline.weight(.medium))
                                Text(req.email).font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Approve") {
                                Task {
                                    try? await CremaAPIClient.shared.handlePendingUser(id: req.id, approve: true)
                                    self.adminReg = try? await CremaAPIClient.shared.fetchAdminRegistration()
                                    store.showToast("Approved \(req.name)")
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(CremaTheme.copper)
                            Button("Decline", role: .destructive) {
                                Task {
                                    try? await CremaAPIClient.shared.handlePendingUser(id: req.id, approve: false)
                                    self.adminReg = try? await CremaAPIClient.shared.fetchAdminRegistration()
                                }
                            }
                            .buttonStyle(.bordered)
                        }
                    }
                }
            }
        }
    }

    private var accountSection: some View {
        Section("Account & Server") {
            Button {
                showServerSheet = true
            } label: {
                HStack {
                    Text("Server")
                    Spacer()
                    Text(settings.baseURL.host ?? settings.baseURL.absoluteString)
                        .foregroundStyle(.secondary)
                }
            }
            .foregroundStyle(CremaTheme.ink)

            Button("Change password") {
                showPasswordSheet = true
            }
            .foregroundStyle(CremaTheme.ink)

            Button("Sign out", role: .destructive) {
                confirmSignOut = true
            }
        }
    }

    private var nfcNativeURL: String {
        if nfcCafeMode {
            return "crema://cafe"
        }
        var parts: [String] = []
        if !nfcMethod.isEmpty, let enc = nfcMethod.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            parts.append("method=\(enc)")
        }
        if let bid = nfcBeanId {
            parts.append("bean=\(bid)")
        }
        if nfcAutoTimer {
            parts.append("timer=1")
        }
        return "crema://log" + (parts.isEmpty ? "" : "?" + parts.joined(separator: "&"))
    }

    private func loadUserFields() {
        guard let u = store.user else { return }
        nameText = u.name
        let p = u.preferences
        prefMachine = p?.machine ?? ""
        prefGrinder = p?.grinder ?? ""
        prefBasket = p?.basket ?? ""
        prefDose = p?.doseG.map { "\($0)" } ?? ""
        prefYield = p?.yieldG.map { "\($0)" } ?? ""
        prefTemp = p?.tempC.map { "\($0)" } ?? ""
        prefMilkType = p?.milkType ?? ""
        prefMilkVolume = p?.milkVolumeMl.map {
            $0.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int($0))" : String(format: "%.1f", $0)
        } ?? ""
        prefStyle = p?.espressoStyle ?? ""
    }

    private func parsePrefDecimal(_ raw: String) -> Double? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Double(trimmed.replacingOccurrences(of: ",", with: "."))
    }

    private func loadExtras() async {
        readTokenStatus = try? await CremaAPIClient.shared.fetchReadTokenStatus()
        if store.user?.admin == true {
            adminReg = try? await CremaAPIClient.shared.fetchAdminRegistration()
        }
    }

    private func savePreferences() async {
        let payload: [String: Any] = [
            "machine": prefMachine,
            "grinder": prefGrinder,
            "basket": prefBasket,
            "dose_g": parsePrefDecimal(prefDose) ?? NSNull(),
            "yield_g": parsePrefDecimal(prefYield) ?? NSNull(),
            "temp_c": parsePrefDecimal(prefTemp) ?? NSNull(),
            "milk_type": prefMilkType,
            "milk_volume_ml": parsePrefDecimal(prefMilkVolume) ?? NSNull(),
            "espresso_style": prefStyle,
        ]
        do {
            _ = try await CremaAPIClient.shared.updatePreferences(payload)
            await store.refreshSilently()
            store.showToast("Defaults saved")
        } catch {
            store.showToast(error.localizedDescription, isError: true)
        }
    }
}

struct RatioCalculatorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var doseText = "18"
    @State private var ratioText = "2.0"

    private var yieldResult: Double? {
        guard let d = Double(doseText.replacingOccurrences(of: ",", with: ".")),
              let r = Double(ratioText.replacingOccurrences(of: ",", with: ".")),
              d > 0, r > 0 else { return nil }
        return d * r
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Inputs") {
                    TextField("Dose (g)", text: $doseText).keyboardType(.decimalPad)
                    TextField("Target ratio (1 : X)", text: $ratioText).keyboardType(.decimalPad)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(["1.5", "2.0", "2.5", "3.0", "15.0", "16.0"], id: \.self) { preset in
                                Button("1:\(preset)") { ratioText = preset }
                                    .buttonStyle(.bordered)
                                    .tint(CremaTheme.copper)
                            }
                        }
                    }
                }
                Section("Target yield") {
                    Text(yieldResult.map { String(format: "%.1f g", $0) } ?? "—")
                        .font(.system(size: 32, weight: .semibold, design: .serif))
                        .foregroundStyle(CremaTheme.copper)
                }
            }
            .navigationTitle("Ratio Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

struct ChangePasswordSheet: View {
    @EnvironmentObject private var store: CremaStore
    @Environment(\.dismiss) private var dismiss

    @State private var currentPw = ""
    @State private var newPw = ""
    @State private var confirmPw = ""
    @State private var errorMsg = ""
    @State private var isBusy = false

    var body: some View {
        NavigationStack {
            Form {
                if !errorMsg.isEmpty {
                    Text(errorMsg).foregroundStyle(.red)
                }
                SecureField("Current password", text: $currentPw)
                SecureField("New password (min 8 chars)", text: $newPw)
                SecureField("Confirm new password", text: $confirmPw)
            }
            .navigationTitle("Change Password")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Update") {
                        Task { await submit() }
                    }
                    .disabled(isBusy)
                }
            }
        }
    }

    private func submit() async {
        guard newPw.count >= 8 else {
            errorMsg = "Password must be at least 8 characters."
            return
        }
        guard newPw == confirmPw else {
            errorMsg = "Passwords do not match."
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            _ = try await CremaAPIClient.shared.updatePassword(current: currentPw, next: newPw)
            store.showToast("Password updated")
            dismiss()
        } catch {
            errorMsg = error.localizedDescription
        }
    }
}
