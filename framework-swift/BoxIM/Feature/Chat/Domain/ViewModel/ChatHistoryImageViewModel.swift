// Feature/Chat/Domain/ViewModel/ChatHistoryImageViewModel.swift

import Foundation
import Combine

@MainActor
final class ChatHistoryImageViewModel: ObservableObject {
    @Published var messageGroups: [String: [HistoryImageMessage]] = [:]
    @Published var isLoading = true

    private let messageDAO: MessageDAO
    private let tokenManager: TokenManager

    private var ownerId: Int64 {
        tokenManager.userId ?? 0
    }

    init(messageDAO: MessageDAO, tokenManager: TokenManager) {
        self.messageDAO = messageDAO
        self.tokenManager = tokenManager
    }

    func loadImages(chatId: String) {
        isLoading = true

        do {
            let imageMessages = try messageDAO.getMessagesByType(
                chatId: chatId,
                ownerId: ownerId,
                type: MessageType.image.rawValue,
                limit: 500
            )
            let videoMessages = try messageDAO.getMessagesByType(
                chatId: chatId,
                ownerId: ownerId,
                type: MessageType.video.rawValue,
                limit: 500
            )

            let allMessages = (imageMessages + videoMessages)
                .reversed()
                .compactMap { entity -> HistoryImageMessage? in
                    parseImageMessage(entity)
                }

            var groups: [String: [HistoryImageMessage]] = [:]
            for message in allMessages {
                let timeText = formatTimeGroup(message.sendTime)
                if groups[timeText] == nil {
                    groups[timeText] = []
                }
                groups[timeText]?.append(message)
            }

            messageGroups = groups
            isLoading = false
        } catch {
            isLoading = false
        }
    }

    private func parseImageMessage(_ entity: MessageEntity) -> HistoryImageMessage? {
        guard let jsonData = entity.content.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
            return nil
        }

        if entity.type == MessageType.image.rawValue {
            return HistoryImageMessage(
                id: entity.id,
                type: entity.type,
                originUrl: json["originUrl"] as? String,
                thumbUrl: json["thumbUrl"] as? String,
                coverUrl: nil,
                videoUrl: nil,
                localPath: entity.localPath,
                sendTime: entity.sendTime
            )
        } else if entity.type == MessageType.video.rawValue {
            return HistoryImageMessage(
                id: entity.id,
                type: entity.type,
                originUrl: nil,
                thumbUrl: nil,
                coverUrl: json["coverUrl"] as? String,
                videoUrl: json["videoUrl"] as? String,
                localPath: entity.localPath,
                sendTime: entity.sendTime
            )
        }

        return nil
    }

    private func formatTimeGroup(_ timestamp: Int64) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp) / 1000)
        let calendar = Calendar.current

        if calendar.isDate(date, equalTo: Date(), toGranularity: .weekOfYear) {
            return L("history_this_week")
        } else if calendar.isDate(date, equalTo: Date(), toGranularity: .month) {
            return L("history_this_month")
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM"
            return formatter.string(from: date)
        }
    }
}
