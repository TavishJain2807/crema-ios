import SwiftUI

struct CoffeeBarView: View {
    @EnvironmentObject private var store: CremaStore

    @State private var barState: CoffeeBarState?
    @State private var loading = true
    @State private var saving = false
    @State private var errorMsg: String?

    @State private var barTitle = ""
    @State private var barSubtitle = ""
    @State private var guestPin = "2807"
    @State private var pinEnabled = true
    @State private var boardLocked = false
    @State private var showDialIn = true
    @State private var showRemaining = true
    @State private var drinks: [CoffeeBarDrink] = []
    @State private var milksText = ""
    @State private var newDrinkName = ""
    @State private var newDrinkDesc = ""
    @State private var newDrinkTag = "Hot"

    private var previewMilks: [String] {
        milksText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        ZStack {
            CremaTheme.cream.ignoresSafeArea()
            if loading && barState == nil {
                ProgressView("Loading Homelab Bar…")
                    .tint(CremaTheme.copper)
            } else if let errorMsg, barState == nil {
                CremaCard {
                    VStack(spacing: 12) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.largeTitle)
                            .foregroundStyle(CremaTheme.copper)
                        Text("Coffee Bar Offline")
                            .font(.system(size: 18, weight: .semibold, design: .serif))
                            .foregroundStyle(CremaTheme.ink)
                        Text(errorMsg)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Retry") { Task { await load() } }
                            .buttonStyle(.borderedProminent)
                            .tint(CremaTheme.copper)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding()
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        heroCard
                        identityPinCard
                        displayAndDrinksCard
                        milksCard
                        queueCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .refreshable {
                    await load()
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Homelab Bar")
                    .font(.system(size: 19, weight: .semibold, design: .serif))
                    .foregroundStyle(CremaTheme.ink)
            }
        }
        .task { await load() }
    }

    private var heroCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("HOMELAB BAR")
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(1.6)
                    .foregroundStyle(CremaTheme.heroClay)
                Spacer()
                Text(pinEnabled ? "PIN ON · \(guestPin)" : "PIN OFF")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(CremaTheme.heroClay.opacity(0.22))
                    .foregroundStyle(CremaTheme.espressoText)
                    .clipShape(Capsule())
            }

            Text(barTitle.isEmpty ? "Tavish's Coffee Bar" : barTitle)
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .foregroundStyle(CremaTheme.espressoText)

