import Foundation
import Intents
import UIKit
import UserNotifications

enum NotificationContentFactory {
    static func makeContent(
        title: String,
        subtitle: String,
        body: String,
        image: UIImage?,
        displayMode: DisplayMode
    ) async -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.threadIdentifier = "gerador-notificacoes"

        let trimmedSubtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedSubtitle.isEmpty {
            content.subtitle = trimmedSubtitle
        }

        switch displayMode {
        case .communicationAvatar:
            return await applyCommunicationAvatar(
                to: content,
                senderName: title,
                image: image
            )
        case .standardAttachment:
            if let image, let attachment = makeAttachment(from: image) {
                content.attachments = [attachment]
            }
            return content
        }
    }

    private static func applyCommunicationAvatar(
        to content: UNMutableNotificationContent,
        senderName: String,
        image: UIImage?
    ) async -> UNMutableNotificationContent {
        let displayName = senderName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "Gerador de Notificações"
            : senderName

        var avatar: INImage?
        if let image, let pngData = ImageProcessing.squarePNGData(from: image) {
            avatar = INImage(imageData: pngData)
        }

        var nameComponents = PersonNameComponents()
        nameComponents.nickname = displayName

        let sender = INPerson(
            personHandle: INPersonHandle(value: displayName, type: .unknown),
            nameComponents: nameComponents,
            displayName: displayName,
            image: avatar,
            contactIdentifier: nil,
            customIdentifier: "sender-\(displayName)",
            isMe: false,
            suggestionType: .none
        )

        let recipient = INPerson(
            personHandle: INPersonHandle(value: "destinatario", type: .unknown),
            nameComponents: nil,
            displayName: "Você",
            image: nil,
            contactIdentifier: nil,
            customIdentifier: "local-recipient",
            isMe: true,
            suggestionType: .none
        )

        let intent = INSendMessageIntent(
            recipients: [recipient],
            outgoingMessageType: .outgoingMessageText,
            content: content.body,
            speakableGroupName: nil,
            conversationIdentifier: "gerador-notificacoes",
            serviceName: nil,
            sender: sender,
            attachments: nil
        )

        let interaction = INInteraction(intent: intent, response: nil)
        interaction.direction = .incoming

        do {
            try await donate(interaction)
            let updated = try content.updating(from: intent)
            return (updated.mutableCopy() as? UNMutableNotificationContent) ?? content
        } catch {
            if let image, let attachment = makeAttachment(from: image) {
                content.attachments = [attachment]
            }
            return content
        }
    }

    private static func donate(_ interaction: INInteraction) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            interaction.donate { error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
    }

    private static func makeAttachment(from image: UIImage) -> UNNotificationAttachment? {
        guard let data = ImageProcessing.attachmentJPEGData(from: image) else { return nil }

        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("GeradorNotificacoes", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let fileURL = folder.appendingPathComponent("\(UUID().uuidString).jpg")
            try data.write(to: fileURL, options: .atomic)
            return try UNNotificationAttachment(
                identifier: UUID().uuidString,
                url: fileURL,
                options: [
                    UNNotificationAttachmentOptionsThumbnailHiddenKey: false
                ]
            )
        } catch {
            return nil
        }
    }
}
