// Core/Common/Download/FileDownloadManager.swift

import Foundation
import Combine

/// 文件下载管理器
/// 支持下载进度、断点续传、并发下载
final class FileDownloadManager: NSObject {
    static let shared = FileDownloadManager()
    
    
    /// 最大并发下载数
    private let maxConcurrentDownloads = 3
    
    /// 下载任务队列
    private var downloadTasks: [String: DownloadTask] = [:]
    private let taskLock = NSLock()
    
    /// 等待队列
    private var waitingQueue: [DownloadRequest] = []
    
    /// URLSession
    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 300
        return URLSession(configuration: config, delegate: self, delegateQueue: .main)
    }()
    
    
    private override init() {
        super.init()
    }
    
    // - Public Methods
    
    /// 下载文件
    /// - url: 文件 URL
    /// - type: 文件类型
    /// - progress: 进度回调
    /// - completion: 完成回调
    /// - Returns: 下载任务 ID
    @discardableResult
    func download(
        url: String,
        type: FileType = .file,
        progress: ((Double) -> Void)? = nil,
        completion: @escaping (Result<URL, Error>) -> Void
    ) -> String {
        let taskId = generateTaskId(for: url)
        
        // 检查是否已缓存
        if let cachedPath = FileCacheManager.shared.getCachedFilePath(url: url, type: type) {
            #if DEBUG
            print("[FileDownloadManager] 命中缓存: \(cachedPath.lastPathComponent)")
            #endif
            completion(.success(cachedPath))
            return taskId
        }
        
        // 检查是否正在下载
        taskLock.lock()
        if let existingTask = downloadTasks[taskId] {
            taskLock.unlock()
            // 添加回调
            existingTask.addCallback(progress: progress, completion: completion)
            return taskId
        }
        taskLock.unlock()
        
        // 创建下载请求
        let request = DownloadRequest(
            taskId: taskId,
            url: url,
            type: type,
            progress: progress,
            completion: completion
        )
        
        // 检查并发数
        taskLock.lock()
        let currentCount = downloadTasks.count
        taskLock.unlock()
        
        if currentCount >= maxConcurrentDownloads {
            // 添加到等待队列
            waitingQueue.append(request)
            #if DEBUG
            print("[FileDownloadManager] 添加到等待队列: \(url)")
            #endif
        } else {
            // 开始下载
            startDownload(request: request)
        }
        
        return taskId
    }
    
    /// 取消下载
    func cancelDownload(taskId: String) {
        taskLock.lock()
        if let task = downloadTasks[taskId] {
            task.sessionTask?.cancel()
            downloadTasks.removeValue(forKey: taskId)
        }
        // 从等待队列移除
        waitingQueue.removeAll { $0.taskId == taskId }
        taskLock.unlock()
        
        #if DEBUG
        print("[FileDownloadManager] 取消下载: \(taskId)")
        #endif
    }
    
    /// 取消所有下载
    func cancelAllDownloads() {
        taskLock.lock()
        for task in downloadTasks.values {
            task.sessionTask?.cancel()
        }
        downloadTasks.removeAll()
        waitingQueue.removeAll()
        taskLock.unlock()
        
        #if DEBUG
        print("[FileDownloadManager] 取消所有下载")
        #endif
    }
    
    /// 获取下载进度
    func getProgress(taskId: String) -> Double {
        taskLock.lock()
        let progress = downloadTasks[taskId]?.progress ?? 0
        taskLock.unlock()
        return progress
    }
    
    /// 检查是否正在下载
    func isDownloading(url: String) -> Bool {
        let taskId = generateTaskId(for: url)
        taskLock.lock()
        let isDownloading = downloadTasks[taskId] != nil
        taskLock.unlock()
        return isDownloading
    }
    
    // - Private Methods
    
    private func generateTaskId(for url: String) -> String {
        return url.md5()
    }
    
    private func startDownload(request: DownloadRequest) {
        guard let remoteURL = URL(string: request.url) else {
            request.completion(.failure(DownloadError.invalidURL))
            return
        }
        
        #if DEBUG
        print("[FileDownloadManager] 开始下载: \(request.url)")
        #endif
        
        // 创建下载任务
        let downloadTask = DownloadTask(request: request)
        
        taskLock.lock()
        downloadTasks[request.taskId] = downloadTask
        taskLock.unlock()
        
        // 开始下载
        let sessionTask = session.downloadTask(with: remoteURL)
        downloadTask.sessionTask = sessionTask
        sessionTask.resume()
    }
    
    private func processNextInQueue() {
        taskLock.lock()
        guard !waitingQueue.isEmpty else {
            taskLock.unlock()
            return
        }
        
        let currentCount = downloadTasks.count
        guard currentCount < maxConcurrentDownloads else {
            taskLock.unlock()
            return
        }
        
        let request = waitingQueue.removeFirst()
        taskLock.unlock()
        
        startDownload(request: request)
    }
    
    private func completeTask(taskId: String, result: Result<URL, Error>) {
        taskLock.lock()
        guard let task = downloadTasks[taskId] else {
            taskLock.unlock()
            return
        }
        downloadTasks.removeValue(forKey: taskId)
        taskLock.unlock()
        
        // 通知所有回调
        task.notifyCompletion(result: result)
        
        // 处理等待队列中的下一个任务
        processNextInQueue()
    }
}


