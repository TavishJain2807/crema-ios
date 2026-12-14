import PhotosUI
import SwiftUI
import UIKit

struct CremaCard<Content: View>: View {
    var padding: CGFloat = 16
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(CremaTheme.paper)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(CremaTheme.line, lineWidth: 1)
            )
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
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: contentMode)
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
                    .foregroundStyle(n <= rating ? CremaTheme.copper : CremaTheme.muted.opacity(0.35))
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
