import Charts
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: CremaStore
    @State private var showRecap = false

    private var stats: CremaStats? { store.stats }
    private var lastShot: Shot? { store.shots.first }

    var body: some View {
        NavigationStack {
            ZStack {
                CremaTheme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        heroBanner

                        if store.hasNewerRelease, let ios = store.latestRelease?.ios {
                            updateBanner(release: ios)
                        }

                        if let stats {
                            statGrid(stats: stats)
                        }

                        spotlightCards

                        if let stats {
                            chartCard(stats: stats)
                            atAGlanceCard(stats: stats)
                        }

                        if !store.shots.isEmpty {
                            recentShotsCard
                        } else if !store.isRefreshing {
                            emptyWelcomeCard
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)
                    .padding(.bottom, 30)
                }
                .refreshable {
                    await store.refreshSilently()
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    HStack(spacing: 8) {
                        Image(systemName: "cup.and.saucer.fill")
                            .font(.subheadline)
                            .foregroundStyle(CremaTheme.copper)
                        Text("Crema")
                            .font(.system(size: 20, weight: .semibold, design: .serif))
                            .foregroundStyle(CremaTheme.ink)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        if !store.shots.isEmpty {
                            Button {
                                showRecap = true
                            } label: {
                                Image(systemName: "sparkles.rectangle.stack")
                                    .foregroundStyle(CremaTheme.copper)
                            }
                            .accessibilityLabel("Month in review")
                        }
                        Button {
                            store.openLog(prefill: LogPrefill())
                        } label: {
                            Label("Log a shot", systemImage: "plus")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(CremaTheme.copper)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 9))
                        }
                    }
                }
            }
            .sheet(isPresented: $showRecap) {
                MonthRecapSheet()
            }
        }
    }

    // MARK: - Website-Matching Hero Card

    private var heroBanner: some View {
        ZStack(alignment: .topTrailing) {
            EspressoRippleRings()
                .offset(x: 95, y: -95)

            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(heroEyebrow)
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.1)
                        .foregroundStyle(CremaTheme.espressoText.opacity(0.55))

                    Text("\(greetingWord), \(firstName).")
                        .font(.system(size: 32, weight: .regular, design: .serif))
                        .foregroundStyle(CremaTheme.espressoText)

                    Text(heroNarrative)
                        .font(.subheadline)
                        .foregroundStyle(CremaTheme.espressoText.opacity(0.70))
                        .fixedSize(horizontal: false, vertical: true)

                    if let last = lastShot,
                       let coach = CremaDomain.headline(for: last, styleId: store.user?.preferences?.espressoStyle) {
                        HStack(spacing: 8) {
                            Image(systemName: "timer")
                                .font(.caption)
                                .opacity(0.75)
                            Text(coach.text)
                                .font(.caption)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .foregroundStyle(coach.kind == .warn ? Color(red: 0.941, green: 0.776, blue: 0.682) : CremaTheme.espressoText.opacity(0.85))
                        .background(CremaTheme.espressoText.opacity(0.08))
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .stroke(coach.kind == .warn ? CremaTheme.heroClay.opacity(0.5) : CremaTheme.espressoText.opacity(0.16), lineWidth: 1)
                        )
                        .padding(.top, 2)
                    }
                }

                HStack(spacing: 10) {
                    Button {
                        store.hapticTap()
                        store.openLog(prefill: LogPrefill())
                    } label: {
                        Label("Log a shot", systemImage: "plus")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(CremaTheme.heroClay)
                            .foregroundStyle(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 11))
                    }

                    if let last = lastShot, !last.isCafe {
                        Button {
                            store.hapticTap()
                            store.openLog(prefill: LogPrefill(fromShotId: last.id))
                        } label: {
                            Label("Same again", systemImage: "arrow.triangle.2.circlepath")
                                .font(.subheadline.weight(.medium))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(CremaTheme.espressoText.opacity(0.08))
                                .foregroundStyle(CremaTheme.espressoText)
                                .clipShape(RoundedRectangle(cornerRadius: 11))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11)
                                        .stroke(CremaTheme.espressoText.opacity(0.24), lineWidth: 1)
                                )
                        }
                    }
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(CremaTheme.espressoHero)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var heroEyebrow: String {
        let df = DateFormatter()
        df.dateFormat = "EEEE, d MMMM"
        var parts = [df.string(from: Date()).uppercased()]
        if let s = stats?.streak.current, s > 1 {
            parts.append("\(s)-DAY STREAK")
        }
        return parts.joined(separator: " · ")
    }

    private var greetingWord: String {
        let hour = Calendar.current.component(.hour, from: Date())
        if hour < 12 { return "Good morning" }
        if hour < 18 { return "Good afternoon" }
        return "Good evening"
    }

    private var firstName: String {
        let first = store.user?.name.split(separator: " ").first.map(String.init) ?? ""
        return first.isEmpty ? "brewer" : first
    }

    private var heroNarrative: String {
        guard let last = lastShot else {
            return "Log your first shot and Crema will start keeping track of the recipes, beans, and cups worth coming back to."
        }
        if last.isCafe {
            var s = "Last out: \(last.method.capitalized)"
            if !last.drinkName.isEmpty { s += " — \(last.drinkName)" }
            if !last.cafeName.isEmpty { s += " at \(last.cafeName)" }
            s += ". "
            s += last.rating != nil ? "You rated it \(last.rating!) of 5." : "How was it?"
            return s
        }
        var s = last.method.capitalized
        if let bean = last.beanName, !bean.isEmpty { s += " with \(bean)" }
        var recipeParts: [String] = []
        if let d = last.doseG { recipeParts.append("\(formatNum(d))g in") }
        if let y = last.yieldG { recipeParts.append("\(formatNum(y))g out") }
        if !recipeParts.isEmpty { s += " — " + recipeParts.joined(separator: ", ") }
        if let t = last.timeS { s += " in \(String(format: "%.1fs", t))" }
        s += ". "
        s += last.rating != nil ? "You rated it \(last.rating!) of 5." : "How did it taste?"
        return s
    }

    // MARK: - Website 4 Stat Tiles (Including Total Shots Logged)

    private func statGrid(stats: CremaStats) -> some View {
        let cafeStr = stats.cafeShots > 0
            ? " · \(stats.cafeShots) café \(stats.cafeShots == 1 ? "visit" : "visits")"
            : ""
        return Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                statTile(
                    label: "SHOTS LOGGED",
                    value: "\(stats.totalShots)",
                    suffix: nil,
                    meta: "\(stats.weekShots) in the last seven days\(cafeStr)"
                )
                statTile(
                    label: "AVERAGE SCORE",
                    value: stats.avgRating != nil ? String(format: "%.1f", stats.avgRating!) : "—",
                    suffix: stats.avgRating != nil ? "/ 5" : nil,
                    meta: stats.avgRating != nil ? "across your rated shots" : "rate a shot to see this"
                )
            }
            GridRow {
                statTile(
                    label: "BEANS IN THE CELLAR",
                    value: "\(stats.beanCount)",
                    suffix: nil,
                    meta: stats.favoriteBean != nil ? "Most brewed: \(stats.favoriteBean!.name)" : "Add a bag to get started"
                )
                statTile(
                    label: "TYPICAL ESPRESSO",
                    value: stats.avgDose != nil ? "\(formatNum(stats.avgDose!))g" : "—",
                    suffix: nil,
                    meta: stats.avgYield != nil
                        ? "→ \(formatNum(stats.avgYield!))g" + (stats.avgTime != nil ? " · \(String(format: "%.1fs", stats.avgTime!))" : "")
                        : "dose and yield appear here"
                )
            }
        }
    }

    private func statTile(label: String, value: String, suffix: String?, meta: String) -> some View {
        CremaCard(padding: 16, stretchHeight: true) {
            VStack(alignment: .leading, spacing: 6) {
                Text(label)
                    .font(.system(size: 10.5, weight: .semibold))
                    .tracking(0.8)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                    .foregroundStyle(CremaTheme.muted)
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(value)
                        .font(.system(size: 30, weight: .medium, design: .serif))
                        .monospacedDigit()
                        .foregroundStyle(CremaTheme.ink)
                    if let suffix {
                        Text(suffix)
                            .font(.subheadline)
                            .foregroundStyle(CremaTheme.muted)
                    }
                }
                Spacer(minLength: 2)
                Text(meta)
                    .font(.caption)
                    .foregroundStyle(CremaTheme.muted)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(minHeight: 92, alignment: .topLeading)
        }
    }

    // MARK: - Website Spotlights: Drink This One First + Best Cup Yet

    @ViewBuilder
    private var spotlightCards: some View {
        if let bag = oldestOpenBag {
            Button {
                store.selectedTab = .beans
            } label: {
                CremaCard(padding: 16) {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("DRINK THIS ONE FIRST")
                                .font(.system(size: 10.5, weight: .semibold))
                                .tracking(0.9)
                                .foregroundStyle(CremaTheme.muted)
                            Text(bag.name)
                                .font(.system(size: 18, weight: .medium, design: .serif))
                                .foregroundStyle(CremaTheme.ink)
                            Text(bagSummary(bag))
                                .font(.caption)
                                .foregroundStyle(CremaTheme.muted)
                        }
                        Spacer()
                        let age = bag.daysOffRoast
                        CremaPill(text: (age != nil && age! > 21) ? "Past its peak" : "Open bag", style: .olive)
                    }
                }
            }
            .buttonStyle(.plain)
        }

        if let best = stats?.bestShot, (stats?.totalShots ?? 0) > 1 {
            NavigationLink {
                ShotDetailView(shot: best)
            } label: {
                CremaCard(padding: 16) {
                    HStack(spacing: 12) {
                        if let photo = best.photo {
                            CremaRemoteImage(relativePath: photo.thumbUrl)
                                .frame(width: 48, height: 48)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        } else {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(CremaTheme.creamDeep)
                                Image(systemName: "star.fill")
                                    .foregroundStyle(CremaTheme.copper)
                            }
                            .frame(width: 48, height: 48)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("BEST CUP YET")
                                .font(.system(size: 10.5, weight: .semibold))
                                .tracking(0.9)
                                .foregroundStyle(CremaTheme.muted)
                            Text(best.beanName ?? best.method.capitalized)
                                .font(.system(size: 17, weight: .medium, design: .serif))
                                .foregroundStyle(CremaTheme.ink)
                            Text(shotMeta(best))
                                .font(.caption)
                                .foregroundStyle(CremaTheme.muted)
                                .monospacedDigit()
                        }
                        Spacer()
                        if let r = best.rating {
                            CremaPill(text: "\(r)/5", style: .clay)
                        }
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var oldestOpenBag: Bean? {
        store.activeBeans
            .filter { ($0.bagSizeG ?? 0) > 0 && ($0.shotsLeft ?? 1) > 0 }
            .sorted { a, b in
                switch (a.daysOffRoast, b.daysOffRoast) {
                case let (x?, y?): return x > y
                case (_?, nil): return true
                case (nil, _?): return false
                case (nil, nil): return (a.shotsLeft ?? 0) < (b.shotsLeft ?? 0)
                }
            }
            .first
    }

    private func bagSummary(_ bag: Bean) -> String {
        var bits: [String] = []
        if !bag.roaster.isEmpty { bits.append(bag.roaster) }
        if let days = bag.daysOffRoast {
            bits.append(days == 0 ? "roasted today" : "\(days) days off roast")
        }
        if let rem = bag.remainingG {
            var leftStr = "\(Int(rem.rounded()))g left"
            if let shots = bag.shotsLeft { leftStr += " · about \(shots) shots" }
            bits.append(leftStr)
        }
        return bits.joined(separator: " · ")
    }

    // MARK: - Website "Last Two Weeks" + "At a Glance"

    private func chartCard(stats: CremaStats) -> some View {
        let latestId = stats.series.last?.id
        let maxCount = max(1, stats.series.map(\.count).max() ?? 1)
        return CremaCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Last two weeks")
                            .font(.system(size: 18, weight: .medium, design: .serif))
                            .foregroundStyle(CremaTheme.ink)
                        Text("A quiet measure of your habit.")
                            .font(.caption)
                            .foregroundStyle(CremaTheme.muted)
                    }
                    Spacer()
                    CremaPill(text: "\(stats.weekShots) this week", style: .line)
                }

                Chart(stats.series) { point in
                    let isLatest = point.id == latestId
                    BarMark(
                        x: .value("Day", dayNumber(point.date)),
                        y: .value("Shots", point.count),
                        width: .ratio(0.62)
                    )
                    .foregroundStyle(
                        point.count == 0
                            ? CremaTheme.line
                            : (isLatest ? CremaTheme.copper : CremaTheme.copper.opacity(0.45))
                    )
                    .cornerRadius(4)
                }
                .chartYScale(domain: 0...maxCount)
                .chartXAxis {
                    AxisMarks(values: .automatic) { val in
                        AxisValueLabel()
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundStyle(CremaTheme.muted)
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) {
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.6))
                            .foregroundStyle(CremaTheme.line)
                        AxisValueLabel()
                            .font(.caption2)
                            .foregroundStyle(CremaTheme.muted)
                    }
                }
                .frame(height: 132)
            }
        }
    }

    private func atAGlanceCard(stats: CremaStats) -> some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("At a glance")
                        .font(.system(size: 18, weight: .medium, design: .serif))
                        .foregroundStyle(CremaTheme.ink)
                    Text("The notes that keep returning.")
                        .font(.caption)
                        .foregroundStyle(CremaTheme.muted)
                }

                if stats.topTags.isEmpty {
                    Text("Flavour tags will collect here as you log shots.")
                        .font(.caption)
                        .foregroundStyle(CremaTheme.muted)
                } else {
                    FlowTagLayout(spacing: 8) {
                        ForEach(stats.topTags) { t in
                            CremaPill(text: "\(t.tag) · \(t.count)", style: .cream)
                        }
                    }
                }

                Divider().overlay(CremaTheme.line)

                HStack(spacing: 12) {
                    avgRecipeCol("DOSE", stats.avgDose.map { "\(formatNum($0))g" } ?? "—")
                    avgRecipeCol("YIELD", stats.avgYield.map { "\(formatNum($0))g" } ?? "—")
                    avgRecipeCol("TIME", stats.avgTime.map { String(format: "%.1fs", $0) } ?? "—")
                }
            }
        }
    }

    private func avgRecipeCol(_ title: String, _ val: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 10.5, weight: .semibold))
                .tracking(0.8)
                .foregroundStyle(CremaTheme.muted)
            Text(val)
                .font(.system(size: 20, weight: .medium, design: .serif))
                .monospacedDigit()
                .foregroundStyle(CremaTheme.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Website-Matching Recent Cups

    private var recentShotsCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Recent cups")
                            .font(.system(size: 18, weight: .medium, design: .serif))
                            .foregroundStyle(CremaTheme.ink)
                        Text("Your last five pulls")
                            .font(.caption)
                            .foregroundStyle(CremaTheme.muted)
                    }
                    Spacer()
                    Button("See all") {
                        store.selectedTab = .history
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CremaTheme.copper)
                }

                ForEach(store.shots.prefix(5)) { shot in
                    NavigationLink {
                        ShotDetailView(shot: shot)
                    } label: {
                        HStack(spacing: 12) {
                            if let photo = shot.photo {
                                CremaRemoteImage(relativePath: photo.thumbUrl)
                                    .frame(width: 44, height: 44)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                            } else {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 10)
                                        .fill(CremaTheme.creamDeep)
                                    Image(systemName: shot.isCafe ? "storefront" : "cup.and.saucer.fill")
                                        .foregroundStyle(CremaTheme.copper)
                                }
                                .frame(width: 44, height: 44)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(shot.displayTitle)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(CremaTheme.ink)
                                    .lineLimit(1)
                                Text(shotMeta(shot))
                                    .font(.caption)
                                    .foregroundStyle(CremaTheme.muted)
                                    .monospacedDigit()
                                    .lineLimit(1)
                            }
                            Spacer()
                            if let r = shot.rating {
                                StarRatingDisplay(rating: r, size: 11)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .buttonStyle(.plain)

                    if shot.id != store.shots.prefix(5).last?.id {
                        Divider().overlay(CremaTheme.line)
                    }
                }
            }
        }
    }

    private var emptyWelcomeCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Ready for your first cup")
                    .font(.system(size: 18, weight: .medium, design: .serif))
                    .foregroundStyle(CremaTheme.ink)
                Text("Log an espresso or pour-over with dose, yield, and time to unlock live dial-in coaching and streaks.")
                    .font(.subheadline)
                    .foregroundStyle(CremaTheme.muted)
                Button {
                    store.openLog(prefill: LogPrefill())
                } label: {
                    Label("Log a shot", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .tint(CremaTheme.copper)
            }
        }
    }

    private func updateBanner(release: AppReleaseInfo) -> some View {
        CremaCard(padding: 14) {
            HStack(spacing: 12) {
                Image(systemName: "arrow.down.app.fill")
                    .font(.title2)
                    .foregroundStyle(CremaTheme.copper)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Crema v\(release.version) available")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CremaTheme.ink)
                    Text(release.notes ?? "New update ready in AltStore / SideStore.")
                        .font(.caption)
                        .foregroundStyle(CremaTheme.muted)
                }
                Spacer()
                Button("Update") {
                    if let s = store.latestRelease?.altstoreAddUrl, let url = URL(string: s),
                       UIApplication.shared.canOpenURL(url) {
                        UIApplication.shared.open(url)
                    } else if let s = store.latestRelease?.sidestoreAddUrl, let url = URL(string: s),
                              UIApplication.shared.canOpenURL(url) {
                        UIApplication.shared.open(url)
                    } else if let ipa = store.latestRelease?.ipaUrl, let url = URL(string: ipa) {
                        UIApplication.shared.open(url)
                    }
                }
                .font(.caption.weight(.semibold))
                .buttonStyle(.borderedProminent)
                .tint(CremaTheme.copper)
            }
        }
    }

    private func shotMeta(_ shot: Shot) -> String {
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

    private func dayNumber(_ iso: String) -> String {
        String(iso.split(separator: "-").last ?? "")
    }
}

private extension ISO8601DateFormatter {
    static var cremaTodayKey: String {
        let df = DateFormatter()
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }
}
