// Core/Data/Network/Upload/FileUploadManager.swift

import Foundation
import Combine
import UIKit

/// 文件上传响应
struct FileUploadResponse: Codable {
    let url: String?
    let originUrl: String?
    let thumbUrl: String?
    let width: Int?
    let height: Int?
    let bestUrl: String? // 最佳 URL


    
    var effectiveUrl: String {
        return originUrl ?? thumbUrl ?? url ?? ""
    }
}

/// 视频上传响应
struct VideoUploadResponse: Codable {
    let videoUrl: String?
    let coverUrl: String?
    let duration: Int?
    let bestUrl: String? // 最佳 URL


    
    var effectiveVideoUrl: String {
        return videoUrl ?? bestUrl ?? ""
    }
}

/// 文件上传管理器
final class FileUploadManager {
    static let shared = FileUploadManager()
    
    private let networkService: NetworkService
    
    private init() {
        networkService = NetworkService.shared
    }
    
    // - Upload Image
    
    /// 上传图片
    func uploadImage(
        data: Data,
        fileName: String,
        isPermanent: Bool = false,
        thumbSize: Int = 200
    ) -> AnyPublisher<FileUploadResponse, Error> {
        // 使用 requestPublisher，Moya 会自动处理 multipart 上传
        // 正确传递 isPermanent 和 thumbSize 参数
        return networkService.requestPublisher(
            BoxIMAPI.uploadImage(
                data: data,
                fileName: fileName,
                isPermanent: isPermanent,
                thumbSize: thumbSize
            )
        )
    }
    
    /// 上传图片
    func uploadImage(
        image: UIImage,
        isPermanent: Bool = false,
        thumbSize: Int = 200
    ) -> AnyPublisher<FileUploadResponse, Error> {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            return Fail(error: NSError(domain: "FileUploadManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "无法转换图片"]))
                .eraseToAnyPublisher()
        }
        
        let fileName = "image_\(Int64(Date().timeIntervalSince1970 * 1000)).jpg"
        return uploadImage(data: imageData, fileName: fileName, isPermanent: isPermanent, thumbSize: thumbSize)
    }
    
    /// 上传图片
    func uploadImage(
        image: UIImage,
        isPermanent: Bool = false,
        thumbSize: Int = 200,
        onProgress: @escaping (Int) -> Void
    ) -> AnyPublisher<FileUploadResponse, Error> {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            return Fail(error: NSError(domain: "FileUploadManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "无法转换图片"]))
                .eraseToAnyPublisher()
        }
        let fileName = "image_\(Int64(Date().timeIntervalSince1970 * 1000)).jpg"
        return uploadImageWithProgress(
            BoxIMAPI.uploadImage(data: imageData, fileName: fileName, isPermanent: isPermanent, thumbSize: thumbSize),
            onProgress: onProgress
        )
    }
    
    /// 上传请求带进度
    private func uploadImageWithProgress<T: Decodable>(
        _ target: BoxIMAPI,
        onProgress: @escaping (Int) -> Void
    ) -> AnyPublisher<T, Error> {
        return Future<T, Error> { [weak self] promise in
            self?.networkService.requestWithProgress(target, progress: { p in
                onProgress(Int(min(99, p * 100)))
            }, completion: { (result: Result<T, Error>) in
                onProgress(100)
                promise(result)
            })
        }.eraseToAnyPublisher()
    }
    
    // - Upload Video
    
    /// 上传视频
    func uploadVideo(data: Data, fileName: String) -> AnyPublisher<VideoUploadResponse, Error> {
        return networkService.requestPublisher(BoxIMAPI.uploadVideo(data: data, fileName: fileName))
    }
    
    /// 上传视频
    func uploadVideo(data: Data, fileName: String, onProgress: @escaping (Int) -> Void) -> AnyPublisher<VideoUploadResponse, Error> {
        return uploadImageWithProgress(BoxIMAPI.uploadVideo(data: data, fileName: fileName), onProgress: onProgress)
    }
    
    // - Upload File
    
    /// 上传文件
    func uploadFile(data: Data, fileName: String, onProgress: @escaping (Int) -> Void) -> AnyPublisher<FileUploadResponse, Error> {
        return uploadImageWithProgress(BoxIMAPI.uploadFile(data: data, fileName: fileName), onProgress: onProgress)
            .tryMap { (urlString: String) -> FileUploadResponse in
                return FileUploadResponse(
                    url: urlString,
                    originUrl: urlString,
                    thumbUrl: nil,
                    width: nil,
                    height: nil,
                    bestUrl: urlString
                )
            }
            .eraseToAnyPublisher()
    }
    
    /// 上传文件
    /// 文件上传 API 返回的 data 是字符串 URL，需要特殊处理
    func uploadFile(data: Data, fileName: String) -> AnyPublisher<FileUploadResponse, Error> {
        // 文件上传 API 返回格式: {"code":200,"message":"","data":"https://..."}
        // data 字段是字符串，不是字典，需要特殊处理
        return networkService.requestPublisher(BoxIMAPI.uploadFile(data: data, fileName: fileName))
            .tryMap { (urlString: String) -> FileUploadResponse in
                // 将字符串 URL 转换为 FileUploadResponse
                return FileUploadResponse(
                    url: urlString,
                    originUrl: urlString,
                    thumbUrl: nil,
                    width: nil,
                    height: nil,
                    bestUrl: urlString
                )
            }
            .eraseToAnyPublisher()
    }
    
    // - Upload Voice
    
    /// 上传语音
    /// 文件上传 API 返回的 data 是字符串 URL，需要特殊处理
    func uploadVoice(data: Data, fileName: String) -> AnyPublisher<FileUploadResponse, Error> {
        // 文件上传 API 返回格式: {"code":200,"message":"","data":"https://..."}
        // data 字段是字符串，不是字典，需要特殊处理
        return networkService.requestPublisher(BoxIMAPI.uploadVoice(data: data, fileName: fileName))
            .tryMap { (urlString: String) -> FileUploadResponse in
                // 将字符串 URL 转换为 FileUploadResponse
                return FileUploadResponse(
                    url: urlString,
                    originUrl: urlString,
                    thumbUrl: nil,
                    width: nil,
                    height: nil,
                    bestUrl: urlString
                )
            }
            .eraseToAnyPublisher()
    }
}