            if !barSubtitle.isEmpty {
                Text(barSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(CremaTheme.espressoText.opacity(0.75))
            }

            HStack(spacing: 10) {
                if let u = URL(string: "https://homebar.tavishj.site") {
                    Link(destination: u) {
                        Label("Bar Board", systemImage: "safari")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(CremaTheme.heroClay)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                }
                if let g = URL(string: "https://homebar.tavishj.site/guest") {
                    Link(destination: g) {
                        Label("Guest Page", systemImage: "person.2")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(CremaTheme.espressoText.opacity(0.14))
                            .foregroundStyle(CremaTheme.espressoText)
                            .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                    }
                }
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

    private var identityPinCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 14) {
                cardHeader("IDENTITY & GUEST PIN", title: "Bar & Access")

                fieldRow("BAR TITLE") {
                    TextField("Bar title", text: $barTitle)
                        .textFieldStyle(.plain)
                        .padding(10)
                        .background(CremaTheme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                fieldRow("SUBTITLE") {
                    TextField("Subtitle", text: $barSubtitle)
                        .textFieldStyle(.plain)
                        .padding(10)
                        .background(CremaTheme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                fieldRow("GUEST PIN (4–16 CHARS)") {
                    TextField("2807", text: $guestPin)
                        .font(.system(.body, design: .monospaced))
                        .autocorrectionDisabled()
                        .textFieldStyle(.plain)
                        .padding(10)
                        .background(CremaTheme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                }

                Divider().overlay(CremaTheme.line)

                Toggle("Require Guest PIN", isOn: $pinEnabled)
                    .tint(CremaTheme.copper)
                Toggle("Lock Bar Board too", isOn: $boardLocked)
                    .tint(CremaTheme.copper)

                Button {
                    Task { await saveSettings() }
                } label: {
                    HStack {
                        Spacer()
                        if saving {
                            ProgressView().tint(.white)
                        } else {
                            Text("Save Bar Settings").fontWeight(.semibold)
                        }
                        Spacer()
                    }
                    .padding(.vertical, 11)
                    .background(CremaTheme.copper)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }
                .disabled(saving)

                Button {
                    Task { await postAction(["rotateGuestSessions": true], toast: "Guest sessions reset") }
                } label: {
                    Label("Reset guest PIN sessions", systemImage: "arrow.counterclockwise")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(CremaTheme.copper)
                }
            }
        }
    }

    private var displayAndDrinksCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                cardHeader("GUEST MENU", title: "Display & House Drinks")

                Toggle("Show dial-in recipe", isOn: $showDialIn)
                    .tint(CremaTheme.copper)
                Toggle("Show remaining grams", isOn: $showRemaining)
                    .tint(CremaTheme.copper)

                if !drinks.isEmpty {
                    Divider().overlay(CremaTheme.line)
                    ForEach($drinks) { $drink in
                        HStack(spacing: 10) {
                            Toggle(isOn: Binding(
                                get: { drink.enabled ?? true },
                                set: { drink.enabled = $0 }
                            )) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(drink.name)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(CremaTheme.ink)
                                    if let desc = drink.desc, !desc.isEmpty {
                                        Text(desc)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    if let tag = drink.tag, !tag.isEmpty {
                                        Text(tag)
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(CremaTheme.copper)
                                    }
                                }
                            }
                            .tint(CremaTheme.copper)

                            Button(role: .destructive) {
                                drinks.removeAll { $0.id == drink.id }
                            } label: {
                                Image(systemName: "trash")
                                    .font(.caption)
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                        }
                    }
                }

                Divider().overlay(CremaTheme.line)
                VStack(alignment: .leading, spacing: 8) {
                    Text("ADD CUSTOM DRINK")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 8) {
                        TextField("Drink name", text: $newDrinkName)
                            .textFieldStyle(.plain)
                            .padding(9)
                            .background(CremaTheme.cream)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                        TextField("Tag (Hot/Iced)", text: $newDrinkTag)
                            .textFieldStyle(.plain)
                            .frame(width: 95)
                            .padding(9)
                            .background(CremaTheme.cream)
                            .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    }
                    TextField("Description", text: $newDrinkDesc)
                        .textFieldStyle(.plain)
                        .padding(9)
                        .background(CremaTheme.cream)
                        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                    Button {
                        let name = newDrinkName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return }
                        let slug = name.lowercased().replacingOccurrences(of: " ", with: "_")
                        let tag = newDrinkTag.trimmingCharacters(in: .whitespacesAndNewlines)
                        drinks.append(CoffeeBarDrink(
                            id: slug.isEmpty ? UUID().uuidString : slug,
                            name: name,
                            desc: newDrinkDesc.trimmingCharacters(in: .whitespacesAndNewlines),
                            tag: tag.isEmpty ? "Hot" : tag,
                            enabled: true
                        ))
                        newDrinkName = ""
                        newDrinkDesc = ""
                        newDrinkTag = "Hot"
                        Task { await saveSettings() }
                    } label: {
                        Label("Add Drink", systemImage: "plus.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(CremaTheme.copper)
                    }
                    .disabled(newDrinkName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var milksCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                cardHeader("MILK OPTIONS", title: "Available Milks")

                TextField("Whole Milk, Oat Milk, Black (No Milk)", text: $milksText)
                    .textFieldStyle(.plain)
                    .padding(10)
                    .background(CremaTheme.cream)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

                if !previewMilks.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(previewMilks, id: \.self) { milk in
                                CremaPill(text: milk, style: .clay)
                            }
                        }
                    }
                }

                Text("Comma-separated options shown on the guest order sheet. Tap Save Bar Settings above to apply.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var queueCard: some View {
        let ordersCount = barState?.orders?.count ?? 0
        let ratingsCount = barState?.ratings?.count ?? 0
        return CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                cardHeader("ACTIVITY", title: "Queue & Ratings")

                HStack(spacing: 12) {
                    statTile(label: "ORDERS", value: "\(ordersCount)")
                    statTile(label: "RATINGS", value: "\(ratingsCount)")
                }

                Button {
                    Task { await postAction(["clearServed": true], toast: "Served orders cleared") }
                } label: {
                    Label("Clear served orders", systemImage: "trash")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(CremaTheme.copper)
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

    private func fieldRow<Content: View>(_ label: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.1)
                .foregroundStyle(.secondary)
            content()
        }
    }

    private func statTile(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .foregroundStyle(CremaTheme.ink)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(CremaTheme.cream)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func applyState(_ st: CoffeeBarState) {
        barState = st
        let s = st.adminSettings
        barTitle = s?.barTitle ?? ""
        barSubtitle = s?.barSubtitle ?? ""
        guestPin = s?.guestPin ?? "2807"
        pinEnabled = s?.pinEnabled ?? true
        boardLocked = s?.boardLocked ?? false
        showDialIn = s?.showDialIn ?? true
        showRemaining = s?.showRemaining ?? true
        drinks = s?.allDrinks ?? []
        milksText = (s?.milks ?? []).joined(separator: ", ")
    }

    private func load() async {
        loading = true
        errorMsg = nil
        do {
            let st = try await CremaAPIClient.shared.fetchCoffeeBar()
            applyState(st)
        } catch {
            errorMsg = error.localizedDescription
        }
        loading = false
    }

    private func saveSettings() async {
        saving = true
        let nextMilks = previewMilks
        let drinkDicts: [[String: Any]] = drinks.map { d in
            [
                "id": d.id,
                "name": d.name,
                "desc": d.desc ?? "",
                "tag": d.tag ?? "",
                "enabled": d.enabled ?? true,
            ]
        }
        let body: [String: Any] = [
            "adminSettings": [
                "barTitle": barTitle,
                "barSubtitle": barSubtitle,
                "guestPin": guestPin,
                "pinEnabled": pinEnabled,
                "boardLocked": boardLocked,
                "showDialIn": showDialIn,
                "showRemaining": showRemaining,
                "allDrinks": drinkDicts,
                "milks": nextMilks,
            ]
        ]
        await postAction(body, toast: "Homelab Bar saved")
        saving = false
    }

    private func postAction(_ body: [String: Any], toast: String) async {
        do {
            let st = try await CremaAPIClient.shared.updateCoffeeBar(body)
            applyState(st)
            store.showToast(toast)
        } catch {
            store.showToast(error.localizedDescription, isError: true)
        }
    }
}
