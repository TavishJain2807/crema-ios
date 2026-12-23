import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var store: CremaStore

    @State private var query = ""
    @State private var favoritesOnly = false
    @State private var methodFilter = "all"

    private var filteredShots: [Shot] {
        store.shots.filter { shot in
            if favoritesOnly && !shot.favorite { return false }
            if methodFilter == "cafe" && !shot.isCafe { return false }
            else if methodFilter != "all" && methodFilter != "cafe" && (shot.isCafe || shot.method != methodFilter) {
                return false
            }
            if query.isEmpty { return true }
            let q = query.lowercased()
            return shot.displayTitle.lowercased().contains(q)
                || (shot.beanRoaster ?? "").lowercased().contains(q)
                || shot.tastingNotes.lowercased().contains(q)
                || shot.notes.lowercased().contains(q)
                || shot.grind.lowercased().contains(q)
                || shot.cafeName.lowercased().contains(q)
                || shot.flavorTags.contains(where: { $0.lowercased().contains(q) })
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CremaTheme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        filterStrip

                        if filteredShots.isEmpty {
                            CremaCard {
                                VStack(spacing: 8) {
                                    Image(systemName: "clock")
                                        .font(.title2)
                                        .foregroundStyle(CremaTheme.muted)
                                    Text(store.shots.isEmpty ? "No shots logged yet" : "No matching cups")
                                        .font(.headline)
                                        .foregroundStyle(CremaTheme.ink)
                                    Text(store.shots.isEmpty ? "Tap Log to pull and record your first cup." : "Try clearing a filter or search term.")
                                        .font(.subheadline)
                                        .foregroundStyle(CremaTheme.muted)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                            }
                        } else {
                            LazyVStack(spacing: 10) {
                                ForEach(filteredShots) { shot in
                                    NavigationLink {
                                        ShotDetailView(shot: shot)
                                    } label: {
                                        shotRow(shot)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 28)
                }
                .refreshable {
                    await store.refreshSilently()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("History")
                        .font(.system(size: 19, weight: .semibold, design: .serif))
                        .foregroundStyle(CremaTheme.ink)
                }
            }
            .searchable(text: $query, prompt: "Search beans, flavours, grind, café")
        }
    }

    private var filterStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    favoritesOnly.toggle()
                } label: {
                    Label("Favourites", systemImage: favoritesOnly ? "heart.fill" : "heart")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(favoritesOnly ? CremaTheme.copper : CremaTheme.paper)
                        .foregroundStyle(favoritesOnly ? .white : CremaTheme.ink)
                        .clipShape(Capsule())
                        .overlay(Capsule().stroke(CremaTheme.line, lineWidth: favoritesOnly ? 0 : 1))
                }

                filterChip(id: "all", label: "All")
                filterChip(id: "espresso", label: "Espresso")
                filterChip(id: "filter", label: "Filter")
                filterChip(id: "latte", label: "Latte")
                filterChip(id: "cafe", label: "Café")
            }
            .padding(.vertical, 2)
        }
    }

    private func filterChip(id: String, label: String) -> some View {
        let on = methodFilter == id
        return Button {
            methodFilter = id
        } label: {
            Text(label)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(on ? CremaTheme.ink : CremaTheme.paper)
                .foregroundStyle(on ? CremaTheme.cream : CremaTheme.ink)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(CremaTheme.line, lineWidth: on ? 0 : 1))
        }
    }

    private func shotRow(_ shot: Shot) -> some View {
        CremaCard(padding: 14) {
            HStack(alignment: .top, spacing: 12) {
                if let photo = shot.photo {
                    CremaRemoteImage(relativePath: photo.thumbUrl)
                        .frame(width: 56, height: 56)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(CremaTheme.creamDeep)
                        Image(systemName: shot.isCafe ? "storefront" : "cup.and.saucer.fill")
                            .foregroundStyle(CremaTheme.copper)
                    }
                    .frame(width: 56, height: 56)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(shot.displayTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(CremaTheme.ink)
                            .lineLimit(1)
                        Spacer()
                        if shot.favorite {
                            Image(systemName: "heart.fill")
                                .font(.caption)
                                .foregroundStyle(CremaTheme.copper)
                        }
                        if let rating = shot.rating {
                            StarRatingDisplay(rating: rating, size: 11)
                        }
                    }

                    Text(shotMetaLine(shot))
                        .font(.caption)
                        .foregroundStyle(CremaTheme.inkSoft)
                        .monospacedDigit()
                        .lineLimit(1)

                    if let note = CremaDomain.headline(for: shot, styleId: store.user?.preferences?.espressoStyle) {
                        Text(note.text)
                            .font(.caption2)
                            .foregroundStyle(note.kind == .ok ? CremaTheme.okGreen : CremaTheme.warnAmber)
                            .lineLimit(1)
                    } else if !shot.tastingNotes.isEmpty {
                        Text(shot.tastingNotes)
                            .font(.caption2)
                            .foregroundStyle(CremaTheme.muted)
                            .lineLimit(1)
                    }

                    if let d = shot.brewedDate {
                        Text(d.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption2)
                            .foregroundStyle(CremaTheme.muted)
                    }
                }
            }
        }
    }

    private func shotMetaLine(_ shot: Shot) -> String {
        if shot.isCafe {
            return [shot.cafeName, shot.method.capitalized].filter { !$0.isEmpty }.joined(separator: " · ")
        }
        var bits: [String] = []
        if let d = shot.doseG, let y = shot.yieldG {
            bits.append("\(formatNum(d))→\(formatNum(y))g")
        }
        if let t = shot.timeS { bits.append("\(formatNum(t))s") }
        if !shot.grind.isEmpty { bits.append("grind \(shot.grind)") }
        if let ratio = shot.ratioText { bits.append(ratio) }
        return bits.isEmpty ? shot.method.capitalized : bits.joined(separator: " · ")
    }

    private func formatNum(_ v: Double) -> String {
        v.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(v))" : String(format: "%.1f", v)
    }
}

