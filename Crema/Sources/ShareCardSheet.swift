import SwiftUI
import UIKit

// MARK: - Share Card Models & Exporter

enum ShareCardPalette {
    static let paper = Color(red: 0.961, green: 0.933, blue: 0.890) // #F5EEE3
    static let face = Color(red: 1.000, green: 0.988, blue: 0.969)  // #FFFCF7
    static let ink = Color(red: 0.169, green: 0.106, blue: 0.071)   // #2B1B12
    static let soft = Color(red: 0.345, green: 0.271, blue: 0.212)  // #584536
    static let muted = Color(red: 0.486, green: 0.420, blue: 0.361) // #7C6B5C
    static let line = Color(red: 0.886, green: 0.847, blue: 0.788)  // #E2D8C9
    static let clay = Color(red: 0.694, green: 0.333, blue: 0.184)  // #B1552F
    static let wash = Color(red: 0.929, green: 0.886, blue: 0.820)  // #EDE2D1
    static let track = Color(red: 0.910, green: 0.867, blue: 0.796) // #E8DDCB
}

struct ShotShareCardView: View {
    let shot: Shot
    let photo: UIImage?
    let hostLabel: String

    var body: some View {
        ZStack {
            ShareCardPalette.paper

            VStack(alignment: .leading, spacing: 0) {
                // Header
                HStack {
                    Text("CREMA")
                        .font(.system(size: 22, weight: .semibold))
                        .tracking(7)
                        .foregroundStyle(ShareCardPalette.ink)
                    Spacer()
                    Text(shortDateText)
                        .font(.system(size: 20, weight: .regular))
                        .tracking(4)
                        .foregroundStyle(ShareCardPalette.muted)
                }
                .padding(.bottom, 26)

                Rectangle().fill(ShareCardPalette.line).frame(height: 2)
                    .padding(.bottom, 34)

                // Photo or coffee rings
                ZStack {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(ShareCardPalette.wash)
                    if let photo {
                        Color.clear
                            .overlay(
                                Image(uiImage: photo)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            )
                            .clipped()
                    } else {
                        ZStack {
                            ForEach([140.0, 240.0, 340.0, 440.0], id: \.self) { size in
                                Circle()
                                    .stroke(ShareCardPalette.ink.opacity(0.10), lineWidth: 2)
                                    .frame(width: size, height: size)
                            }
                            Circle()
                                .fill(ShareCardPalette.clay.opacity(0.62))
                                .frame(width: 14, height: 14)
                        }
                    }
                }
                .frame(width: 864, height: 520)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(ShareCardPalette.line, lineWidth: 2)
                )
                .padding(.bottom, 36)

                // Title
                Text(shot.displayTitle)
                    .font(.system(size: 56, weight: .semibold, design: .serif))
                    .foregroundStyle(ShareCardPalette.ink)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding(.bottom, 10)

                // Meta + Stars
                HStack {
                    Text(metaLine)
                        .font(.system(size: 20, weight: .regular))
                        .tracking(2.5)
                        .foregroundStyle(ShareCardPalette.muted)
                        .lineLimit(1)
                    Spacer()
                    if let r = shot.rating, r > 0 {
                        HStack(spacing: 6) {
                            ForEach(1...5, id: \.self) { n in
                                Image(systemName: n <= r ? "star.fill" : "star")
                                    .font(.system(size: 22))
                                    .foregroundStyle(ShareCardPalette.clay)
                            }
                        }
                    }
                }
                .padding(.bottom, 26)

                Rectangle().fill(ShareCardPalette.line).frame(height: 2)
                    .padding(.bottom, 26)

                // Metrics strip
                HStack(alignment: .top, spacing: 18) {
                    ForEach(metricCells, id: \.0) { cell in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(cell.0)
                                .font(.system(size: 16, weight: .regular))
                                .tracking(2.2)
                                .foregroundStyle(ShareCardPalette.muted)
                            Text(cell.1)
                                .font(.system(size: metricCells.count > 4 ? 38 : 44, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(ShareCardPalette.ink)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.bottom, 28)

                // Taste meters OR quote
                Group {
                    if !tasteMeters.isEmpty {
                        VStack(spacing: 12) {
                            ForEach(tasteMeters, id: \.0) { pair in
                                HStack(spacing: 16) {
                                    Text(pair.0)
                                        .font(.system(size: 17))
                                        .foregroundStyle(ShareCardPalette.muted)
                                        .frame(width: 120, alignment: .leading)
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(ShareCardPalette.track)
                                            Capsule()
                                                .fill(ShareCardPalette.clay)
                                                .frame(width: max(10, geo.size.width * CGFloat(pair.1) / 5.0))
                                        }
                                    }
                                    .frame(height: 10)
                                    Text("\(pair.1)")
                                        .font(.system(size: 17, weight: .semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(ShareCardPalette.ink)
                                        .frame(width: 24, alignment: .trailing)
                                }
                            }
                        }
                    } else if !shot.tastingNotes.isEmpty {
                        Text("“\(shot.tastingNotes)”")
                            .font(.system(size: 25, design: .serif))
                            .italic()
                            .foregroundStyle(ShareCardPalette.soft)
                            .lineLimit(3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        Spacer(minLength: 10)
                    }
                }

                Spacer(minLength: 16)

                Rectangle().fill(ShareCardPalette.line).frame(height: 2)
                    .padding(.bottom, 20)

                // Footer
                HStack {
                    Text(footerDateText)
                        .font(.system(size: 16))
                        .foregroundStyle(ShareCardPalette.muted)
                    Spacer()
                    Text(hostLabel.uppercased())
                        .font(.system(size: 16))
                        .tracking(3)
                        .foregroundStyle(ShareCardPalette.muted)
                }
            }
            .padding(68)
            .frame(width: 1000, height: 1270)
            .background(ShareCardPalette.face)
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(ShareCardPalette.line, lineWidth: 2)
            )
        }
        .frame(width: 1080, height: 1350)
    }

    private var shortDateText: String {
        guard let d = shot.brewedDate else { return "" }
        let df = DateFormatter()
        df.dateFormat = "dd MMM yyyy"
        return df.string(from: d).uppercased()
    }

    private var footerDateText: String {
        guard let d = shot.brewedDate else { return "" }
        return d.formatted(date: .abbreviated, time: .shortened)
    }

    private var metaLine: String {
        var bits = [shot.method.capitalized]
        if shot.isCafe && !shot.cafeName.isEmpty { bits.append(shot.cafeName) }
        if let r = shot.beanRoaster, !r.isEmpty { bits.append(r) }
        if !shot.grind.isEmpty { bits.append("grind \(shot.grind)") }
        return bits.joined(separator: "  ·  ").uppercased()
    }

    private var metricCells: [(String, String)] {
        var out: [(String, String)] = []
        if let d = shot.doseG { out.append(("DOSE", formatOne(d) + " g")) }
        if let y = shot.yieldG { out.append(("YIELD", formatOne(y) + " g")) }
        if let t = shot.timeS { out.append(("TIME", formatOne(t) + "s")) }
        if let r = shot.ratioText { out.append(("RATIO", r)) }
        if let ey = shot.ey {
            out.append(("EXTRACTION", formatOne(ey) + "%"))
        } else if let tds = shot.tds, let d = shot.doseG, let y = shot.yieldG, d > 0 {
            out.append(("EXTRACTION", "~\(formatOne(tds * y / d))%"))
        }
        if out.isEmpty { out.append(("METHOD", shot.method.capitalized)) }
        return out
    }

    private var tasteMeters: [(String, Int)] {
        [
            ("Acidity", shot.acidity),
            ("Body", shot.body),
            ("Sweetness", shot.sweetness),
            ("Bitterness", shot.bitterness),
            ("Aftertaste", shot.aftertaste),
        ].compactMap { pair in
            guard let v = pair.1, v > 0 else { return nil }
            return (pair.0, v)
        }
    }

    private func formatOne(_ v: Double) -> String {
        v.truncatingRemainder(dividingBy: 1) == 0 ? "\(Int(v))" : String(format: "%.1f", v)
    }
}

struct MonthRecapSummary: Identifiable {
    let key: String
    let date: Date
    let count: Int
    let cafeCount: Int
    let beanCount: Int
    let avgRating: Double?
    let topBean: String?
    let topTags: [String]
    let bestShot: Shot?

    var id: String { key }

    static func buildMonths(from shots: [Shot]) -> [MonthRecapSummary] {
        let keyFmt = DateFormatter()
        keyFmt.dateFormat = "yyyy-MM"
        let grouped = Dictionary(grouping: shots) { shot -> String in
            guard let d = shot.brewedDate else { return "" }
            return keyFmt.string(from: d)
        }
        return grouped.keys
            .filter { !$0.isEmpty }
            .sorted(by: >)
            .compactMap { key -> MonthRecapSummary? in
                guard let list = grouped[key], let monthDate = keyFmt.date(from: key) else { return nil }
                let home = list.filter { !$0.isCafe }
                let rated = home.compactMap { $0.rating }
                var beanCounts: [String: Int] = [:]
                var tagCounts: [String: Int] = [:]
                for s in home {
                    if let b = s.beanName, !b.isEmpty { beanCounts[b, default: 0] += 1 }
                    for t in s.flavorTags { tagCounts[t, default: 0] += 1 }
                }
                let topBean = beanCounts.max(by: { $0.value < $1.value })?.key
                let topTags = tagCounts.sorted(by: { $0.value > $1.value }).prefix(3).map(\.key)
                let best = home.filter { $0.rating != nil }
                    .sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
                    .first
                let avg = rated.isEmpty ? nil : Double(rated.reduce(0, +)) / Double(rated.count)
                return MonthRecapSummary(
                    key: key,
                    date: monthDate,
                    count: list.count,
                    cafeCount: list.count - home.count,
                    beanCount: beanCounts.count,
                    avgRating: avg,
                    topBean: topBean,
                    topTags: Array(topTags),
                    bestShot: best
                )
            }
    }
}

struct RecapShareCardView: View {
    let summary: MonthRecapSummary
    let hostLabel: String

    var body: some View {
        ZStack {
            ShareCardPalette.paper

            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("CREMA")
                        .font(.system(size: 22, weight: .semibold))
                        .tracking(7)
                        .foregroundStyle(ShareCardPalette.ink)
                    Spacer()
                    Text("MONTH IN REVIEW")
                        .font(.system(size: 20, weight: .regular))
                        .tracking(4)
                        .foregroundStyle(ShareCardPalette.muted)
                }
                .padding(.bottom, 26)

                Rectangle().fill(ShareCardPalette.line).frame(height: 2)
                    .padding(.bottom, 40)

                Text(monthTitle)
                    .font(.system(size: 70, weight: .semibold, design: .serif))
                    .foregroundStyle(ShareCardPalette.ink)
                Text(yearTitle)
                    .font(.system(size: 26))
                    .foregroundStyle(ShareCardPalette.muted)
                    .padding(.bottom, 26)

                HStack(alignment: .firstTextBaseline, spacing: 24) {
                    Text("\(summary.count)")
                        .font(.system(size: 168, weight: .semibold, design: .serif))
                        .foregroundStyle(ShareCardPalette.clay)
                    Text(summary.count == 1 ? "shot logged" : "shots logged")
                        .font(.system(size: 28))
                        .foregroundStyle(ShareCardPalette.ink)
                }
                .padding(.bottom, 30)

                Rectangle().fill(ShareCardPalette.line).frame(height: 2)
                    .padding(.bottom, 32)

                HStack(spacing: 24) {
                    recapCell("AVERAGE SCORE", summary.avgRating.map { String(format: "%.1f / 5", $0) } ?? "—")
                    recapCell("CAFÉ VISITS", "\(summary.cafeCount)")
                    recapCell("DIFFERENT BEANS", "\(summary.beanCount)")
                }
                .padding(.bottom, 34)

                Rectangle().fill(ShareCardPalette.line).frame(height: 2)
                    .padding(.bottom, 36)

                Text("MOST BREWED")
                    .font(.system(size: 16))
                    .tracking(3)
                    .foregroundStyle(ShareCardPalette.muted)
                    .padding(.bottom, 8)
                Text(summary.topBean ?? "No bean recorded")
                    .font(.system(size: 48, weight: .semibold, design: .serif))
                    .foregroundStyle(ShareCardPalette.ink)
                    .lineLimit(2)
                    .padding(.bottom, 32)

                Text("FLAVOUR OF THE MONTH")
                    .font(.system(size: 16))
                    .tracking(3)
                    .foregroundStyle(ShareCardPalette.muted)
                    .padding(.bottom, 8)
                Text(summary.topTags.isEmpty ? "Nothing tagged yet" : summary.topTags.joined(separator: "  ·  "))
                    .font(.system(size: 26))
                    .foregroundStyle(ShareCardPalette.ink)
                    .padding(.bottom, 32)

                if let best = summary.bestShot, let rating = best.rating {
                    Text("BEST CUP")
                        .font(.system(size: 16))
                        .tracking(3)
                        .foregroundStyle(ShareCardPalette.muted)
                        .padding(.bottom, 6)
                    Text(best.displayTitle)
                        .font(.system(size: 36, weight: .semibold, design: .serif))
                        .foregroundStyle(ShareCardPalette.ink)
                        .lineLimit(1)
                    HStack(spacing: 6) {
                        ForEach(1...5, id: \.self) { n in
                            Image(systemName: n <= rating ? "star.fill" : "star")
                                .font(.system(size: 22))
                                .foregroundStyle(ShareCardPalette.clay)
                        }
                    }
                    .padding(.top, 6)
                }

                Spacer(minLength: 16)

                Rectangle().fill(ShareCardPalette.line).frame(height: 2)
                    .padding(.bottom, 20)

                HStack {
                    Text(monthRangeFooter)
                        .font(.system(size: 16))
                        .tracking(3)
                        .foregroundStyle(ShareCardPalette.muted)
                    Spacer()
                    Text(hostLabel.uppercased())
                        .font(.system(size: 16))
                        .tracking(3)
                        .foregroundStyle(ShareCardPalette.muted)
                }
            }
            .padding(68)
            .frame(width: 1000, height: 1270)
            .background(ShareCardPalette.face)
            .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 30, style: .continuous)
                    .stroke(ShareCardPalette.line, lineWidth: 2)
            )
        }
        .frame(width: 1080, height: 1350)
    }

    private func recapCell(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.system(size: 16))
                .tracking(2)
                .foregroundStyle(ShareCardPalette.muted)
            Text(value)
                .font(.system(size: 44, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(ShareCardPalette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var monthTitle: String {
        let df = DateFormatter()
        df.dateFormat = "LLLL"
        return df.string(from: summary.date).uppercased()
    }

    private var yearTitle: String {
        let df = DateFormatter()
        df.dateFormat = "yyyy"
        return df.string(from: summary.date)
    }

    private var monthRangeFooter: String {
        let range = Calendar.current.range(of: .day, in: .month, for: summary.date)
        let days = range?.count ?? 30
        let df = DateFormatter()
        df.dateFormat = "MMMM"
        return "1–\(days) \(df.string(from: summary.date).uppercased())"
    }
}

// MARK: - Interactive Share Sheets

struct ShotShareSheet: View {
    @Environment(\.dismiss) private var dismiss
    let shot: Shot

    @State private var loadedPhoto: UIImage?
    @State private var renderedImage: UIImage?
    @State private var showActivitySheet = false

    private var hostLabel: String {
        AppSettings.shared.baseURL.host ?? "crema"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CremaTheme.cream.ignoresSafeArea()

                VStack(spacing: 16) {
                    if let renderedImage {
                        Image(uiImage: renderedImage)
                            .resizable()
                            .aspectRatio(1080.0 / 1350.0, contentMode: .fit)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
                            .padding(.horizontal, 16)
                    } else {
                        Spacer()
                        ProgressView("Rendering card…")
                            .tint(CremaTheme.copper)
                        Spacer()
                    }

                    if let renderedImage {
                        Button {
                            showActivitySheet = true
                        } label: {
                            Label("Share or Save Card", systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(CremaTheme.copper)
                                .foregroundStyle(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 16)
            }
            .navigationTitle("Share Shot")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                if let url = shot.photo?.url,
                   let data = try? await CremaAPIClient.shared.fetchImageData(relativePath: url),
                   let img = UIImage(data: data) {
                    loadedPhoto = img
                }
                renderCard()
            }
            .sheet(isPresented: $showActivitySheet) {
                if let renderedImage {
                    ShareActivityController(items: [renderedImage])
                }
            }
        }
    }

    @MainActor
    private func renderCard() {
        let renderer = ImageRenderer(content: ShotShareCardView(shot: shot, photo: loadedPhoto, hostLabel: hostLabel))
        renderer.scale = 1.0
        renderedImage = renderer.uiImage
    }
}

struct MonthRecapSheet: View {
    @EnvironmentObject private var store: CremaStore
    @Environment(\.dismiss) private var dismiss

    @State private var index = 0
    @State private var renderedImage: UIImage?
    @State private var showActivitySheet = false

    private var months: [MonthRecapSummary] {
        MonthRecapSummary.buildMonths(from: store.shots)
    }

    private var hostLabel: String {
        AppSettings.shared.baseURL.host ?? "crema"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CremaTheme.cream.ignoresSafeArea()

                VStack(spacing: 14) {
                    if months.isEmpty {
                        Spacer()
                        Text("Log a shot first — a recap needs a month to look back on.")
                            .font(.subheadline)
                            .foregroundStyle(CremaTheme.muted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 28)
                        Spacer()
                    } else {
                        if let renderedImage {
                            Image(uiImage: renderedImage)
                                .resizable()
                                .aspectRatio(1080.0 / 1350.0, contentMode: .fit)
                                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                                .shadow(color: .black.opacity(0.14), radius: 14, y: 6)
                                .padding(.horizontal, 16)
                        } else {
                            Spacer()
                            ProgressView("Rendering recap…")
                                .tint(CremaTheme.copper)
                            Spacer()
                        }

                        HStack(spacing: 12) {
                            Button {
                                if index < months.count - 1 {
                                    index += 1
                                    renderCurrent()
                                }
                            } label: {
                                Label("Earlier", systemImage: "chevron.left")
                            }
                            .disabled(index >= months.count - 1)
                            .buttonStyle(.bordered)
                            .tint(CremaTheme.ink)

                            Button {
                                if index > 0 {
                                    index -= 1
                                    renderCurrent()
                                }
                            } label: {
                                Label("Later", systemImage: "chevron.right")
                            }
                            .disabled(index <= 0)
                            .buttonStyle(.bordered)
                            .tint(CremaTheme.ink)

                            Spacer()

                            if renderedImage != nil {
                                Button {
                                    showActivitySheet = true
                                } label: {
                                    Label("Share", systemImage: "square.and.arrow.up")
                                        .fontWeight(.semibold)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(CremaTheme.copper)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }
                .padding(.vertical, 14)
            }
            .navigationTitle("Month in Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                renderCurrent()
            }
            .sheet(isPresented: $showActivitySheet) {
                if let renderedImage {
                    ShareActivityController(items: [renderedImage])
                }
            }
        }
    }

    @MainActor
    private func renderCurrent() {
        guard months.indices.contains(index) else { return }
        let renderer = ImageRenderer(content: RecapShareCardView(summary: months[index], hostLabel: hostLabel))
        renderer.scale = 1.0
        renderedImage = renderer.uiImage
    }
}

struct ShareActivityController: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
