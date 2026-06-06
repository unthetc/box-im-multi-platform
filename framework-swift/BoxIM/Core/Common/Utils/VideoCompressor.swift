// Core/Common/Utils/VideoCompressor.swift

import Foundation
import AVFoundation
import Photos

/// 视频压缩工具
/// 解决视频上传失败的问题
final class VideoCompressor {
    static let shared = VideoCompressor()
    
    private init() {}
    
    /// 压缩视频并返回压缩后的 URL 和 Data
    /// - sourceURL: 原始视频 URL
    /// - maxSizeMB: 最大文件大小，默认 50MB
    /// - completion: 完成回调，返回压缩后的 Data、文件名、时长
    func compressVideo(
        sourceURL: URL,
        maxSizeMB: Int = 50,
        completion: @escaping (Result<(data: Data, fileName: String, duration: Int), Error>) -> Void
    ) {
        let asset = AVAsset(url: sourceURL)
        
        // 获取视频时长
        let duration = Int(CMTimeGetSeconds(asset.duration))
        
        // 检查原始文件大小
        if let attributes = try? FileManager.default.attributesOfItem(atPath: sourceURL.path),
           let fileSize = attributes[.size] as? UInt64 {
            let fileSizeMB = Double(fileSize) / (1024 * 1024)
            
            #if DEBUG
            print("[VideoCompressor] 原始视频大小: \(String(format: "%.2f", fileSizeMB))MB, 时长: \(duration)秒")
            #endif
            
            // 如果文件大小在限制内且是 MP4 格式，直接使用
            if fileSizeMB <= Double(maxSizeMB) && sourceURL.pathExtension.lowercased() == "mp4" {
                if let data = try? Data(contentsOf: sourceURL) {
                    let fileName = "video_\(Int64(Date().timeIntervalSince1970 * 1000)).mp4"
                    completion(.success((data: data, fileName: fileName, duration: duration)))
                    return
                }
            }
        }
        
        // 需要压缩或转换格式
        exportVideo(asset: asset, duration: duration, maxSizeMB: maxSizeMB, completion: completion)
    }
    
    /// 从 PHAsset 获取视频并压缩
    func compressVideoFromPHAsset(
        assetIdentifier: String,
        maxSizeMB: Int = 50,
        completion: @escaping (Result<(data: Data, fileName: String, duration: Int), Error>) -> Void
    ) {
        let fetchResult = PHAsset.fetchAssets(withLocalIdentifiers: [assetIdentifier], options: nil)
        
        guard let phAsset = fetchResult.firstObject else {
            completion(.failure(NSError(domain: "VideoCompressor", code: -1, userInfo: [NSLocalizedDescriptionKey: "无法获取视频资源"])))
            return
        }
        
        let options = PHVideoRequestOptions()
        options.version = .current
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true
        
        PHImageManager.default().requestAVAsset(forVideo: phAsset, options: options) { [weak self] (avAsset, _, _) in
            guard let self = self, let avAsset = avAsset else {
                DispatchQueue.main.async {
                    completion(.failure(NSError(domain: "VideoCompressor", code: -2, userInfo: [NSLocalizedDescriptionKey: "无法加载视频"])))
                }
                return
            }
            
            let duration = Int(CMTimeGetSeconds(avAsset.duration))
            self.exportVideo(asset: avAsset, duration: duration, maxSizeMB: maxSizeMB, completion: completion)
        }
    }
    
    private func exportVideo(
        asset: AVAsset,
        duration: Int,
        maxSizeMB: Int,
        completion: @escaping (Result<(data: Data, fileName: String, duration: Int), Error>) -> Void
    ) {
        // 创建临时输出文件
        let outputURL = FileManager.default.temporaryDirectory.appendingPathComponent("compressed_\(UUID().uuidString).mp4")
        
        // 清理旧文件
        try? FileManager.default.removeItem(at: outputURL)
        
        guard let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetMediumQuality) else {
            completion(.failure(NSError(domain: "VideoCompressor", code: -3, userInfo: [NSLocalizedDescriptionKey: "无法创建导出会话"])))
            return
        }
        
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .mp4
        exportSession.shouldOptimizeForNetworkUse = true
        
        #if DEBUG
        print("[VideoCompressor] 开始压缩视频...")
        #endif
        
        exportSession.exportAsynchronously { [weak self] in
            DispatchQueue.main.async {
                switch exportSession.status {
                case .completed:
                    if let data = try? Data(contentsOf: outputURL) {
                        let fileSizeMB = Double(data.count) / (1024 * 1024)
                        #if DEBUG
                        print("[VideoCompressor] 压缩完成，大小: \(String(format: "%.2f", fileSizeMB))MB")
                        #endif
                        
                        let fileName = "video_\(Int64(Date().timeIntervalSince1970 * 1000)).mp4"
                        completion(.success((data: data, fileName: fileName, duration: duration)))
                        
                        // 清理临时文件
                        try? FileManager.default.removeItem(at: outputURL)
                    } else {
                        completion(.failure(NSError(domain: "VideoCompressor", code: -4, userInfo: [NSLocalizedDescriptionKey: "无法读取压缩后的视频"])))
                    }
                    
                case .failed:
                    let error = exportSession.error ?? NSError(domain: "VideoCompressor", code: -5, userInfo: [NSLocalizedDescriptionKey: "视频压缩失败"])
                    #if DEBUG
                    print("[VideoCompressor] 压缩失败: \(error)")
                    #endif
                    completion(.failure(error))
                    
                case .cancelled:
                    completion(.failure(NSError(domain: "VideoCompressor", code: -6, userInfo: [NSLocalizedDescriptionKey: "视频压缩被取消"])))
                    
                default:
                    completion(.failure(NSError(domain: "VideoCompressor", code: -7, userInfo: [NSLocalizedDescriptionKey: "未知错误"])))
                }
            }
        }
    }
}
