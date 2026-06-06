// Core/Common/Cache/AudioCacheManager.swift

import Foundation
import CryptoSwift

/// 音频缓存管理器
/// 用于语音消息的下载和缓存
final class AudioCacheManager {
    static let shared = AudioCacheManager()
    
    // 缓存目录
    private let cacheDirectory: URL
    
    // 最大缓存大小 50MB
    private let maxCacheSize: Int64 = 50 * 1024 * 1024
    
    // 下载任务管理
    private var downloadTasks: [String: URLSessionDataTask] = [:]
    private let taskLock = NSLock()
    
    // 进度回调
    private var progressCallbacks: [String: (Double) -> Void] = [:]
    
    private init() {
        // 创建音频缓存目录
        let cachePath = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first!
        cacheDirectory = cachePath.appendingPathComponent("AudioCache", isDirectory: true)
        
        // 创建目录
        try? FileManager.default.createDirectory(at: cacheDirectory, withIntermediateDirectories: true)
        
        #if DEBUG
        print("[AudioCacheManager] 缓存目录: \(cacheDirectory.path)")
        #endif
    }
    
    // - Public Methods
    
    /// 获取音频文件
    /// - url: 音频 URL
    /// - completion: 完成回调，返回本地文件 URL
    func getAudioFile(url: String, progress: ((Double) -> Void)? = nil, completion: @escaping (Result<URL, Error>) -> Void) {
        guard let remoteURL = URL(string: url) else {
            completion(.failure(AudioCacheError.invalidURL))
            return
        }
        
        // 生成缓存文件名
        let cacheFileName = generateCacheFileName(for: url)
        let localURL = cacheDirectory.appendingPathComponent(cacheFileName)
        
        // 检查是否已缓存
        if FileManager.default.fileExists(atPath: localURL.path) {
            #if DEBUG
            print("[AudioCacheManager] 命中缓存: \(cacheFileName)")
            #endif
            // 更新访问时间
            try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: localURL.path)
            completion(.success(localURL))
            return
        }
        
