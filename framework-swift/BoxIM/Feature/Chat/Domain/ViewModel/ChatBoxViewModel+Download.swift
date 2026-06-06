import Foundation

/// ChatBoxViewModel 扩展：文件下载与打开
extension ChatBoxViewModel {
    // - Download File
    
    /// 下载并打开文件
    func downloadAndOpenFile(message: MessageEntity) {
        guard message.type == MessageType.file.rawValue else { return }
        
        // 解析文件内容
        guard let data = message.content.data(using: .utf8),
              let fileContent = try? JSONDecoder().decode(FileJsonContent.self, from: data),
              let urlString = fileContent.url,
              let url = URL(string: urlString) else {
            #if DEBUG
            print("[ChatBoxViewModel] Parse file content error")
            #endif
            return
        }
        
        // 下载文件到临时目录
        let fileName = fileContent.name ?? "file"
        let tempDir = FileManager.default.temporaryDirectory
        let localUrl = tempDir.appendingPathComponent(fileName)
        
        isUploading = true // 复用上传状态显示下载进度


        
        URLSession.shared.downloadTask(with: url) { [weak self] tempUrl, _, error in
            DispatchQueue.main.async {
                self?.isUploading = false
                
                if let error = error {
                    #if DEBUG
                    print("[ChatBoxViewModel] Download file error: \(error)")
                    #endif
                    return
                }
                
                guard let tempUrl = tempUrl else { return }
                
                do {
                    // 如果目标文件已存在，先删除
                    if FileManager.default.fileExists(atPath: localUrl.path) {
                        try FileManager.default.removeItem(at: localUrl)
                    }
                    
                    // 移动到目标位置
                    try FileManager.default.moveItem(at: tempUrl, to: localUrl)
                    
                    // 通知打开文件
                    // 这里暂时只打印日志，实际可以通过 NotificationCenter 通知 UI 层处理
                    #if DEBUG
                    print("[ChatBoxViewModel] File downloaded to: \(localUrl)")
                    #endif
                } catch {
                    #if DEBUG
                    print("[ChatBoxViewModel] Save file error: \(error)")
                    #endif
                }
            }
        }.resume()
    }
}

