// Feature/Chat/Domain/ViewModel/ChatSelectorViewModel.swift

import Foundation
import Combine

@MainActor
final class ChatSelectorViewModel: ObservableObject {
    @Published var chats: [ChatEntity] = []

    private let chatRepository: ChatRepository

    init() {
        chatRepository = AppContainer.shared.resolve(ChatRepository.self)!
    }

    func loadChats() {
        do {
            chats = try chatRepository.getAllChats()
        } catch {
        }
    }
}
