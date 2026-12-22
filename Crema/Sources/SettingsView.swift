import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var store: CremaStore
    @ObservedObject private var settings = AppSettings.shared
    @AppStorage("crema.appearance") private var appearanceMode = "system"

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

                ScrollView {
                    VStack(spacing: 16) {
                        profileHeroCard
                        appearanceCard
                        if store.user?.admin == true {
                            homelabBarCard
                        }
                        defaultsCard
                        toolsAndNfcCard
                        homeAssistantCard
                        if store.user?.admin == true {
                            adminCard
                        }
                        appUpdatesCard
                        accountCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Settings")
                        .font(.system(size: 19, weight: .semibold, design: .serif))
                        .foregroundStyle(CremaTheme.ink)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        Task {
                            await store.refreshSilently()
                            await loadExtras()
                            store.showToast("Synced")
                        }
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundStyle(CremaTheme.copper)
                    }
                    .accessibilityLabel("Sync settings")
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

    private var profileHeroCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                let initial = String((store.user?.name.first ?? "T")).uppercased()
                ZStack {
                    Circle()
                        .fill(CremaTheme.heroClay.opacity(0.28))
                        .frame(width: 52, height: 52)
                    Text(initial)
                        .font(.system(size: 22, weight: .semibold, design: .serif))
                        .foregroundStyle(CremaTheme.espressoText)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(store.user?.name ?? "Barista")
                            .font(.system(size: 22, weight: .semibold, design: .serif))
                            .foregroundStyle(CremaTheme.espressoText)
                        if store.user?.admin == true {
                            Text("ADMIN")
                                .font(.system(size: 9, weight: .bold))
                                .tracking(1.1)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(CremaTheme.heroClay.opacity(0.32))
                                .foregroundStyle(CremaTheme.espressoText)
                                .clipShape(Capsule())
                        }
                    }
                    if let email = store.user?.email {
                        Text(email)
                            .font(.caption)
                            .foregroundStyle(CremaTheme.espressoText.opacity(0.7))
                    }
                }
                Spacer()
            }

            HStack(spacing: 10) {
                TextField("Display name", text: $nameText)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(CremaTheme.espressoText.opacity(0.12))
                    .foregroundStyle(CremaTheme.espressoText)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                Button("Save") {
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
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(CremaTheme.heroClay)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .topTrailing) {
            EspressoRippleRings()
                .offset(x: 95, y: -95)
        }
        .background(CremaTheme.espressoHero)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.14), radius: 14, x: 0, y: 6)
    }

    private var appearanceCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                cardHeader("THEME", title: "Appearance")

                Picker("Appearance", selection: $appearanceMode) {
                    Label("System", systemImage: "circle.lefthalf.filled").tag("system")
                    Label("Light", systemImage: "sun.max.fill").tag("light")
                    Label("Dark", systemImage: "moon.fill").tag("dark")
                }
                .pickerStyle(.segmented)
            }
        }
    }

    private var homelabBarCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    cardHeader("ADMIN", title: "Homelab Bar")
                    Spacer()
                    CremaPill(text: "homebar.tavishj.site", style: .clay)
                }

                Text("Manage your guest espresso menu, Guest PIN, available milks, and active drink queue.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                NavigationLink {
                    CoffeeBarView()
                } label: {
                    HStack {
                        Label("Open Homelab Bar Settings", systemImage: "cup.and.saucer.fill")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.weight(.semibold))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(CremaTheme.copper)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }

                if let barURL = URL(string: "https://homebar.tavishj.site") {
                    Link(destination: barURL) {
                        Label("Open live bar in Safari", systemImage: "safari")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(CremaTheme.copper)
                    }
                }
            }
        }
    }

    private var defaultsCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                cardHeader("BREWING", title: "Recipe & Gear Defaults")

                HStack(spacing: 10) {
                    styledField("MACHINE", text: $prefMachine)
                    styledField("GRINDER", text: $prefGrinder)
                }
                styledField("BASKET", text: $prefBasket)

                HStack(spacing: 10) {
                    styledField("DOSE (G)", text: $prefDose, keyboard: .decimalPad)
                    styledField("YIELD (G)", text: $prefYield, keyboard: .decimalPad)
                    styledField("TEMP (°C)", text: $prefTemp, keyboard: .decimalPad)
                }

                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("DEFAULT MILK")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(1.1)
                            .foregroundStyle(.secondary)
                        Picker("Default milk", selection: $prefMilkType) {
                            ForEach(CremaDomain.milkTypes, id: \.self) { m in
                                Text(m.isEmpty ? "Not specified" : m).tag(m)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(CremaTheme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    styledField("MILK (ML)", text: $prefMilkVolume, keyboard: .decimalPad)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text("ESPRESSO STYLE")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(.secondary)
                    Picker("Espresso style", selection: $prefStyle) {
                        Text("None").tag("")
                        ForEach(CremaDomain.espressoStyles) { st in
                            Text("\(st.label) (\(Int(st.dose))→\(Int(st.yield))g · \(Int(st.time))s)").tag(st.id)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(CremaTheme.cream)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                Button {
                    Task { await savePreferences() }
                } label: {
                    Text("Save Defaults")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(CremaTheme.copper)
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
            }
        }
    }

    private var toolsAndNfcCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                cardHeader("UTILITIES", title: "Tools & NFC")

                actionRow(icon: "sparkles.rectangle.stack", title: "Month in Review (Share Card)", tint: CremaTheme.copper) {
                    showRecap = true
                }
                Divider().overlay(CremaTheme.line)
                actionRow(icon: "slider.horizontal.below.square.filled.and.square", title: "Brew Ratio Calculator", tint: CremaTheme.ink) {
                    showRatioCalc = true
                }
                Divider().overlay(CremaTheme.line)
                actionRow(icon: "wave.3.right.circle.fill", title: "Program NFC Sticker (In-App)", tint: CremaTheme.copper) {
                    showNFCWriter = true
                }
                Divider().overlay(CremaTheme.line)
                actionRow(icon: "doc.on.doc", title: "Copy \(nfcNativeURL) Shortcut URL", tint: CremaTheme.ink) {
                    UIPasteboard.general.string = nfcNativeURL
                    store.hapticSuccess()
                    store.showToast("Copied \(nfcNativeURL)")
                }
                Divider().overlay(CremaTheme.line)
                actionRow(icon: "bolt.horizontal.circle", title: "Open Apple Shortcuts", tint: CremaTheme.ink) {
                    if let url = URL(string: "shortcuts://") {
                        UIApplication.shared.open(url)
                    }
                }
            }
        }
    }

    private var homeAssistantCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    cardHeader("INTEGRATION", title: "Home Assistant")
                    Spacer()
                    if let status = readTokenStatus {
                        CremaPill(text: status.active ? "Active" : "Not created", style: status.active ? .olive : .line)
                    }
                }

                if let revealedReadToken {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Copy now — shown only once")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(CremaTheme.warnAmber)
                        Text(revealedReadToken)
                            .font(.system(.caption, design: .monospaced))
                            .textSelection(.enabled)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(CremaTheme.cream)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        Button("Copy read token") {
                            UIPasteboard.general.string = revealedReadToken
                            store.showToast("Token copied")
                        }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CremaTheme.copper)
                    }
                }

                HStack(spacing: 10) {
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
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CremaTheme.copper)

                    Spacer()

                    if readTokenStatus?.active == true {
                        Button("Revoke", role: .destructive) {
                            Task {
                                self.readTokenStatus = try? await CremaAPIClient.shared.revokeReadToken()
                                self.revealedReadToken = nil
                                store.showToast("Read token revoked")
                            }
                        }
                        .font(.subheadline.weight(.medium))
                    }
                }
            }
        }
    }

    private var adminCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                cardHeader("ADMIN", title: "Approval Queue")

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
                        Text("No sign-up requests waiting")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(adminReg.pending) { req in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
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
                } else {
                    ProgressView().tint(CremaTheme.copper)
                }
            }
        }
    }

    private var appUpdatesCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    cardHeader("APP BUILD", title: "Updates")
                    Spacer()
                    CremaPill(text: "v\(AppVersion.currentString) (\(AppVersion.currentBuild))", style: .cream)
                }

                if let ios = store.latestRelease?.ios {
                    HStack {
                        Text("Latest on server")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("v\(ios.version) (\(ios.build))")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(store.hasNewerRelease ? CremaTheme.copper : .secondary)
                    }
                }

                Button("Check for update") {
                    Task {
                        await store.checkForUpdate()
                        store.showToast(store.hasNewerRelease ? "Update available!" : "You're on the latest build")
                    }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(CremaTheme.copper)
            }
        }
    }

    private var accountCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                cardHeader("ACCOUNT", title: "Server & Security")

                Button {
                    showServerSheet = true
                } label: {
                    HStack {
                        Label("Server", systemImage: "server.rack")
                            .foregroundStyle(CremaTheme.ink)
                        Spacer()
                        Text(settings.baseURL.host ?? settings.baseURL.absoluteString)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Divider().overlay(CremaTheme.line)

                actionRow(icon: "key.fill", title: "Change password", tint: CremaTheme.ink) {
                    showPasswordSheet = true
                }

                Divider().overlay(CremaTheme.line)

                Button(role: .destructive) {
                    confirmSignOut = true
                } label: {
                    Label("Sign out", systemImage: "rectangle.portrait.and.arrow.right")
                        .font(.subheadline.weight(.medium))
                }
            }
        }
    }

    private func cardHeader(_ eyebrow: String, title: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(eyebrow)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(CremaTheme.copper)
            Text(title)
                .font(.system(size: 18, weight: .semibold, design: .serif))
                .foregroundStyle(CremaTheme.ink)
        }
    }

    private func styledField(_ label: String, text: Binding<String>, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.1)
                .foregroundStyle(.secondary)
            TextField("", text: text)
                .keyboardType(keyboard)
                .textFieldStyle(.plain)
                .padding(10)
                .background(CremaTheme.cream)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    private func actionRow(icon: String, title: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Label(title, systemImage: icon)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(tint)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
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
