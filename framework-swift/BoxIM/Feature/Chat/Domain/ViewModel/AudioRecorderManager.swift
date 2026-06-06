// Feature/Chat/Domain/ViewModel/AudioRecorderManager.swift

import Foundation
import AVFoundation
import Combine

/// 语音录制管理器
/// 用于录制语音消息
@MainActor
final class AudioRecorderManager: NSObject, ObservableObject {
    static let shared = AudioRecorderManager()
    
    @Published var isRecording: Bool = false
    @Published var duration: Int = 0 // 录音时长


    @Published var amplitude: Float = 0 // 音量振幅


    
    private var audioRecorder: AVAudioRecorder?
    private var outputURL: URL?
    private var startTime: Date?
    private var timer: Timer?
    
    private override init() {
        super.init()
    }
    
    
    /// 开始录音
    func startRecording() throws {
        guard !isRecording else {
            throw NSError(domain: "AudioRecorderManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Already recording"])
        }
        
        // 配置音频会话
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try session.setActive(true)
        
        // 创建输出文件
        let fileName = "voice_\(Int(Date().timeIntervalSince1970)).m4a"
        outputURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)
        
        guard let url = outputURL else {
            throw NSError(domain: "AudioRecorderManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create output URL"])
        }
        
        // 录音配置
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            AVEncoderBitRateKey: 96000
        ]
        
        // 创建录音器
        audioRecorder = try AVAudioRecorder(url: url, settings: settings)
        audioRecorder?.isMeteringEnabled = true
        audioRecorder?.delegate = self
        
        // 开始录音
        guard audioRecorder?.record() == true else {
            throw NSError(domain: "AudioRecorderManager", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to start recording"])
        }
        
        startTime = Date()
        isRecording = true
        duration = 0
        
        // 启动计时器和音量监听
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, self.isRecording else { return }
            
            // 更新音量
            self.audioRecorder?.updateMeters()
            self.amplitude = self.audioRecorder?.averagePower(forChannel: 0) ?? -160
            
            // 更新时长
            if let start = self.startTime {
                self.duration = Int(Date().timeIntervalSince(start))
            }
        }
    }
    
    /// 停止录音
    /// @return 录音结果，如果时长 < 1秒则返回 nil
    func stopRecording() -> (url: URL, duration: Int)? {
        timer?.invalidate()
        timer = nil
        
        audioRecorder?.stop()
        audioRecorder = nil
        
        isRecording = false
        
        guard let url = outputURL, duration >= 1 else {
            // 录音时长太短，删除文件
            if let url = outputURL {
                try? FileManager.default.removeItem(at: url)
            }
            outputURL = nil
            duration = 0
            return nil
        }
        
        let result = (url: url, duration: duration)
        outputURL = nil
        duration = 0
        
        return result
    }
    
    /// 取消录音
    func cancelRecording() {
        timer?.invalidate()
        timer = nil
        
        audioRecorder?.stop()
        audioRecorder = nil
        
        // 删除录音文件
        if let url = outputURL {
            try? FileManager.default.removeItem(at: url)
        }
        outputURL = nil
        
        isRecording = false
        duration = 0
    }
}


extension AudioRecorderManager: AVAudioRecorderDelegate {
    nonisolated func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        Task { @MainActor in
            if !flag {
                isRecording = false
            }
        }
    }
    
    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        Task { @MainActor in
            isRecording = false
            #if DEBUG
            print("[AudioRecorderManager] 录音编码错误: \(error?.localizedDescription ?? "unknown")")
            #endif
        }
    }
}