extension FileDownloadManager: URLSessionDownloadDelegate {
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let originalURL = downloadTask.originalRequest?.url?.absoluteString else { return }
        
        let taskId = generateTaskId(for: originalURL)
        
        taskLock.lock()
        guard let task = downloadTasks[taskId] else {
            taskLock.unlock()
            return
        }
        taskLock.unlock()
        
        do {
            // 移动到缓存目录
            let cachedURL = try FileCacheManager.shared.moveToCache(
                from: location,
                url: originalURL,
                type: task.request.type
            )
            
            #if DEBUG
            print("[FileDownloadManager] 下载完成: \(cachedURL.lastPathComponent)")
            #endif
            
            completeTask(taskId: taskId, result: .success(cachedURL))
        } catch {
            #if DEBUG
            print("[FileDownloadManager] 保存文件失败: \(error)")
            #endif
            completeTask(taskId: taskId, result: .failure(error))
        }
    }
    
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard let originalURL = downloadTask.originalRequest?.url?.absoluteString else { return }
        
        let taskId = generateTaskId(for: originalURL)
        
        taskLock.lock()
        guard let task = downloadTasks[taskId] else {
            taskLock.unlock()
            return
        }
        taskLock.unlock()
        
        let progress = totalBytesExpectedToWrite > 0 ?
            Double(totalBytesWritten) / Double(totalBytesExpectedToWrite) : 0
        
        task.updateProgress(progress)
    }
    
    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        guard let error = error,
              let originalURL = task.originalRequest?.url?.absoluteString else { return }
        
        let taskId = generateTaskId(for: originalURL)
        
        #if DEBUG
        print("[FileDownloadManager] 下载失败: \(error)")
        #endif
        
        completeTask(taskId: taskId, result: .failure(error))
    }
}

// - Download Request

private struct DownloadRequest {
    let taskId: String
    let url: String
    let type: FileType
    let progress: ((Double) -> Void)?
    let completion: (Result<URL, Error>) -> Void
}

// - Download Task

private class DownloadTask {
    let request: DownloadRequest
    var sessionTask: URLSessionDownloadTask?
    var progress: Double = 0
    
    private var progressCallbacks: [(Double) -> Void] = []
    private var completionCallbacks: [(Result<URL, Error>) -> Void] = []
    private let callbackLock = NSLock()
    
    init(request: DownloadRequest) {
        self.request = request
        if let progress = request.progress {
            progressCallbacks.append(progress)
        }
        completionCallbacks.append(request.completion)
    }
    
    func addCallback(progress: ((Double) -> Void)?, completion: @escaping (Result<URL, Error>) -> Void) {
        callbackLock.lock()
        if let progress = progress {
            progressCallbacks.append(progress)
        }
        completionCallbacks.append(completion)
        callbackLock.unlock()
        
        // 立即通知当前进度
        if let progress = progress, self.progress > 0 {
            progress(self.progress)
        }
    }
    
    func updateProgress(_ progress: Double) {
        self.progress = progress
        
        callbackLock.lock()
        let callbacks = progressCallbacks
        callbackLock.unlock()
        
        for callback in callbacks {
            callback(progress)
        }
    }
    
    func notifyCompletion(result: Result<URL, Error>) {
        callbackLock.lock()
        let callbacks = completionCallbacks
        callbackLock.unlock()
        
        for callback in callbacks {
            callback(result)
        }
    }
}

// - Download Error

enum DownloadError: Error, LocalizedError {
    case invalidURL
    case networkError
    case cancelled
    case saveFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "无效的下载地址"
        case .networkError:
            return "网络错误"
        case .cancelled:
            return "下载已取消"
        case .saveFailed:
            return "保存文件失败"
        }
    }
}

// - Combine Extension

extension FileDownloadManager {
    /// 使用 Combine 下载文件
    func downloadPublisher(url: String, type: FileType = .file) -> AnyPublisher<DownloadProgress, Error> {
        let subject = PassthroughSubject<DownloadProgress, Error>()
        
        download(
            url: url,
            type: type,
            progress: { progress in
                subject.send(DownloadProgress(progress: progress, isCompleted: false, localURL: nil))
            },
            completion: { result in
                switch result {
                case .success(let url):
                    subject.send(DownloadProgress(progress: 1.0, isCompleted: true, localURL: url))
                    subject.send(completion: .finished)
                case .failure(let error):
                    subject.send(completion: .failure(error))
                }
            }
        )
        
        return subject.eraseToAnyPublisher()
    }
}

/// 下载进度
struct DownloadProgress {
    let progress: Double
    let isCompleted: Bool
    let localURL: URL?
}
