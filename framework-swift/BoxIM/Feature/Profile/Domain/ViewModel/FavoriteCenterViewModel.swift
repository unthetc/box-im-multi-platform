// Feature/Profile/Domain/ViewModel/FavoriteCenterViewModel.swift

import Foundation
import Combine

@MainActor
final class FavoriteCenterViewModel: ObservableObject {
    enum FavoriteCategory: Int, CaseIterable, Identifiable {
        case all = 0
        case text
        case image
        case file
        case video
        case businessCard

        var id: Int { rawValue }

        var titleKey: String {
            switch self {
            case .all: return "favorite_type_all"
            case .text: return "favorite_type_text"
            case .image: return "favorite_type_image"
            case .file: return "favorite_type_file"
            case .video: return "favorite_type_video"
            case .businessCard: return "favorite_type_businessCard"
            }
        }
    }

    struct FavoriteRow: Identifiable, Equatable {
        let id: Int64
        let chatId: String
        let messageId: Int64
        let preview: String
        let sourceMessageType: Int
        let createdAt: Int64

        // 用于收藏详情页离线渲染
        let messageContent: String
        let localPath: String?
        let sendId: Int64
        let sendTime: Int64
        let status: Int
    }

    @Published private(set) var favorites: [FavoriteRow] = []
    @Published var searchText: String = ""
    @Published var selectedCategory: FavoriteCategory = .all

    @Published var isLoading: Bool = true
    @Published var errorMessage: String?

    private let favoriteDAO: FavoriteDAO
    private let chatDAO: ChatDAO
    private let tokenManager: TokenManager

    private var cancellables = Set<AnyCancellable>()

    /// > showName
    @Published private(set) var chatTitleMap: [String: String] = [:]

    private func category(for sourceMessageType: Int) -> FavoriteCategory {
        guard let t = MessageType(rawValue: sourceMessageType) else { return .all }
        switch t {
        case .text: return .text
        case .image: return .image
        case .file: return .file
        case .video: return .video
        case .userCard, .groupCard: return .businessCard
        default: return .all
        }
    }

    var filteredFavorites: [FavoriteRow] {
        let keyword = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return favorites.filter { row in
            // 类型筛选
            if selectedCategory != .all, category(for: row.sourceMessageType) != selectedCategory {
                return false
            }
            // 关键词筛选
            guard !keyword.isEmpty else { return true }
            return row.preview.localizedCaseInsensitiveContains(keyword)
        }
    }

    init() {
        self.favoriteDAO = BoxImDatabase.shared.favoriteDAO
        self.chatDAO = BoxImDatabase.shared.chatDAO
        self.tokenManager = TokenManager.shared

        bindNotifications()
        reload()
    }

    private func bindNotifications() {
        NotificationCenter.default.publisher(for: NSNotification.Name("FavoriteDidChange"))
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.reload()
            }
            .store(in: &cancellables)
    }

    func reload() {
        errorMessage = nil
        isLoading = true

        let ownerId = tokenManager.userId ?? 0
        guard ownerId > 0 else {
            favorites = []
            chatTitleMap = [:]
            isLoading = false
            return
        }

        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self else { return }
            do {
                let favoriteEntities = try self.favoriteDAO.getAllFavorites(ownerId: ownerId)
                let chats = try self.chatDAO.getAllChats(ownerId: ownerId)
                let map = Dictionary(uniqueKeysWithValues: chats.map { ($0.id, $0.showName) })

                let rows: [FavoriteRow] = favoriteEntities.map { entity in
                    FavoriteRow(
                        id: entity.id ?? entity.messageId,
                        chatId: entity.chatId,
                        messageId: entity.messageId,
                        preview: entity.preview,
                        sourceMessageType: entity.sourceMessageType,
                        createdAt: entity.createdAt,
                        messageContent: entity.messageContent,
                        localPath: entity.localPath,
                        sendId: entity.sendId,
                        sendTime: entity.sendTime,
                        status: entity.status
                    )
                }

                DispatchQueue.main.async {
                    self.chatTitleMap = map
                    self.favorites = rows
                    self.isLoading = false
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                    self.favorites = []
                    self.chatTitleMap = [:]
                    self.isLoading = false
                }
            }
        }
    }

    func removeFavorite(_ row: FavoriteRow) {
        let ownerId = tokenManager.userId ?? 0
        guard ownerId > 0 else { return }

        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self else { return }
            do {
                try self.favoriteDAO.removeFavorite(ownerId: ownerId, chatId: row.chatId, messageId: row.messageId)
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: NSNotification.Name("FavoriteDidChange"), object: nil)
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }

    func batchRemoveFavorites(_ rows: [FavoriteRow]) {
        let ownerId = tokenManager.userId ?? 0
        guard ownerId > 0, !rows.isEmpty else { return }

        DispatchQueue.global(qos: .utility).async { [weak self] in
            guard let self else { return }
            do {
                for row in rows {
                    try self.favoriteDAO.removeFavorite(ownerId: ownerId, chatId: row.chatId, messageId: row.messageId)
                }
                DispatchQueue.main.async {
                    NotificationCenter.default.post(name: NSNotification.Name("FavoriteDidChange"), object: nil)
                }
            } catch {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
}

