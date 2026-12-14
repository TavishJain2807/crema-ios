import Charts
import SwiftUI

struct DashboardView: View {
    @EnvironmentObject private var store: CremaStore

    var body: some View {
        NavigationStack {
            ZStack {
                CremaTheme.cream.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        headerGreeting

                        if store.hasNewerRelease, let ios = store.latestRelease?.ios {
                            updateBanner(release: ios)
                        }

                        if let stats = store.stats {
                            metricGrid(stats: stats)
                            activityChartCard(stats: stats)
                        }

                        if let lastHome = store.shots.first(where: { !$0.isCafe }) {
                            pullAgainCard(shot: lastHome)
                        }

                        if !store.activeBeans.isEmpty {
                            activeBagsCard
                        }

                        if !store.shots.isEmpty {
                            recentShotsCard
                        } else if !store.isRefreshing {
                            emptyWelcomeCard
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
                    Text("Crema")
                        .font(.system(size: 19, weight: .semibold, design: .serif))
                        .foregroundStyle(CremaTheme.ink)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        store.openLog(prefill: LogPrefill())
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(CremaTheme.copper)
                    }
                    .accessibilityLabel("Log a shot")
                }
            }
        }
    }

    private var headerGreeting: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingLine)
                .font(.system(size: 28, weight: .semibold, design: .serif))
                .foregroundStyle(CremaTheme.ink)
            Text("Your coffee, lately.")
                .font(.subheadline)
                .foregroundStyle(CremaTheme.muted)
        }
        .padding(.top, 6)
    }

    private var greetingLine: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let first = store.user?.name.components(separatedBy: " ").first ?? ""
        let timeWord: String
        if hour < 12 { timeWord = "Good morning" }
        else if hour < 17 { timeWord = "Good afternoon" }
        else { timeWord = "Good evening" }
        return first.isEmpty ? timeWord : "\(timeWord), \(first)"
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
                    Text(release.notes ?? "New update ready in SideStore.")
                        .font(.caption)
                        .foregroundStyle(CremaTheme.muted)
                }
                Spacer()
                Button("Update") {
                    if let s = store.latestRelease?.sidestoreAddUrl, let url = URL(string: s),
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

    private func metricGrid(stats: CremaStats) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            statTile(
                title: "STREAK",
                value: "\(stats.streak.current)d",
                sub: "Best \(stats.streak.longest) days",
                accent: stats.streak.current > 0
            )
            statTile(
                title: "THIS WEEK",
                value: "\(stats.weekShots)",
                sub: "\(stats.totalShots) home total"
            )
            statTile(
                title: "AVG RECIPE",
                value: stats.avgDose != nil && stats.avgYield != nil
                    ? "\(Int(stats.avgDose!.rounded()))→\(Int(stats.avgYield!.rounded()))g"
                    : "—",
                sub: stats.avgTime != nil ? String(format: "%.1fs avg pull", stats.avgTime!) : "Log shots for avg"
            )
            statTile(
                title: "AVG RATING",
                value: stats.avgRating != nil ? String(format: "%.1f ★", stats.avgRating!) : "—",
                sub: "\(stats.beanCount) active bean\(stats.beanCount == 1 ? "" : "s")"
            )
        }
    }

    private func statTile(title: String, value: String, sub: String, accent: Bool = false) -> some View {
        CremaCard(padding: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(0.8)
                    .foregroundStyle(CremaTheme.muted)
                Text(value)
                    .font(.system(size: 24, weight: .semibold, design: .serif))
                    .monospacedDigit()
                    .foregroundStyle(accent ? CremaTheme.copper : CremaTheme.ink)
                Text(sub)
                    .font(.caption)
                    .foregroundStyle(CremaTheme.muted)
                    .lineLimit(1)
            }
        }
    }

    private func activityChartCard(stats: CremaStats) -> some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Last 14 days")
                            .font(.headline)
                            .foregroundStyle(CremaTheme.ink)
                        Text("Home pulls per day")
                            .font(.caption)
                            .foregroundStyle(CremaTheme.muted)
                    }
                    Spacer()
                    if let fav = stats.favoriteBean {
                        Text(fav.name)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(CremaTheme.copper)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(CremaTheme.copper.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }

                Chart(stats.series) { point in
                    BarMark(
                        x: .value("Day", shortDay(point.date)),
                        y: .value("Shots", point.count)
                    )
                    .foregroundStyle(point.count > 0 ? CremaTheme.copper : CremaTheme.creamDeep)
                    .cornerRadius(4)
                }
                .chartYAxis {
                    AxisMarks(position: .leading, values: .automatic(desiredCount: 3))
                }
                .chartXAxis {
                    AxisMarks(values: .stride(by: 3))
                }
                .frame(height: 130)
            }
        }
    }

    private func pullAgainCard(shot: Shot) -> some View {
        CremaCard {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("LAST DIAL-IN")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.8)
                        .foregroundStyle(CremaTheme.muted)
                    Text(shot.displayTitle)
                        .font(.headline)
                        .foregroundStyle(CremaTheme.ink)
                    Text(summaryLine(for: shot))
                        .font(.caption)
                        .foregroundStyle(CremaTheme.inkSoft)
                        .monospacedDigit()
                }
                Spacer()
                Button {
                    store.hapticTap()
                    store.openLog(prefill: LogPrefill(fromShotId: shot.id))
                } label: {
                    Label("Pull again", systemImage: "arrow.triangle.2.circlepath")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderedProminent)
                .tint(CremaTheme.copper)
            }
        }
    }

    private var activeBagsCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Bean cellar")
                        .font(.headline)
                        .foregroundStyle(CremaTheme.ink)
                    Spacer()
                    Button("See all") {
                        store.selectedTab = .beans
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CremaTheme.copper)
                }

                ForEach(store.activeBeans.prefix(3)) { bean in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(bean.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(CremaTheme.ink)
                                if !bean.roaster.isEmpty || bean.roastAgeBadge != nil {
                                    Text([bean.roaster, bean.roastAgeBadge].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: " · "))
                                        .font(.caption)
                                        .foregroundStyle(CremaTheme.muted)
                                }
                            }
                            Spacer()
                            if let left = bean.remainingG, let shotsLeft = bean.shotsLeft {
                                Text("\(Int(left.rounded()))g · ~\(shotsLeft) left")
                                    .font(.caption.weight(.medium))
                                    .monospacedDigit()
                                    .foregroundStyle(shotsLeft <= 3 ? CremaTheme.warnAmber : CremaTheme.inkSoft)
                            }
                        }

                        if let size = bean.bagSizeG, size > 0, let rem = bean.remainingG {
                            ProgressView(value: max(0, min(1, rem / size)))
                                .tint(rem / size < 0.2 ? CremaTheme.warnAmber : CremaTheme.copper)
                        }
                    }
                    if bean.id != store.activeBeans.prefix(3).last?.id {
                        Divider().overlay(CremaTheme.line)
                    }
                }
            }
        }
    }

    private var recentShotsCard: some View {
        CremaCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Recent cups")
                        .font(.headline)
                        .foregroundStyle(CremaTheme.ink)
                    Spacer()
                    Button("History") {
                        store.selectedTab = .history
                    }
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(CremaTheme.copper)
                }

                ForEach(store.shots.prefix(4)) { shot in
                    Button {
                        store.selectedTab = .history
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
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(CremaTheme.ink)
                                    .lineLimit(1)
                                Text(summaryLine(for: shot))
                                    .font(.caption)
                                    .foregroundStyle(CremaTheme.muted)
                                    .lineLimit(1)
                            }
                            Spacer()
                            if let r = shot.rating {
                                StarRatingDisplay(rating: r, size: 11)
                            }
                        }
                    }
                    .buttonStyle(.plain)

                    if shot.id != store.shots.prefix(4).last?.id {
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
                    .font(.headline)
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

    private func summaryLine(for shot: Shot) -> String {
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

    private func shortDay(_ iso: String) -> String {
        let parts = iso.split(separator: "-")
        guard parts.count == 3 else { return iso }
        return "\(parts[1])/\(parts[2])"
    }
}
