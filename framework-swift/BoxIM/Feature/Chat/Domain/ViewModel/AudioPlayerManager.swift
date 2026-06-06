// Feature/Chat/Domain/ViewModel/AudioPlayerManager.swift

import Foundation
import AVFoundation
import Combine

/// 音频播放管理器
/// 使用 AudioCacheManager 进行下载和缓存
final class AudioPlayerManager: NSObject {
    static let shared = AudioPlayerManager()
    
    private var audioPlayer: AVAudioPlayer?
    private var currentPlayingUrl: String?
    private let playingUrlSubject = CurrentValueSubject<String?, Never>(nil)
    
    // 下载进度
    private let downloadProgressSubject = CurrentValueSubject<Double, Never>(0)
    
    // 下载状态
    private let isDownloadingSubject = CurrentValueSubject<Bool, Never>(false)
    
    var playingUrlPublisher: AnyPublisher<String?, Never> {
        return playingUrlSubject.eraseToAnyPublisher()
    }
    
    var downloadProgressPublisher: AnyPublisher<Double, Never> {
        return downloadProgressSubject.eraseToAnyPublisher()
    }
    
    var isDownloadingPublisher: AnyPublisher<Bool, Never> {
        return isDownloadingSubject.eraseToAnyPublisher()
    }
    
    private override init() {
        super.init()
        setupAudioSession()
    }
    
    
    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            #if DEBUG
            print("[AudioPlayerManager] Setup audio session error: \(error)")
            #endif
        }
    }
    
    
    /// 播放语音
    /// 使用缓存，先下载再播放
    func playVoice(url: String) {
        // 如果正在播放，则停止
        if currentPlayingUrl == url && audioPlayer?.isPlaying == true {
            stopVoice()
            return
        }
        
        // 停止当前播放
        stopVoice()
        
        // 更新播放状态
        currentPlayingUrl = url
        playingUrlSubject.send(url)
        
        // 下载并播放
        if url.hasPrefix("http://") || url.hasPrefix {


            downloadAndPlay(url: url)
        } else {
            // 本地文件直接播放
            playLocalFile(path: url)
        }
    }
    
    /// 预下载语音文件
    func preloadVoice(url: String) {
        guard url.hasPrefix("http://") || url.hasPrefix else { return }


        guard !AudioCacheManager.shared.isCached(url: url) else { return }
        
        AudioCacheManager.shared.getAudioFile(url: url) { _ in
            // 预下载完成，不需要处理
        }
    }
    
    /// 检查语音是否已缓存
    func isCached(url: String) -> Bool {
        return AudioCacheManager.shared.isCached(url: url)
    }
    
    private func downloadAndPlay(url: String) {
        // 使用 AudioCacheManager 下载和缓存
        isDownloadingSubject.send(true)
        downloadProgressSubject.send(0)
        
        AudioCacheManager.shared.getAudioFile(
            url: url,
            progress: { [weak self] progress in
                self?.downloadProgressSubject.send(progress)
            },
            completion: { [weak self] result in
                guard let self = self else { return }
                
                self.isDownloadingSubject.send(false)
                self.downloadProgressSubject.send(1.0)
                
                switch result {
                case .success(let localURL):
                    // 检查是否仍然是当前要播放的 URL
                    guard self.currentPlayingUrl == url else { return }
                    self.playLocalFile(localURL: localURL)
                    
                case .failure(let error):
                    #if DEBUG
                    print("[AudioPlayerManager] Download audio error: \(error)")
                    #endif
                    self.stopVoice()
                }
            }
        )
    }
    
    private func playLocalFile(path: String) {
        // 尝试作为文件路径
        let fileURL: URL
        if path.hasPrefix("/") {
            fileURL = URL(fileURLWithPath: path)
        } else if let url = URL(string: path) {
            fileURL = url
        } else {
            stopVoice()
            return
        }
        
        playLocalFile(localURL: fileURL)
    }
    
    private func playLocalFile(localURL: URL) {
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: localURL)
            audioPlayer?.delegate = self
            audioPlayer?.prepareToPlay()
            audioPlayer?.play()
            
            #if DEBUG
            print("[AudioPlayerManager] 开始播放: \(localURL.lastPathComponent)")
            #endif
        } catch {
            #if DEBUG
            print("[AudioPlayerManager] Play audio error: \(error)")
            #endif
            stopVoice()
        }
    }
    
    
    /// 停止语音播放
    func stopVoice() {
        audioPlayer?.stop()
        audioPlayer = nil
        currentPlayingUrl = nil
        playingUrlSubject.send(nil)
        isDownloadingSubject.send(false)
    }
    
    
    /// 获取当前播放进度
    var currentTime: TimeInterval {
        return audioPlayer?.currentTime ?? 0
    }
    
    /// 获取总时长
    var duration: TimeInterval {
        return audioPlayer?.duration ?? 0
    }
    
    /// 是否正在播放
    var isPlaying: Bool {
        return audioPlayer?.isPlaying ?? false
    }
}


extension AudioPlayerManager: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        stopVoice()
    }
    
    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        #if DEBUG
        print("[AudioPlayerManager] Decode error: \(error?.localizedDescription ?? "unknown")")
        #endif
        stopVoice()
    }
}
