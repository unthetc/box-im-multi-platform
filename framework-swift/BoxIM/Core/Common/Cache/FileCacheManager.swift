// Core/Common/Cache/FileCacheManager.swift

import Foundation
import CryptoSwift

/// 文件缓存管理器
/// 用于管理文件消息的下载和缓存
final class FileCacheManager {
    static let shared = FileCacheManager()
    
    // - Cache Directories
    
    /// 图片缓存目录
    private let imageCacheDirectory: URL
    private let maxImageCacheSize: Int64 = 200 * 1024 * 1024
    
    /// 视频缓存目录
    private let videoCacheDirectory: URL
    private let maxVideoCacheSize: Int64 = 500 * 1024 * 1024
    
    /// 文件缓存目录
    private let fileCacheDirectory: URL
    private let maxFileCacheSize: Int64 = 100 * 1024 * 1024
    
    /// 临时文件目录
    private let tempDirectory: URL
    
    // - File Manager
    
    private let fileManager = FileManager.default
    
    
    private init() {
        let cachePath = fileManager.urls(for: .cachesDirectory, in: .userDomainMask).first!
        
        // 初始化各缓存目录
        imageCacheDirectory = cachePath.appendingPathComponent("ImageCache", isDirectory: true)
        videoCacheDirectory = cachePath.appendingPathComponent("VideoCache", isDirectory: true)
        fileCacheDirectory = cachePath.appendingPathComponent("FileCache", isDirectory: true)
        tempDirectory = cachePath.appendingPathComponent("Temp", isDirectory: true)
        
        // 创建目录
        createDirectories()
        
        #if DEBUG
        print("[FileCacheManager] 缓存目录: \(cachePath.path)")
        #endif
    }
    
    private func createDirectories() {
        let directories = [imageCacheDirectory, videoCacheDirectory, fileCacheDirectory, tempDirectory]
        for directory in directories {
            try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
    }
    
    // - Public Methods
    
    /// 获取缓存文件路径
    func getCachedFilePath(url: String, type: FileType) -> URL? {
        let cacheFileName = generateCacheFileName(for: url)
        let cacheDirectory = getCacheDirectory(for: type)
        let localURL = cacheDirectory.appendingPathComponent(cacheFileName)
        
        guard fileManager.fileExists(atPath: localURL.path) else {
            return nil
        }
        
        // 更新访问时间
        try? fileManager.setAttributes([.modificationDate: Date()], ofItemAtPath: localURL.path)
        
        return localURL
    }
    
    /// 检查文件是否已缓存
    func isCached(url: String, type: FileType) -> Bool {
        return getCachedFilePath(url: url, type: type) != nil
    }
    
    /// 保存文件到缓存
    func saveToCache(data: Data, url: String, type: FileType) throws -> URL {
        let cacheFileName = generateCacheFileName(for: url)
        let cacheDirectory = getCacheDirectory(for: type)
        let localURL = cacheDirectory.appendingPathComponent(cacheFileName)
        
        try data.write(to: localURL)
        
        #if DEBUG
        print("[FileCacheManager] 保存到缓存: \(cacheFileName), 大小: \(data.count) bytes")
        #endif
        
        // 异步清理过大的缓存
        DispatchQueue.global(qos: .background).async { [weak self] in
            self?.cleanupIfNeeded(type: type)
        }
        
        return localURL
    }
    
    /// 保存文件到缓存
    func moveToCache(from tempURL: URL, url: String, type: FileType) throws -> URL {
        let cacheFileName = generateCacheFileName(for: url)
        let cacheDirectory = getCacheDirectory(for: type)
        let localURL = cacheDirectory.appendingPathComponent(cacheFileName)
        
        // 如果目标文件已存在，先删除
        if fileManager.fileExists(atPath: localURL.path) {
            try fileManager.removeItem(at: localURL)
        }
        
        try fileManager.moveItem(at: tempURL, to: localURL)
        
        #if DEBUG
        print("[FileCacheManager] 移动到缓存: \(cacheFileName)")
        #endif
        
        return localURL
    }
    
    /// 获取临时文件路径
    func getTempFilePath(fileName: String) -> URL {
        return tempDirectory.appendingPathComponent(fileName)
    }
    
    /// 清理临时文件
    func clearTempFiles() {
        do {
            let contents = try fileManager.contentsOfDirectory(at: tempDirectory, includingPropertiesForKeys: nil)
            for file in contents {
                try fileManager.removeItem(at: file)
            }
            #if DEBUG
            print("[FileCacheManager] 临时文件已清理")
            #endif
        } catch {
            #if DEBUG
            print("[FileCacheManager] 清理临时文件失败: \(error)")
            #endif
        }
    }
    
    /// 清理所有缓存
    func clearAllCache() {
        clearCache(type: .image)
        clearCache(type: .video)
        clearCache(type: .file)
        clearTempFiles()
    }
    
    /// 清理指定类型的缓存
    func clearCache(type: FileType) {
        let cacheDirectory = getCacheDirectory(for: type)
        do {
            let contents = try fileManager.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            for file in contents {
                try fileManager.removeItem(at: file)
            }
            #if DEBUG
            print("[FileCacheManager] \(type) 缓存已清理")
            #endif
        } catch {
            #if DEBUG
            print("[FileCacheManager] 清理 \(type) 缓存失败: \(error)")
            #endif
        }
    }
    
    /// 获取缓存大小
    func getCacheSize(type: FileType) -> Int64 {
        let cacheDirectory = getCacheDirectory(for: type)
        return calculateDirectorySize(at: cacheDirectory)
    }
    
    /// 获取所有缓存大小
    func getTotalCacheSize() -> Int64 {
        return getCacheSize(type: .image) + getCacheSize(type: .video) + getCacheSize(type: .file)
    }
    
    /// 格式化文件大小
    static func formatFileSize(_ bytes: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: bytes)
    }
    
