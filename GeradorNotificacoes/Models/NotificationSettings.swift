import Foundation
import UIKit

enum DisplayMode: String, CaseIterable, Identifiable {
    case communicationAvatar
    case standardAttachment

    var id: String { rawValue }

    var title: String {
        switch self {
        case .communicationAvatar:
            return "Avatar personalizado"
        case .standardAttachment:
            return "Imagem anexa padrão"
        }
    }

    var detail: String {
        switch self {
        case .communicationAvatar:
            return "Tenta colocar a foto à esquerda do banner. A mesma foto também vai anexa, para aparecer mesmo se o iPhone não aplicar o avatar."
        case .standardAttachment:
            return "A foto aparece como miniatura no banner e, ao expandir, como imagem da notificação."
        }
    }
}

enum InitialDelay: String, CaseIterable, Identifiable {
    case agora
    case fiveSeconds
    case tenSeconds
    case thirtySeconds
    case oneMinute

    var id: String { rawValue }

    var seconds: TimeInterval {
        switch self {
        case .agora: return 2
        case .fiveSeconds: return 5
        case .tenSeconds: return 10
        case .thirtySeconds: return 30
        case .oneMinute: return 60
        }
    }

    var label: String {
        switch self {
        case .agora: return "Agora (2s)"
        case .fiveSeconds: return "5s"
        case .tenSeconds: return "10s"
        case .thirtySeconds: return "30s"
        case .oneMinute: return "1 min"
        }
    }
}

enum IntervalOption: String, CaseIterable, Identifiable {
    case oneSecond
    case twoSeconds
    case fiveSeconds
    case tenSeconds
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .oneSecond: return "1s"
        case .twoSeconds: return "2s"
        case .fiveSeconds: return "5s"
        case .tenSeconds: return "10s"
        case .custom: return "Personalizado"
        }
    }

    var presetSeconds: TimeInterval? {
        switch self {
        case .oneSecond: return 1
        case .twoSeconds: return 2
        case .fiveSeconds: return 5
        case .tenSeconds: return 10
        case .custom: return nil
        }
    }
}

enum PreviewGapOption: String, CaseIterable, Identifiable {
    case threeSeconds
    case fiveSeconds
    case tenSeconds
    case fifteenSeconds
    case thirtySeconds
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .threeSeconds: return "3s"
        case .fiveSeconds: return "5s"
        case .tenSeconds: return "10s"
        case .fifteenSeconds: return "15s"
        case .thirtySeconds: return "30s"
        case .custom: return "Personalizado"
        }
    }

    var presetSeconds: TimeInterval? {
        switch self {
        case .threeSeconds: return 3
        case .fiveSeconds: return 5
        case .tenSeconds: return 10
        case .fifteenSeconds: return 15
        case .thirtySeconds: return 30
        case .custom: return nil
        }
    }
}

enum PreviewPreset: String, CaseIterable, Identifiable {
    case pix
    case boleto
    case custom

    var id: String { rawValue }

    var label: String {
        switch self {
        case .pix: return "Pix gerado"
        case .boleto: return "Boleto gerado"
        case .custom: return "Personalizado"
        }
    }

    var defaultTitle: String {
        switch self {
        case .pix: return "Pix gerado"
        case .boleto: return "Boleto gerado"
        case .custom: return "Aviso prévio"
        }
    }

    var defaultMessage: String {
        switch self {
        case .pix: return "Seu Pix foi gerado e está aguardando pagamento."
        case .boleto: return "Seu boleto foi gerado e já está disponível."
        case .custom: return "Uma nova atualização será enviada em instantes."
        }
    }
}

struct ScheduledPayload: Identifiable {
    let id: String
    let fireDate: Date
    let title: String
    let subtitle: String
    let body: String
    let image: UIImage?
    let displayMode: DisplayMode
}

struct BatchPlan {
    let payloads: [ScheduledPayload]
    let pairCount: Int
    let usesPreview: Bool
}
