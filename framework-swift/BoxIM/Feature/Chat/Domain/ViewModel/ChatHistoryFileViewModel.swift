// Feature/Chat/Domain/ViewModel/ChatHistoryFileViewModel.swift

import Foundation
import Combine

@MainActor
final class ChatHistoryFileViewModel: ObservableObject {
    @Published var files: [FileInfo] = []
    @Published var isLoading = true

    private let messageDAO: MessageDAO
    private let tokenManager: TokenManager

    private var allFiles: [FileInfo] = []
    private var ownerId: Int64 {
        tokenManager.userId ?? 0
    }

    init(messageDAO: MessageDAO, tokenManager: TokenManager) {
        self.messageDAO = messageDAO
        self.tokenManager = tokenManager
    }

    func loadFiles(chatId: String) {
        isLoading = true

        do {
            let messages = try messageDAO.getMessagesByType(
                chatId: chatId,
                ownerId: ownerId,
                type: MessageType.file.rawValue,
                limit: 500
            )

            allFiles = messages.reversed().compactMap { entity -> FileInfo? in
                parseFileMessage(entity)
            }

            files = allFiles
            isLoading = false
        } catch {
            isLoading = false
        }
    }

    func updateSearch(_ text: String) {
        if text.isEmpty {
            files = allFiles
        } else {
            files = allFiles.filter { file in
                file.name.lowercased().contains(text.lowercased())
            }
        }
    }

    private func parseFileMessage(_ entity: MessageEntity) -> FileInfo? {
        guard let jsonData = entity.content.data(using: .utf8),
              let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
              let name = json["name"] as? String else {
            return nil
        }

        return FileInfo(
            messageId: entity.id,
            name: name,
            size: Int64((json["size"] as? Int) ?? 0),
            url: json["url"] as? String,
            sendTime: entity.sendTime
        )
    }
}