    // - Private Methods
    
    private func getCacheDirectory(for type: FileType) -> URL {
        switch type {
        case .image:
            return imageCacheDirectory
        case .video:
            return videoCacheDirectory
        case .file, .audio:
            return fileCacheDirectory
        }
    }
    
    private func getMaxCacheSize(for type: FileType) -> Int64 {
        switch type {
        case .image:
            return maxImageCacheSize
        case .video:
            return maxVideoCacheSize
        case .file, .audio:
            return maxFileCacheSize
        }
    }
    
    private func generateCacheFileName(for url: String) -> String {
        let hash = url.md5()
        let ext = URL(string: url)?.pathExtension ?? ""
        return ext.isEmpty ? hash : "\(hash).\(ext)"
    }
    
    private func calculateDirectorySize(at url: URL) -> Int64 {
        var totalSize: Int64 = 0
        do {
            let contents = try fileManager.contentsOfDirectory(at: url, includingPropertiesForKeys: [.fileSizeKey])
            for file in contents {
                let attributes = try fileManager.attributesOfItem(atPath: file.path)
                if let size = attributes[.size] as? Int64 {
                    totalSize += size
                }
            }
        } catch {
            #if DEBUG
            print("[FileCacheManager] 计算目录大小失败: \(error)")
            #endif
        }
        return totalSize
    }
    
    private func cleanupIfNeeded(type: FileType) {
        let cacheDirectory = getCacheDirectory(for: type)
        let maxSize = getMaxCacheSize(for: type)
        let currentSize = calculateDirectorySize(at: cacheDirectory)
        
        guard currentSize > maxSize else { return }
        
        #if DEBUG
        print("[FileCacheManager] \(type) 缓存超限，开始清理...")
        #endif
        
        do {
            // 获取所有缓存文件，按修改时间排序
            let contents = try fileManager.contentsOfDirectory(
                at: cacheDirectory,
                includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey]
            )
            
            let sortedFiles = contents.sorted { file1, file2 in
                let date1 = (try? fileManager.attributesOfItem(atPath: file1.path)[.modificationDate] as? Date) ?? Date.distantPast
                let date2 = (try? fileManager.attributesOfItem(atPath: file2.path)[.modificationDate] as? Date) ?? Date.distantPast
                return date1 < date2
            }
            
            var totalSize = currentSize
            let targetSize = maxSize / 2 // 清理到 50%


            
            for file in sortedFiles {
                if totalSize <= targetSize { break }
                
                let attributes = try fileManager.attributesOfItem(atPath: file.path)
                if let size = attributes[.size] as? Int64 {
                    try fileManager.removeItem(at: file)
                    totalSize -= size
                    #if DEBUG
                    print("[FileCacheManager] 删除: \(file.lastPathComponent)")
                    #endif
                }
            }
        } catch {
            #if DEBUG
            print("[FileCacheManager] 清理失败: \(error)")
            #endif
        }
    }
}

// - File Type

enum FileType: String {
    case image
    case video
    case audio
    case file
    
    /// 根据文件扩展名判断类型
    static func fromExtension(_ ext: String) -> FileType {
        let lowercased = ext.lowercased()
        
        let imageExtensions = ["jpg", "jpeg", "png", "gif", "webp", "bmp", "heic"]
        let videoExtensions = ["mp4", "mov", "avi", "mkv", "m4v", "webm"]
        let audioExtensions = ["mp3", "wav", "aac", "m4a", "ogg", "flac"]
        
        if imageExtensions.contains(lowercased) {
            return .image
        } else if videoExtensions.contains(lowercased) {
            return .video
        } else if audioExtensions.contains(lowercased) {
            return .audio
        } else {
            return .file
        }
    }
    
    /// 根据 MIME 类型判断
    static func fromMimeType(_ mimeType: String) -> FileType {
        if mimeType.hasPrefix("image/") {
            return .image
        } else if mimeType.hasPrefix("video/") {
            return .video
        } else if mimeType.hasPrefix("audio/") {
            return .audio
        } else {
            return .file
        }
    }
}
