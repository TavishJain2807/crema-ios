import SwiftUI

struct NFCWriterSheet: View {
    @EnvironmentObject private var store: CremaStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var nfc = CremaNFCWriter()

    @State private var isCafe = false
    @State private var method = ""
    @State private var beanId: Int? = nil
    @State private var autoTimer = true
    @State private var useWebURL = false

    private var targetURLString: String {
        let base = useWebURL ? AppSettings.shared.baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/")) + "/" : "crema://"
        if isCafe {
            return base + "cafe"
        }
        var parts: [String] = []
        if !method.isEmpty, let enc = method.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
            parts.append("method=\(enc)")
        }
        if let beanId {
            parts.append("bean=\(beanId)")
        }
        if autoTimer {
            parts.append("timer=1")
        }
        return base + "log" + (parts.isEmpty ? "" : "?" + parts.joined(separator: "&"))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CremaTheme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        heroHeader

                        CremaCard {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Tag action")
                                    .font(.system(size: 18, weight: .medium, design: .serif))
                                    .foregroundStyle(CremaTheme.ink)

                                Picker("Destination", selection: $isCafe) {
                                    Text("Log a shot").tag(false)
                                    Text("Café visit").tag(true)
                                }
                                .pickerStyle(.segmented)

                                if !isCafe {
                                    HStack {
                                        Text("Method")
                                            .font(.subheadline)
                                            .foregroundStyle(CremaTheme.inkSoft)
                                        Spacer()
                                        Picker("Method", selection: $method) {
                                            Text("Last used").tag("")
                                            ForEach(CremaDomain.methods, id: \.self) { m in
                                                Text(m.capitalized).tag(m)
                                            }
                                        }
                                        .tint(CremaTheme.copper)
                                    }

                                    HStack {
                                        Text("Pre-select bean")
                                            .font(.subheadline)
                                            .foregroundStyle(CremaTheme.inkSoft)
                                        Spacer()
                                        Picker("Bean", selection: $beanId) {
                                            Text("Any / last used").tag(Optional<Int>.none)
                                            ForEach(store.activeBeans) { bean in
                                                Text(bean.name).tag(Optional(bean.id))
                                            }
                                        }
                                        .tint(CremaTheme.copper)
                                    }

                                    Toggle("Auto-start brew timer", isOn: $autoTimer)
                                        .font(.subheadline)
                                        .tint(CremaTheme.copper)
                                }

                                Divider().overlay(CremaTheme.line)

                                Toggle("Encode web URL (for Android / Safari)", isOn: $useWebURL)
                                    .font(.subheadline)
                                    .tint(CremaTheme.copper)
                            }
                        }

                        CremaCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("PAYLOAD TO WRITE")
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .tracking(0.9)
                                    .foregroundStyle(CremaTheme.muted)

                                Text(targetURLString)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(CremaTheme.ink)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(CremaTheme.cream)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .textSelection(.enabled)

                                Button {
                                    nfc.write(urlString: targetURLString) { result in
                                        switch result {
                                        case .success:
                                            store.hapticSuccess()
                                            store.showToast("NFC sticker programmed!")
                                        case .failure(let err):
                                            store.showToast(err.localizedDescription, isError: true)
                                        }
                                    }
                                } label: {
                                    HStack {
                                        if nfc.isWriting {
                                            ProgressView().tint(.white)
                                        } else {
                                            Image(systemName: "wave.3.right.circle.fill")
                                        }
                                        Text(nfc.isWriting ? "Hold iPhone near NFC tag…" : "Write directly to NFC tag")
                                            .fontWeight(.semibold)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 13)
                                    .background(CremaTheme.copper)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                }
                                .disabled(nfc.isWriting)

                                if let status = nfc.statusMessage {
                                    Text(status)
                                        .font(.caption)
                                        .foregroundStyle(nfc.didFailMissingEntitlement ? CremaTheme.warnAmber : CremaTheme.inkSoft)
                                }

                                if nfc.didFailMissingEntitlement {
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("Apple restricts direct CoreNFC tag writing to paid ($99/yr) Developer profiles; free AltStore/SideStore profiles strip the NFC capability automatically.")
                                            .font(.caption)
                                            .foregroundStyle(CremaTheme.muted)
                                        Text("Use Copy URL below with NFC Tools (to encode the tag) or bind crema:// in Apple Shortcuts → Automation → NFC.")
                                            .font(.caption)
                                            .foregroundStyle(CremaTheme.muted)
                                    }
                                    .padding(10)
                                    .background(CremaTheme.creamDeep)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }

                                HStack(spacing: 10) {
                                    Button {
                                        UIPasteboard.general.string = targetURLString
                                        store.hapticTap()
                                        store.showToast("URL copied")
                                    } label: {
                                        Label("Copy URL", systemImage: "doc.on.doc")
                                            .font(.caption.weight(.semibold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .background(CremaTheme.creamDeep)
                                            .foregroundStyle(CremaTheme.ink)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                    }

                                    Button {
                                        if let s = URL(string: "shortcuts://") {
                                            UIApplication.shared.open(s)
                                        }
                                    } label: {
                                        Label("Shortcuts", systemImage: "bolt.horizontal")
                                            .font(.caption.weight(.semibold))
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 10)
                                            .background(CremaTheme.creamDeep)
                                            .foregroundStyle(CremaTheme.ink)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)
                }
            }
            .navigationTitle("NFC Sticker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var heroHeader: some View {
        ZStack(alignment: .topTrailing) {
            EspressoRippleRings()
                .offset(x: 90, y: -90)

            VStack(alignment: .leading, spacing: 6) {
                Label("TAG WRITER", systemImage: "wave.3.right")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1)
                    .foregroundStyle(CremaTheme.espressoText.opacity(0.6))
                Text("Stick near your grinder.")
                    .font(.system(size: 24, weight: .regular, design: .serif))
                    .foregroundStyle(CremaTheme.espressoText)
                Text("Encode a tag straight to your brew timer — or bind crema:// in Apple Shortcuts for zero-banner launches.")
                    .font(.caption)
                    .foregroundStyle(CremaTheme.espressoText.opacity(0.7))
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(CremaTheme.espressoHero)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
