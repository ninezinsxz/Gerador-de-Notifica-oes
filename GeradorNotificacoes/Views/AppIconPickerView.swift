import SwiftUI

struct AppIconPickerView: View {
    let activeIcon: AppIconOption
    let isChangingIcon: Bool
    let feedback: String?
    let onSelect: (AppIconOption) -> Void

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
    ]

    var body: some View {
        SectionCard(title: "Ícone da notificação (lado esquerdo)", systemImage: "app.badge") {
            Text("Toque em um ícone para trocar o ícone do app. As notificações reais usam esse mesmo ícone à esquerda.")
                .font(.caption)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(AppIconOption.all) { option in
                    Button {
                        onSelect(option)
                    } label: {
                        VStack(spacing: 8) {
                            Image(option.previewAssetName)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 62, height: 62)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(activeIcon == option ? Color.accentColor : Color.clear, lineWidth: 3)
                                }
                            Text(option.title)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(activeIcon == option ? Color.accentColor : Color.primary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .disabled(isChangingIcon)
                }
            }

            if isChangingIcon {
                Text("Trocando o ícone...")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if let feedback {
                Text(feedback)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Ícone atual: \(activeIcon.title)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
