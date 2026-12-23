import PhotosUI
import SwiftUI
import UIKit

struct CremaCard<Content: View>: View {
    var padding: CGFloat = 16
    var stretchHeight: Bool = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, maxHeight: stretchHeight ? .infinity : nil, alignment: .topLeading)
            .background(CremaTheme.paper)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(CremaTheme.line, lineWidth: 1)
            )
            .shadow(color: Color(red: 0.169, green: 0.106, blue: 0.071).opacity(0.055), radius: 14, x: 0, y: 6)
    }
}

struct CremaPill: View {
    enum Style { case cream, clay, olive, line }

    let text: String
    var style: Style = .cream

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(bg)
            .foregroundStyle(fg)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .stroke(style == .line ? CremaTheme.line : .clear, lineWidth: 1)
            )
    }

    private var bg: Color {
        switch style {
        case .cream: return CremaTheme.cream
        case .clay: return CremaTheme.clayWash
        case .olive: return CremaTheme.oliveWash
        case .line: return .clear
        }
    }

    private var fg: Color {
        switch style {
        case .cream, .line: return CremaTheme.inkSoft
        case .clay: return CremaTheme.copper
        case .olive: return CremaTheme.olive
        }
    }
}

struct EspressoRippleRings: View {
    var body: some View {
        ZStack {
            Circle()
                .stroke(CremaTheme.espressoText.opacity(0.11), lineWidth: 1)
                .frame(width: 280, height: 280)
            Circle()
                .stroke(CremaTheme.espressoText.opacity(0.14), lineWidth: 1)
                .frame(width: 210, height: 210)
            Circle()
                .stroke(CremaTheme.heroClay.opacity(0.28), lineWidth: 1)
                .frame(width: 144, height: 144)
            Circle()
                .fill(CremaTheme.heroClay.opacity(0.11))
                .overlay(Circle().stroke(CremaTheme.heroClay.opacity(0.32), lineWidth: 1))
                .frame(width: 82, height: 82)
        }
        .allowsHitTesting(false)
    }
}

final class CremaImageCache {
    static let shared = NSCache<NSString, UIImage>()
}

struct CremaRemoteImage: View {
    let relativePath: String
    var contentMode: ContentMode = .fill

    @State private var image: UIImage?
    @State private var failed = false

    var body: some View {
        Group {
            if let image {
                Color.clear
                    .overlay(
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: contentMode)
                    )
                    .clipped()
                    .allowsHitTesting(false)
            } else if failed {
                ZStack {
                    CremaTheme.creamDeep
                    Image(systemName: "cup.and.saucer")
                        .foregroundStyle(CremaTheme.muted)
                }
            } else {
                ZStack {
                    CremaTheme.creamDeep
                    ProgressView()
                        .tint(CremaTheme.copper)
                }
            }
        }
        .clipped()
        .contentShape(Rectangle())
        .task(id: relativePath) {
            let key = NSString(string: relativePath)
            if let cached = CremaImageCache.shared.object(forKey: key) {
                self.image = cached
                return
            }
            do {
                let data = try await CremaAPIClient.shared.fetchImageData(relativePath: relativePath)
                if let uiImage = UIImage(data: data) {
                    CremaImageCache.shared.setObject(uiImage, forKey: key)
                    self.image = uiImage
                } else {
                    self.failed = true
                }
            } catch {
                self.failed = true
            }
        }
    }
}

struct StarRatingDisplay: View {
    let rating: Int
    var size: CGFloat = 12

    var body: some View {
        HStack(spacing: 2) {
            ForEach(1...5, id: \.self) { n in
                Image(systemName: n <= rating ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(n <= rating ? CremaTheme.copper : CremaTheme.muted.opacity(0.32))
            }
        }
    }
}

struct FlowTagLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            lineHeight = max(lineHeight, size.height)
            x += size.width + spacing
        }
        return CGSize(width: proposal.width ?? x, height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.maxX {
                x = bounds.minX
                y += lineHeight + spacing
                lineHeight = 0
            }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            lineHeight = max(lineHeight, size.height)
            x += size.width + spacing
        }
    }
}

struct CameraImagePicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    let onPick: (UIImage) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(dismiss: dismiss, onPick: onPick)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let dismiss: DismissAction
        let onPick: (UIImage) -> Void

        init(dismiss: DismissAction, onPick: @escaping (UIImage) -> Void) {
            self.dismiss = dismiss
            self.onPick = onPick
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage {
                onPick(img)
            }
            dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            dismiss()
        }
    }
}

struct BalanceRadarChart: View {
    let acidity: Int?
    let bodyScore: Int?
    let sweetness: Int?
    let bitterness: Int?
    let aftertaste: Int?

    private var axes: [(String, Int)] {
        [
            ("Acidity", acidity ?? 0),
            ("Body", bodyScore ?? 0),
            ("Sweetness", sweetness ?? 0),
            ("Bitterness", bitterness ?? 0),
            ("Aftertaste", aftertaste ?? 0),
        ]
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let radius = size * 0.28
            let n = axes.count

            ZStack {
                ForEach(1...5, id: \.self) { level in
                    Path { path in
                        for i in 0..<n {
                            let pt = point(index: i, count: n, center: center, r: radius * CGFloat(level) / 5.0)
                            if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                        }
                        path.closeSubpath()
                    }
                    .stroke(CremaTheme.line, lineWidth: 1)
                }

                Path { path in
                    for i in 0..<n {
                        path.move(to: center)
                        path.addLine(to: point(index: i, count: n, center: center, r: radius))
                    }
                }
                .stroke(CremaTheme.line, lineWidth: 1)

                Path { path in
                    for i in 0..<n {
                        let val = max(0.25, Double(axes[i].1))
                        let pt = point(index: i, count: n, center: center, r: radius * CGFloat(val) / 5.0)
                        if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                    }
                    path.closeSubpath()
                }
                .fill(CremaTheme.copper.opacity(0.24))

                Path { path in
                    for i in 0..<n {
                        let val = max(0.25, Double(axes[i].1))
                        let pt = point(index: i, count: n, center: center, r: radius * CGFloat(val) / 5.0)
                        if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
                    }
                    path.closeSubpath()
                }
                .stroke(CremaTheme.copper, style: StrokeStyle(lineWidth: 2, lineJoin: .round))

                ForEach(0..<n, id: \.self) { i in
                    let val = axes[i].1
                    if val > 0 {
                        let pt = point(index: i, count: n, center: center, r: radius * CGFloat(val) / 5.0)
                        Circle()
                            .fill(CremaTheme.copper)
                            .overlay(Circle().stroke(CremaTheme.paper, lineWidth: 1.5))
                            .frame(width: 7, height: 7)
                            .position(pt)
                    }
                    let lp = point(index: i, count: n, center: center, r: radius + 24)
                    Text(val > 0 ? "\(axes[i].0) · \(val)" : axes[i].0)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(CremaTheme.inkSoft)
                        .position(lp)
                }
            }
        }
        .frame(height: 220)
    }

    private func point(index: Int, count: Int, center: CGPoint, r: CGFloat) -> CGPoint {
        let angle = -CGFloat.pi / 2 + (2 * CGFloat.pi * CGFloat(index)) / CGFloat(count)
        return CGPoint(x: center.x + r * cos(angle), y: center.y + r * sin(angle))
    }
}
