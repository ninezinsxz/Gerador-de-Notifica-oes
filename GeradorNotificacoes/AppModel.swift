import Combine
import CoreTransferable
import PhotosUI
import SwiftUI
import UIKit
import UniformTypeIdentifiers
import UserNotifications

private struct GalleryImage: Transferable {
    let image: UIImage

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(importedContentType: .image) { data in
            guard let image = UIImage(data: data) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            return GalleryImage(image: image)
        }
    }
}

@MainActor
final class AppModel: ObservableObject {
    let scheduler = NotificationScheduler()

    @Published var senderTitle = "Minha Loja"
    @Published var subtitle = "Pagamento"
    @Published var message = "Venda aprovada! O pagamento foi confirmado."
    @Published var displayMode: DisplayMode = .standard
    @Published var showRightAttachment = false
    @Published var activeIcon: AppIconOption = .matching(alternateName: nil)
    @Published var iconFeedback: String?
    @Published var isChangingIcon = false
    @Published var initialDelay: InitialDelay = .agora
    @Published var quantityText = "5"
    @Published var intervalOption: IntervalOption = .twoSeconds
    @Published var customIntervalText = "3"
    @Published var previewEnabled = false
    @Published var previewPreset: PreviewPreset = .pix
    @Published var previewTitle = PreviewPreset.pix.defaultTitle
    @Published var previewMessage = PreviewPreset.pix.defaultMessage
    @Published var previewGapOption: PreviewGapOption = .fiveSeconds
    @Published var customPreviewGapText = "8"
    @Published var selectedPhotoItem: PhotosPickerItem?
    @Published var selectedImage: UIImage?
    @Published var alertMessage: String?
    @Published var isWorking = false

    private var cancellables = Set<AnyCancellable>()

    init() {
        scheduler.objectWillChange
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)