struct ShotDetailView: View {
    @EnvironmentObject private var store: CremaStore
    @Environment(\.dismiss) private var dismiss

    @State var shot: Shot
    @State private var showEdit = false
    @State private var showShare = false
    @State private var confirmDelete = false

    var body: some View {
        ZStack {
            CremaTheme.cream.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if let photo = shot.photo {
                        CremaRemoteImage(relativePath: photo.url)
                            .frame(maxWidth: .infinity)
                            .frame(height: 240)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    CremaCard {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text(shot.method.capitalized)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(CremaTheme.copper)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(CremaTheme.copper.opacity(0.12))
                                    .clipShape(Capsule())
                                Spacer()
                                if let rating = shot.rating {
                                    StarRatingDisplay(rating: rating, size: 15)
                                }
                            }
                            Text(shot.displayTitle)
                                .font(.system(size: 24, weight: .semibold, design: .serif))
                                .foregroundStyle(CremaTheme.ink)
                            if let roaster = shot.beanRoaster, !roaster.isEmpty {
                                Text(roaster)
                                    .font(.subheadline)
                                    .foregroundStyle(CremaTheme.muted)
                            }
                            if let d = shot.brewedDate {
                                Text(d.formatted(date: .long, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(CremaTheme.muted)
                            }
                        }
                    }

                    if !shot.isCafe {
                        metricsCard
                        let coach = CremaDomain.dialInNotes(
                            dose: shot.doseG,
                            yield: shot.yieldG,
                            time: shot.timeS,
                            method: shot.method,
                            styleId: store.user?.preferences?.espressoStyle
                        )
                        if !coach.isEmpty {
                            CremaCard {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Dial-in notes")
                                        .font(.headline)
                                        .foregroundStyle(CremaTheme.ink)
                                    ForEach(coach) { note in
                                        Text("• \(note.text)")
                                            .font(.subheadline)
                                            .foregroundStyle(CremaTheme.inkSoft)
                                    }
                                }
                            }
                        }
                    } else if let milkText = milkSummaryText {
                        CremaCard {
                            metricCell("MILK", milkText)
                        }
                    }

                    if hasBalance {
                        CremaCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Balance")
                                    .font(.headline)
                                    .foregroundStyle(CremaTheme.ink)
                                BalanceRadarChart(
                                    acidity: shot.acidity,
                                    bodyScore: shot.body,
                                    sweetness: shot.sweetness,
                                    bitterness: shot.bitterness,
                                    aftertaste: shot.aftertaste
                                )
                                balanceBar("Acidity", shot.acidity)
                                balanceBar("Body", shot.body)
                                balanceBar("Sweetness", shot.sweetness)
                                balanceBar("Bitterness", shot.bitterness)
                                balanceBar("Aftertaste", shot.aftertaste)
                            }
                        }
                    }

                    if !shot.flavorTags.isEmpty || !shot.tastingNotes.isEmpty || !shot.notes.isEmpty {
                        CremaCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Tasting & Notes")
                                    .font(.headline)
                                    .foregroundStyle(CremaTheme.ink)
                                if !shot.flavorTags.isEmpty {
                                    FlowTagLayout(spacing: 6) {
                                        ForEach(shot.flavorTags, id: \.self) { tag in
                                            Text(tag)
                                                .font(.caption)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 5)
                                                .background(CremaTheme.creamDeep)
                                                .foregroundStyle(CremaTheme.inkSoft)
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                                if !shot.tastingNotes.isEmpty {
                                    Text(shot.tastingNotes)
                                        .font(.subheadline)
                                        .foregroundStyle(CremaTheme.ink)
                                }
                                if !shot.notes.isEmpty {
                                    Text(shot.notes)
                                        .font(.subheadline)
                                        .foregroundStyle(CremaTheme.muted)
                                }
                            }
                        }
                    }