        // 下载音频文件
        downloadAudio(from: remoteURL, to: localURL, progress: progress, completion: completion)
    }
    
    /// 检查音频是否已缓存
    func isCached(url: String) -> Bool {
        let cacheFileName = generateCacheFileName(for: url)
        let localURL = cacheDirectory.appendingPathComponent(cacheFileName)
        return FileManager.default.fileExists(atPath: localURL.path)
    }
    
    /// 获取缓存文件路径
    func getCachedPath(url: String) -> URL? {
        let cacheFileName = generateCacheFileName(for: url)
        let localURL = cacheDirectory.appendingPathComponent(cacheFileName)
        return FileManager.default.fileExists(atPath: localURL.path) ? localURL : nil
    }
    
    /// 清理缓存
    func clearCache() {
        do {
            let contents = try FileManager.default.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: nil)
            for file in contents {
                try FileManager.default.removeItem(at: file)
            }
            #if DEBUG
            print("[AudioCacheManager] 缓存已清理")
            #endif
        } catch {
            #if DEBUG
            print("[AudioCacheManager] 清理缓存失败: \(error)")
            #endif
        }
    }
    
    /// 获取缓存大小
    func getCacheSize() -> Int64 {
        var totalSize: Int64 = 0
        do {
            let contents = try FileManager.default.contentsOfDirectory(at: cacheDirectory, includingPropertiesForKeys: [.fileSizeKey])
            for file in contents {
                let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
                if let size = attributes[.size] as? Int64 {
                    totalSize += size
                }
            }
        } catch {
            #if DEBUG
            print("[AudioCacheManager] 获取缓存大小失败: \(error)")
            #endif
        }
        return totalSize
    }
    
    // - Private Methods
    
    /// 生成缓存文件名
    private func generateCacheFileName(for url: String) -> String {
        // 使用 MD5 哈希作为文件名
        let hash = url.md5()
        // 保留原始扩展名
        let ext = URL(string: url)?.pathExtension ?? "mp3"
        return "\(hash).\(ext)"
    }
    
    /// 下载音频文件
    private func downloadAudio(from remoteURL: URL, to localURL: URL, progress: ((Double) -> Void)?, completion: @escaping (Result<URL, Error>) -> Void) {
        let urlKey = remoteURL.absoluteString
        
        taskLock.lock()
        // 检查是否正在下载
        if downloadTasks[urlKey] != nil {
            taskLock.unlock()
            // 已有下载任务，等待完成
            return
        }
        taskLock.unlock()
        
        #if DEBUG
        print("[AudioCacheManager] 开始下载: \(remoteURL.lastPathComponent)")
        #endif
        
        // 保存进度回调
        if let progress = progress {
            progressCallbacks[urlKey] = progress
        }
        
        let session = URLSession(configuration: .default, delegate: nil, delegateQueue: .main)
        let task = session.dataTask(with: remoteURL) { [weak self] data, response, error in
            guard let self = self else { return }
            
            self.taskLock.lock()
            self.downloadTasks.removeValue(forKey: urlKey)
            self.progressCallbacks.removeValue(forKey: urlKey)
            self.taskLock.unlock()
            
            if let error = error {
                #if DEBUG
                print("[AudioCacheManager] 下载失败: \(error)")
                #endif
                completion(.failure(error))
                return
            }
            
            guard let data = data, !data.isEmpty else {
                completion(.failure(AudioCacheError.emptyData))
                return
            }
            
            // 保存到本地
            do {
                try data.write(to: localURL)
                #if DEBUG
                print("[AudioCacheManager] 下载完成: \(localURL.lastPathComponent), 大小: \(data.count) bytes")
                #endif
                
                // 检查并清理过大的缓存
                self.cleanupIfNeeded()
                
                completion(.success(localURL))
            } catch {
                #if DEBUG
                print("[AudioCacheManager] 保存失败: \(error)")
                #endif
                completion(.failure(error))
            }
        }
        
        taskLock.lock()
        downloadTasks[urlKey] = task
        taskLock.unlock()
        
        task.resume()
    }
    
    /// 清理过大的缓存
    private func cleanupIfNeeded() {
        let currentSize = getCacheSize()
        guard currentSize > maxCacheSize else { return }
        
        #if DEBUG
        print("[AudioCacheManager] 缓存超限，开始清理...")
        #endif
        
        do {
            // 获取所有缓存文件，按修改时间排序
            let contents = try FileManager.default.contentsOfDirectory(
                at: cacheDirectory,
                includingPropertiesForKeys: [.contentModificationDateKey, .fileSizeKey]
            )
            
            let sortedFiles = contents.sorted { file1, file2 in
                let date1 = (try? FileManager.default.attributesOfItem(atPath: file1.path)[.modificationDate] as? Date) ?? Date.distantPast
                let date2 = (try? FileManager.default.attributesOfItem(atPath: file2.path)[.modificationDate] as? Date) ?? Date.distantPast
                return date1 < date2 // 最旧的在前


            }
            
            var totalSize = currentSize
            let targetSize = maxCacheSize / 2 // 清理到 50%


            
            for file in sortedFiles {
                if totalSize <= targetSize { break }
                
                let attributes = try FileManager.default.attributesOfItem(atPath: file.path)
                if let size = attributes[.size] as? Int64 {
                    try FileManager.default.removeItem(at: file)
                    totalSize -= size
                    #if DEBUG
                    print("[AudioCacheManager] 删除: \(file.lastPathComponent)")
                    #endif
                }
            }
        } catch {
            #if DEBUG
            print("[AudioCacheManager] 清理失败: \(error)")
            #endif
        }
    }
}


enum AudioCacheError: Error, LocalizedError {
    case invalidURL
    case emptyData
    case downloadFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无效的音频 URL"
        case .emptyData:
            return "下载的数据为空"
        case .downloadFailed:
            return "下载失败"
        }
    }
}
