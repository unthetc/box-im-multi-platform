// Feature/Chat/Domain/ViewModel/StickerManager.swift

import Foundation
import Combine

final class StickerManager {
    static let shared = StickerManager()
    
    private let networkService: NetworkService
    @Published var albums: [StickerAlbum] = []
    
    // 按专辑ID缓存的表情列表
    private var stickerCache: [Int64: [StickerItem]] = [:]
    
    // 搜索结果缓存
    private var searchCache: [String: [StickerItem]] = [:]

    private var customStickersCache: [StickerItem]?
    
    // 正在加载的专辑
    private var loadingAlbums: Set<Int64> = []
    
    private init() {
        networkService = NetworkService.shared
    }
    
    // - Load Albums
    
    func loadAlbums() -> AnyPublisher<[StickerAlbum], Error> {
        return networkService.requestPublisher(BoxIMAPI.getStickerAlbums)
            .handleEvents(receiveOutput: { [weak self] albums in
                self?.albums = albums
            })
            .eraseToAnyPublisher()
    }
    
    // - Load Stickers
    
    func getStickers(albumId: Int64) -> AnyPublisher<[StickerItem], Error> {
        // 检查缓存
        if let cached = stickerCache[albumId] {
            return Just(cached)
                .setFailureType(to: Error.self)
                .eraseToAnyPublisher()
        }
        
        // 防止重复加载
        if loadingAlbums.contains(albumId) {
            return Just([])
                .setFailureType(to: Error.self)
                .eraseToAnyPublisher()
        }
        
        loadingAlbums.insert(albumId)
        
        return networkService.requestPublisher(BoxIMAPI.getStickers(albumId: albumId))
            .handleEvents(
                receiveOutput: { [weak self] stickers in
                    self?.stickerCache[albumId] = stickers
                    self?.loadingAlbums.remove(albumId)
                },
                receiveCompletion: { [weak self] _ in
                    self?.loadingAlbums.remove(albumId)
                }
            )
            .eraseToAnyPublisher()
    }
    

    func getCustomStickers() -> AnyPublisher<[StickerItem], Error> {
        if let cached = customStickersCache {
            return Just(cached)
                .setFailureType(to: Error.self)
                .eraseToAnyPublisher()
        }
        return networkService.requestPublisher(BoxIMAPI.getCustomStickers)
            .handleEvents(receiveOutput: { [weak self] list in
                self?.customStickersCache = list
            })
            .eraseToAnyPublisher()
    }

    /// 清空我的表情缓存
    func invalidateCustomStickersCache() {
        customStickersCache = nil
    }

    
    func searchStickers(keyword: String) -> AnyPublisher<[StickerItem], Error> {
        let name = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else {
            return Just([])
                .setFailureType(to: Error.self)
                .eraseToAnyPublisher()
        }
        
        // 检查缓存
        if let cached = searchCache[name] {
            return Just(cached)
                .setFailureType(to: Error.self)
                .eraseToAnyPublisher()
        }
        
        return networkService.requestPublisher(BoxIMAPI.searchStickers(keyword: name))
            .handleEvents(receiveOutput: { [weak self] stickers in
                self?.searchCache[name] = stickers
            })
            .eraseToAnyPublisher()
    }
}
