import SwiftUI
import UserNotifications

struct PermissionBannerView: View {
    let status: UNAuthorizationStatus
    let onRequest: () -> Void
    let onOpenSettings: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: iconName)
                .font(.title3)
                .foregroundStyle(iconColor)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if status == .notDetermined {
                    Button("Solicitar permissão", action: onRequest)
                        .buttonStyle(.borderedProminent)
                } else if status == .denied {
                    Button("Abrir Ajustes", action: onOpenSettings)
                        .buttonStyle(.borderedProminent)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(backgroundColor, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var title: String {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return "Notificações autorizadas"
        case .denied:
            return "Notificações desativadas"
        case .notDetermined:
            return "Permissão de notificações"
        @unknown default:
            return "Status das notificações"
        }
    }

    private var message: String {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return "Os avisos são notificações nativas do iPhone. Funcionam offline e também com a tela bloqueada."
        case .denied:
            return "O iPhone bloqueou os avisos deste app. Toque em Abrir Ajustes, ative as notificações e volte para continuar."
        case .notDetermined:
            return "Autorize as notificações para receber os avisos reais na tela bloqueada, sem o rótulo de site."
        @unknown default:
            return "Confira o status das notificações nos Ajustes do iPhone."
        }
    }

    private var iconName: String {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return "checkmark.seal.fill"
        case .denied:
            return "bell.slash.fill"
        default:
            return "bell.badge.fill"
        }
    }

    private var iconColor: Color {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return .green
        case .denied:
            return .red
        default:
            return .orange
        }
    }

    private var backgroundColor: Color {
        switch status {
        case .authorized, .provisional, .ephemeral:
            return Color.green.opacity(0.12)
        case .denied:
            return Color.red.opacity(0.12)
        default:
            return Color.orange.opacity(0.14)
        }
    }
}
