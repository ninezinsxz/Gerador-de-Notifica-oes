import SwiftUI
import UIKit

struct NotificationPreviewCard: View {
    let heading: String
    let title: String
    let subtitle: String
    let message: String
    let galleryImage: UIImage?
    let appIconAssetName: String
    let displayMode: DisplayMode
    let showRightAttachment: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(heading)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(alignment: .top, spacing: 12) {
                leftIcon

                VStack(alignment: .leading, spacing: 3) {
                    HStack {
                        Text(title.isEmpty ? "Remetente" : title)
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                        Spacer()
                        Text("agora")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    if !subtitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text(subtitle)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Text(message.isEmpty ? "A mensagem aparece aqui." : message)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .lineLimit(3)
                }

                if showRightAttachment, let galleryImage {
                    Image(uiImage: galleryImage)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 42, height: 42)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                }
            }
            .padding(12)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
    }

    @ViewBuilder
    private var leftIcon: some View {
        if displayMode == .communicationAvatar, let galleryImage {
            Image(uiImage: galleryImage)
                .resizable()
                .scaledToFill()
                .frame(width: 38, height: 38)
                .clipShape(Circle())
        } else {
            Image(appIconAssetName)
                .resizable()
                .scaledToFill()
                .frame(width: 38, height: 38)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        }
    }
}
