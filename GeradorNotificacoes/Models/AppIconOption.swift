import Foundation

struct AppIconOption: Identifiable, Equatable {
    let id: String
    let title: String
    let alternateName: String?
    let previewAssetName: String

    static let all: [AppIconOption] = [
        AppIconOption(id: "principal", title: "Principal", alternateName: nil, previewAssetName: "PreviewAppIcon"),
        AppIconOption(id: "icone1", title: "Ícone 1", alternateName: "Icone1", previewAssetName: "PreviewIcone1"),
        AppIconOption(id: "icone2", title: "Ícone 2", alternateName: "Icone2", previewAssetName: "PreviewIcone2"),
        AppIconOption(id: "icone3", title: "Ícone 3", alternateName: "Icone3", previewAssetName: "PreviewIcone3"),
        AppIconOption(id: "icone4", title: "Ícone 4", alternateName: "Icone4", previewAssetName: "PreviewIcone4"),
        AppIconOption(id: "icone5", title: "Ícone 5", alternateName: "Icone5", previewAssetName: "PreviewIcone5"),
        AppIconOption(id: "icone6", title: "Ícone 6", alternateName: "Icone6", previewAssetName: "PreviewIcone6"),
    ]

    static func matching(alternateName: String?) -> AppIconOption {
        all.first(where: { $0.alternateName == alternateName }) ?? all[0]
    }
}
