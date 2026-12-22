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

    var body: some View {
        ZStack {
            CremaTheme.cream.ignoresSafeArea()
            if loading && barState == nil {
                ProgressView("Loading Homelab Bar…")
                    .tint(CremaTheme.copper)
            } else if let errorMsg, barState == nil {
                VStack(spacing: 12) {
                    Image(systemName: "wifi.exclamationmark")
                        .font(.largeTitle)
                        .foregroundStyle(CremaTheme.copper)
                    Text("Coffee Bar Offline")
                        .font(.headline)
                    Text(errorMsg)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("Retry") { Task { await load() } }
                        .buttonStyle(.borderedProminent)
                        .tint(CremaTheme.copper)
                }
                .padding()
            } else {
                Form {
                    Section("Live Bar") {
                        if let u = URL(string: "https://homebar.tavishj.site") {
                            Link(destination: u) {
                                Label("Open Bar Board (homebar.tavishj.site)", systemImage: "safari")
                            }
                            .foregroundStyle(CremaTheme.copper)
                        }
                        if let g = URL(string: "https://homebar.tavishj.site/guest") {
                            Link(destination: g) {
                                Label("Open Guest Order Page", systemImage: "person.2")
                            }
                            .foregroundStyle(CremaTheme.ink)
                        }
                    }

                    Section("Bar Identity & Guest PIN") {
                        TextField("Bar title", text: $barTitle)
                        TextField("Subtitle", text: $barSubtitle)
                        TextField("Guest PIN (4–16 chars)", text: $guestPin)
                            .autocorrectionDisabled()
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
                        }
                        .listRowBackground(CremaTheme.copper)
                        .foregroundStyle(.white)
                        .disabled(saving)

                        Button("Reset guest PIN sessions") {
                            Task { await postAction(["rotateGuestSessions": true], toast: "Guest sessions reset") }
                        }
                        .foregroundStyle(CremaTheme.copper)
                    }

                    Section("Display") {
                        Toggle("Show dial-in recipe", isOn: $showDialIn)
                            .tint(CremaTheme.copper)
                        Toggle("Show remaining grams", isOn: $showRemaining)
                            .tint(CremaTheme.copper)
                    }

                    if !drinks.isEmpty {
                        Section("House Drinks") {
                            ForEach($drinks) { $drink in
                                Toggle(isOn: Binding(
                                    get: { drink.enabled ?? true },
                                    set: { drink.enabled = $0 }
                                )) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(drink.name).font(.subheadline.weight(.medium))
                                        if let tag = drink.tag, !tag.isEmpty {
                                            Text(tag).font(.caption).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                                .tint(CremaTheme.copper)
                            }
                        }
                    }

                    Section("Available Milks") {
                        TextField("Whole Milk, Oat Milk, Black (No Milk)", text: $milksText)
                        Text("Comma-separated options shown on the guest order sheet.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Section("Queue & Ratings") {
                        let ordersCount = barState?.orders?.count ?? 0
                        let ratingsCount = barState?.ratings?.count ?? 0
                        HStack {
                            Text("Active / recent orders")
                            Spacer()
                            Text("\(ordersCount)").foregroundStyle(.secondary)
                        }
                        HStack {
                            Text("Guest ratings logged")
                            Spacer()
                            Text("\(ratingsCount)").foregroundStyle(.secondary)
                        }
                        Button("Clear served orders") {
                            Task { await postAction(["clearServed": true], toast: "Served orders cleared") }
                        }
                        .foregroundStyle(CremaTheme.copper)
                    }
                }
                .scrollContentBackground(.hidden)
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
        let nextMilks = milksText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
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
