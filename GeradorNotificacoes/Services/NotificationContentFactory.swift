import Foundation
import Intents
import UIKit
import UniformTypeIdentifiers
import UserNotifications

enum NotificationContentError: LocalizedError {
    case imageAttachmentFailed

    var errorDescription: String? {
        switch self {
        case .imageAttachmentFailed:
            return "Não foi possível anexar a foto escolhida na notificação."
        }
    }
}

enum NotificationContentFactory {
    static func makeContent(
        title: String,
        subtitle: String,
        body: String,
        image: UIImage?,
        displayMode: DisplayMode
    ) async throws -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.threadIdentifier = "gerador-notificacoes"

        let trimmedSubtitle = subtitle.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedSubtitle.isEmpty {
            content.subtitle = trimmedSubtitle
        }

        let prepared: UNMutableNotificationContent
        switch displayMode {
        case .communicationAvatar:
            prepared = await applyCommunicationAvatar(
                to: content,
                senderName: title,
                image: image
            )
        case .standardAttachment:
            prepared = content
        }

        // Always attach the chosen photo. Communication avatars depend on an
        // entitlement that many sideload signatures strip, and without the
        // attachment the banner keeps showing only the default app icon.
        if let image {
            guard let attachment = makeAttachment(from: image) else {
                throw NotificationContentError.imageAttachmentFailed
            }
            prepared.attachments = [attachment]
        }

        return prepared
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

        let sender = INPerson(
            personHandle: INPersonHandle(value: displayName, type: .unknown),
            nameComponents: nil,
            displayName: displayName,
            image: avatar,
            contactIdentifier: nil,
            customIdentifier: "sender-\(displayName)"
        )

        // Incoming 1:1 messages must not list the current user as a recipient.
        let intent = INSendMessageIntent(
            recipients: nil,
            outgoingMessageType: .outgoingMessageText,
            content: content.body,
            speakableGroupName: nil,
            conversationIdentifier: "gerador-\(displayName)",
            serviceName: nil,
            sender: sender,
            attachments: nil
        )

        if let avatar {
            intent.setImage(avatar, forParameterNamed: \.sender)
        }

        let interaction = INInteraction(intent: intent, response: nil)
        interaction.direction = .incoming

        do {
            try await donate(interaction)
            let updated = try content.updating(from: intent)
            return (updated.mutableCopy() as? UNMutableNotificationContent) ?? content
        } catch {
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

        let folder = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("GeradorNotificacoes", isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let fileURL = folder.appendingPathComponent("\(UUID().uuidString).jpg")
            try data.write(to: fileURL, options: .atomic)
            return try UNNotificationAttachment(
                identifier: UUID().uuidString,
                url: fileURL,
                options: [
                    UNNotificationAttachmentOptionsTypeHintKey: UTType.jpeg.identifier,
                    UNNotificationAttachmentOptionsThumbnailHiddenKey: false
                ]
            )
        } catch {
            return nil
        }
    }
}