                    HStack(spacing: 10) {
                        Button {
                            showShare = true
                        } label: {
                            Label("Share card", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(CremaTheme.creamDeep)
                                .foregroundStyle(CremaTheme.ink)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }

                        if !shot.isCafe {
                            Button {
                                store.openLog(prefill: LogPrefill(fromShotId: shot.id))
                                dismiss()
                            } label: {
                                Label("Brew again", systemImage: "arrow.triangle.2.circlepath")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(CremaTheme.copper)
                                    .foregroundStyle(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 28)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 12) {
                    Button {
                        showShare = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel("Share shot card")

                    Menu {
                        Button {
                            showShare = true
                        } label: {
                            Label("Share card", systemImage: "square.and.arrow.up")
                        }
                        Button {
                            showEdit = true
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            confirmDelete = true
                        } label: {
                            Label("Delete shot", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("Shot actions")
                    .accessibilityIdentifier("detail_menu_button")
                }
            }
        }
        .sheet(isPresented: $showShare) {
            ShotShareSheet(shot: shot)
        }
        .sheet(isPresented: $showEdit) {
            LogShotView(editingShot: shot) { updated in
                self.shot = updated
            }
        }
        .alert("Delete this shot?", isPresented: $confirmDelete) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                Task {
                    try? await CremaAPIClient.shared.deleteShot(id: shot.id)
                    await store.refreshSilently()
                    store.showToast("Shot deleted")
                    dismiss()
                }
            }
        }
    }

    private var milkSummaryText: String? {
        let type = shot.milkType.trimmingCharacters(in: .whitespacesAndNewlines)
        let vol = shot.milkVolumeMl.map { "\(formatMetricNum($0)) ml" }
        if !type.isEmpty, let vol { return "\(type) · \(vol)" }
        if !type.isEmpty { return type }
        return vol
    }

    private func formatMetricNum(_ v: Double) -> String {
        v.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(v))" : String(format: "%.1f", v)
    }

    private var extraMetricPairs: [(String, String)] {
        var pairs: [(String, String)] = []
        if let milk = milkSummaryText { pairs.append(("MILK", milk)) }
        if let t = shot.tempC { pairs.append(("TEMP", "\(formatMetricNum(t)) °C")) }
        if let p = shot.pressureBar { pairs.append(("PRESSURE", "\(formatMetricNum(p)) bar")) }
        if let pi = shot.preinfusionS { pairs.append(("PRE-INFUSION", "\(formatMetricNum(pi))s")) }
        if let tds = shot.tds { pairs.append(("TDS", String(format: "%.2f%%", tds))) }
        if let ey = shot.ey { pairs.append(("EXTRACTION", String(format: "%.1f%%", ey))) }
        if !shot.machine.isEmpty { pairs.append(("MACHINE", shot.machine)) }
        if !shot.grinder.isEmpty { pairs.append(("GRINDER", shot.grinder)) }
        if !shot.basket.isEmpty { pairs.append(("BASKET", shot.basket)) }
        return pairs
    }

    private var metricsCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    metricCell("DOSE", shot.doseG.map { String(format: "%.1fg", $0) } ?? "—")
                    metricCell("YIELD", shot.yieldG.map { String(format: "%.1fg", $0) } ?? "—")
                    metricCell("TIME", shot.timeS.map { String(format: "%.1fs", $0) } ?? "—")
                    metricCell("RATIO", shot.ratioText ?? "—")
                    metricCell("GRIND", shot.grind.isEmpty ? "—" : shot.grind)
                    metricCell("FLOW", shot.flowRate.map { String(format: "%.1f g/s", $0) } ?? "—")
                }

                if !extraMetricPairs.isEmpty {
                    Divider().overlay(CremaTheme.line)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(extraMetricPairs, id: \.0) { item in
                            metricCell(item.0, item.1)
                        }
                    }
                }
            }
        }
    }

    private func metricCell(_ title: String, _ val: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 10, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(CremaTheme.muted)
            Text(val)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(CremaTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var hasBalance: Bool {
        [shot.acidity, shot.body, shot.sweetness, shot.bitterness, shot.aftertaste].contains { ($0 ?? 0) > 0 }
    }

    @ViewBuilder
    private func balanceBar(_ label: String, _ val: Int?) -> some View {
        if let v = val, v > 0 {
            HStack {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(CremaTheme.inkSoft)
                    .frame(width: 78, alignment: .leading)
                ProgressView(value: Double(v), total: 5)
                    .tint(CremaTheme.copper)
                Text("\(v)/5")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(CremaTheme.muted)
            }
        }
    }
}
