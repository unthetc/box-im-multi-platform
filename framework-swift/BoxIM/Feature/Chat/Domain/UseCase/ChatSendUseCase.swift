import Foundation
import Combine

/// 发送编排：从 ViewModel 抽离，避免 ViewModel 承担过多业务细节
final class ChatSendUseCase {
    private let chatRepository: ChatRepository

    init(chatRepository: ChatRepository) {
        self.chatRepository = chatRepository
    }

    func sendText(
        chatId: String,
        rawInput: String,
        isGroupChat: Bool,
        isReceiptMode: Bool,
        atTextForDisplay: String,
        atUserIds: [Int64],
        quoteMessageId: Int64?
    ) -> AnyPublisher<MessageEntity, Error> {
        let trimmedInput = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)

        // 将 Unicode emoji 转换回 #xxx; 格式
        let transformedContent = EmojiUtils.reverseTransform(trimmedInput)

        let isReceipt = isReceiptMode && isGroupChat
        let receiptPrefix = isReceipt ? "[回执消息] " : ""
        let content = receiptPrefix + transformedContent + atTextForDisplay

        let atUserIdsToSend: [Int64]? = (isGroupChat && !atUserIds.isEmpty) ? atUserIds : nil

        return chatRepository.sendMessage(
            chatId: chatId,
            type: MessageType.text.rawValue,
            content: content,
            atUserIds: atUserIdsToSend,
            quoteMessageId: quoteMessageId,
            receipt: isReceipt
        )
        .eraseToAnyPublisher()
    }
}

