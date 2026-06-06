import Foundation
import Combine
import UIKit

/// 媒体发送编排：pending 插入 + 上传 + sendAfterUpload + content JSON 拼装
final class ChatMediaSendUseCase {
    struct PendingTask {
        let tmpId: String
        let publisher: AnyPublisher<MessageEntity, Error>
    }

    private let chatRepository: ChatRepository
    private let fileUploadManager: FileUploadManager

    init(chatRepository: ChatRepository, fileUploadManager: FileUploadManager) {
        self.chatRepository = chatRepository
        self.fileUploadManager = fileUploadManager
    }


    func createImageSendTask(
        chatId: String,
        image: UIImage,
        quoteMessageId: Int64?,
        onProgress: @escaping (Int) -> Void
    ) throws -> PendingTask {
        let placeholderContent = """
        {"originUrl":"","thumbUrl":"","width":0,"height":0}
        """

        let localPath: String? = saveImageToTempForPreview(image)
        let tmpId = try chatRepository.insertPendingMessage(
            chatId: chatId,
            type: MessageType.image.rawValue,
            placeholderContent: placeholderContent,
            localPath: localPath,
            quoteMessageId: quoteMessageId
        )

        let publisher = fileUploadManager
            .uploadImage(image: image, isPermanent: false, thumbSize: 200, onProgress: onProgress)
            .tryMap { response -> String in
                return """
                {
                    "originUrl":"\(response.originUrl ?? response.url ?? "")",
                    "thumbUrl":"\(response.thumbUrl ?? response.originUrl ?? response.url ?? "")",
                    "width":\(response.width ?? 0),
                    "height":\(response.height ?? 0)
                }
                """
            }
            .flatMap { [chatRepository] newContent in
                chatRepository.sendMessageAfterUpload(chatId: chatId, tmpId: tmpId, newContent: newContent)
            }
            .eraseToAnyPublisher()

        return PendingTask(tmpId: tmpId, publisher: publisher)
    }

    private func saveImageToTempForPreview(_ image: UIImage) -> String? {
        guard let data = image.jpegData(compressionQuality: 0.8) else { return nil }
        let name = "img_\(Int64(Date().timeIntervalSince1970 * 1000)).jpg"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        try? data.write(to: url)
        return url.absoluteString
    }


    func createFileSendTask(
        chatId: String,
        data: Data,
        fileName: String,
        fileSize: Int64,
        onProgress: @escaping (Int) -> Void
    ) throws -> PendingTask {
        let placeholderContent = """
        {"url":"","name":"\(fileName)","size":\(fileSize)}
        """

        let tmpId = try chatRepository.insertPendingMessage(
            chatId: chatId,
            type: MessageType.file.rawValue,
            placeholderContent: placeholderContent
        )

        // 本地路径写入
        let safeForPath = fileName.replacingOccurrences(of: "/", with: "_")
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("file_pending_\(tmpId)_\(safeForPath)")
        if (try? data.write(to: fileURL, options: .atomic)) != nil {
            try? chatRepository.updateMessageLocalPathByTmpId(tmpId: tmpId, localPath: fileURL.absoluteString)
        }

        let publisher = fileUploadManager
            .uploadFile(data: data, fileName: fileName, onProgress: onProgress)
            .tryMap { response -> String in
                return """
                {
                    "url":"\(response.effectiveUrl)",
                    "name":"\(fileName)",
                    "size":\(fileSize)
                }
                """
            }
            .flatMap { [chatRepository] newContent in
                chatRepository.sendMessageAfterUpload(chatId: chatId, tmpId: tmpId, newContent: newContent)
            }
            .eraseToAnyPublisher()

        return PendingTask(tmpId: tmpId, publisher: publisher)
    }


    func sendVoice(
        chatId: String,
        audioURL: URL,
        duration: Int,
        receipt: Bool
    ) -> AnyPublisher<MessageEntity, Error> {
        guard let audioData = try? Data(contentsOf: audioURL) else {
            return Fail(error: NSError(domain: "ChatMediaSendUseCase", code: -1, userInfo: [NSLocalizedDescriptionKey: "读取音频文件失败"]))
                .eraseToAnyPublisher()
        }

        return fileUploadManager
            // 保持现有逻辑：语音走 uploadFile
            .uploadFile(data: audioData, fileName: "voice.m4a")
            .tryMap { response -> String in
                return """
                {
                    "url":"\(response.effectiveUrl)",
                    "duration":\(duration)
                }
                """
            }
            .flatMap { [chatRepository] content in
                chatRepository.sendMessage(
                    chatId: chatId,
                    type: MessageType.audio.rawValue,
                    content: content,
                    receipt: receipt
                )
            }
            .eraseToAnyPublisher()
    }


    func insertPendingVideoMessage(chatId: String, duration: Int?) throws -> String {
        let placeholderContent = """
        {"videoUrl":"","coverUrl":"","duration":\(duration ?? 0)}
        """
        return try chatRepository.insertPendingMessage(
            chatId: chatId,
            type: MessageType.video.rawValue,
            placeholderContent: placeholderContent
        )
    }

    func uploadAndSendVideo(
        chatId: String,
        tmpId: String,
        videoData: Data,
        fileName: String,
        duration: Int?,
        onProgress: @escaping (Int) -> Void
    ) -> AnyPublisher<MessageEntity, Error> {
        return fileUploadManager
            .uploadVideo(data: videoData, fileName: fileName, onProgress: onProgress)
            .tryMap { response -> String in
                let videoDuration = duration ?? response.duration ?? 0
                return """
                {
                    "videoUrl":"\(response.effectiveVideoUrl)",
                    "coverUrl":"\(response.coverUrl ?? response.effectiveVideoUrl)",
                    "duration":\(videoDuration)
                }
                """
            }
            .flatMap { [chatRepository] newContent in
                chatRepository.sendMessageAfterUpload(chatId: chatId, tmpId: tmpId, newContent: newContent)
            }
            .eraseToAnyPublisher()
    }


    func sendSticker(chatId: String, sticker: StickerItem, receipt: Bool) -> AnyPublisher<MessageEntity, Error> {
        let imageUrl = sticker.sendImageURL ?? ""
        guard !imageUrl.isEmpty else {
            return Fail(error: APIError.invalidResponse).eraseToAnyPublisher()
        }
        let thumb = sticker.displayThumbURL ?? imageUrl
        struct Payload: Encodable {
            let id: Int64?
            let albumId: Int64?
            let name: String?
            let imageUrl: String
            let thumbUrl: String
        }
        let payload = Payload(
            id: sticker.id,
            albumId: sticker.albumId,
            name: sticker.name,
            imageUrl: imageUrl,
            thumbUrl: thumb
        )
        guard let data = try? JSONEncoder().encode(payload),
              let content = String(data: data, encoding: .utf8) else {
            return Fail(error: APIError.invalidResponse).eraseToAnyPublisher()
        }

        return chatRepository
            .sendMessage(
                chatId: chatId,
                type: MessageType.sticker.rawValue,
                content: content,
                receipt: receipt
            )
            .eraseToAnyPublisher()
    }
}