        scheduler.$lastErrorMessage
            .compactMap { $0 }
            .sink { [weak self] message in
                self?.alertMessage = message
            }
            .store(in: &cancellables)
    }

    var quantity: Int {
        max(1, Int(quantityText.filter(\.isNumber)) ?? 1)
    }

    var intervalSeconds: TimeInterval {
        if let preset = intervalOption.presetSeconds {
            return preset
        }
        return max(1, TimeInterval(Int(customIntervalText.filter(\.isNumber)) ?? 1))
    }

    var previewGapSeconds: TimeInterval {
        if let preset = previewGapOption.presetSeconds {
            return preset
        }
        return max(1, TimeInterval(Int(customPreviewGapText.filter(\.isNumber)) ?? 1))
    }

    var showsGalleryPicker: Bool {
        displayMode == .communicationAvatar || showRightAttachment
    }

    func start() {
        scheduler.start()
        refreshActiveIcon()
    }

    func handleBecameActive() async {
        refreshActiveIcon()
        await scheduler.refreshStatus()
        await scheduler.flushQueue()
    }

    func refreshActiveIcon() {
        activeIcon = .matching(alternateName: AppIconSwitcher.currentAlternateName)
    }

    func selectIcon(_ option: AppIconOption) async {
        guard option != activeIcon else { return }
        guard AppIconSwitcher.supportsAlternateIcons else {
            iconFeedback = "Este iPhone não liberou a troca de ícone. Reinstale o IPA e tente de novo."
            alertMessage = iconFeedback
            return
        }

        isChangingIcon = true
        defer { isChangingIcon = false }

        do {
            try await AppIconSwitcher.apply(option)
            refreshActiveIcon()
            iconFeedback = "Ícone atualizado. As próximas notificações usarão \(option.title.lowercased()) à esquerda."
        } catch {
            refreshActiveIcon()
            iconFeedback = "Não foi possível trocar o ícone: \(error.localizedDescription)"
            alertMessage = iconFeedback
        }
    }

    func applyPreviewPreset(_ preset: PreviewPreset) {
        previewPreset = preset
        if preset != .custom {
            previewTitle = preset.defaultTitle
            previewMessage = preset.defaultMessage
        }
    }

    func loadSelectedPhoto() async {
        guard let selectedPhotoItem else { return }
        do {
            if let picked = try? await selectedPhotoItem.loadTransferable(type: GalleryImage.self) {
                selectedImage = picked.image
                return
            }
            if let data = try await selectedPhotoItem.loadTransferable(type: Data.self),
               let image = UIImage(data: data) {
                selectedImage = image
            } else {
                alertMessage = "Não foi possível carregar a foto escolhida."
            }
        } catch {
            alertMessage = "Não foi possível carregar a foto escolhida."
        }
    }

    func clearImage() {
        selectedImage = nil
        selectedPhotoItem = nil
    }

    func requestPermission() async {
        _ = await scheduler.requestAuthorization()
    }

    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    func sendBatch() async {
        await enqueueCurrentPlan()
    }

    func scheduleNextBatch() async {
        await enqueueCurrentPlan()
    }

    func cancelPending() async {
        await scheduler.cancelAll()
    }

    func makePreviewPlan() -> (firstTitle: String, firstBody: String, secondTitle: String, secondBody: String)? {
        guard previewEnabled else { return nil }
        return (
            previewTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "1º aviso" : previewTitle,
            previewMessage,
            senderTitle,
            message
        )
    }

    private func enqueueCurrentPlan() async {
        isWorking = true
        defer { isWorking = false }

        let trimmedMessage = message.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTitle = senderTitle.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedTitle.isEmpty else {
            alertMessage = "Informe o remetente ou o título da notificação."
            return
        }
        guard !trimmedMessage.isEmpty else {
            alertMessage = "Informe a mensagem da notificação."
            return
        }
        guard (Int(quantityText.filter(\.isNumber)) ?? 0) >= 1 else {
            alertMessage = "Informe uma quantidade válida, maior que zero."
            return
        }
        if intervalOption == .custom {
            guard (Int(customIntervalText.filter(\.isNumber)) ?? 0) >= 1 else {
                alertMessage = "Informe um intervalo personalizado em segundos, maior que zero."
                return
            }
        }
        if previewEnabled && previewGapOption == .custom {
            guard (Int(customPreviewGapText.filter(\.isNumber)) ?? 0) >= 1 else {
                alertMessage = "Informe o intervalo da prévia em segundos, maior que zero."
                return
            }
        }
        if previewEnabled {
            let previewBody = previewMessage.trimmingCharacters(in: .whitespacesAndNewlines)
            let previewHeading = previewTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !previewHeading.isEmpty, !previewBody.isEmpty else {
                alertMessage = "Preencha o título e a mensagem da notificação prévia."
                return
            }
        }
        if showsGalleryPicker && selectedImage == nil {
            alertMessage = "Escolha uma foto da galeria para o avatar ou para a imagem à direita."
            return
        }

        await scheduler.refreshStatus()
        if scheduler.authorizationStatus == .notDetermined {
            let granted = await scheduler.requestAuthorization()
            if !granted {
                alertMessage = "Autorize as notificações para enviar os avisos neste iPhone."
                return
            }
        } else if scheduler.authorizationStatus == .denied {
            alertMessage = "As notificações estão desativadas. Abra os Ajustes do iPhone para permitir."
            return
        }

        let plan = buildPlan()
        await scheduler.enqueue(plan.payloads)
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func buildPlan() -> BatchPlan {
        let start = Date().addingTimeInterval(initialDelay.seconds)
        var payloads: [ScheduledPayload] = []
        let total = quantity

        for index in 0..<total {
            if previewEnabled {
                let cycle = intervalSeconds + previewGapSeconds
                let previewDate = start.addingTimeInterval(TimeInterval(index) * cycle)
                let mainDate = previewDate.addingTimeInterval(previewGapSeconds)
                payloads.append(
                    ScheduledPayload(
                        id: "previa-\(UUID().uuidString)",
                        fireDate: previewDate,
                        title: previewTitle,
                        subtitle: subtitle,
                        body: previewMessage,
                        image: selectedImage,
                        displayMode: displayMode,
                        attachImageOnRight: showRightAttachment
                    )
                )
                payloads.append(
                    ScheduledPayload(
                        id: "principal-\(UUID().uuidString)",
                        fireDate: mainDate,
                        title: senderTitle,
                        subtitle: subtitle,
                        body: message,
                        image: selectedImage,
                        displayMode: displayMode,
                        attachImageOnRight: showRightAttachment
                    )
                )
            } else {
                let mainDate = start.addingTimeInterval(TimeInterval(index) * intervalSeconds)
                payloads.append(
                    ScheduledPayload(
                        id: "principal-\(UUID().uuidString)",
                        fireDate: mainDate,
                        title: senderTitle,
                        subtitle: subtitle,
                        body: message,
                        image: selectedImage,
                        displayMode: displayMode,
                        attachImageOnRight: showRightAttachment
                    )
                )
            }
        }

        return BatchPlan(payloads: payloads, pairCount: total, usesPreview: previewEnabled)
    }
}
