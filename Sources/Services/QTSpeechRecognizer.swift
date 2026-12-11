// Architecture: EventDrivenState
// Layer: Application
import Foundation
import AVFoundation
import Speech

enum QTSpeechError: Error, LocalizedError, Equatable {
    case qtNilRecognizer
    case qtNotAuthorized
    case qtNotPermittedToRecord
    case qtRecognizerUnavailable
    case qtNoSpeechDetected
    case qtAudioSessionFailed

    var errorDescription: String? {
        switch self {
        case .qtNilRecognizer: "当前语言暂不支持语音识别"
        case .qtNotAuthorized: "语音识别权限未开启，请前往系统设置授权"
        case .qtNotPermittedToRecord: "麦克风权限未开启，请前往系统设置授权"
        case .qtRecognizerUnavailable: "语音识别服务暂时不可用"
        case .qtNoSpeechDetected: "没有检测到语音，请重试"
        case .qtAudioSessionFailed: "无法启动录音，请检查音频设备"
        }
    }
}

@MainActor
final class QTSpeechRecognizer: ObservableObject {
    @Published private(set) var qtIsRecording = false
    @Published private(set) var qtIsStarting = false
    @Published private(set) var qtTranscript = ""
    @Published private(set) var qtLevels: [CGFloat] = Array(repeating: 0.1, count: 9)
    @Published var qtError: String?

    private let qtAudioEngine = AVAudioEngine()
    private var qtRecognizer: SFSpeechRecognizer?
    private var qtRequest: SFSpeechAudioBufferRecognitionRequest?
    private var qtTask: SFSpeechRecognitionTask?
    private var qtHasSpeech = false
    private var qtStopRequested = false

    var qtIsAvailable: Bool {
        qtRecognizer?.isAvailable ?? false
    }

    static func qtRequestPermissions() async -> (speech: Bool, microphone: Bool) {
        let qtSpeech = await withCheckedContinuation { qtContinuation in
            SFSpeechRecognizer.requestAuthorization { qtStatus in
                qtContinuation.resume(returning: qtStatus == .authorized)
            }
        }
        let qtMicrophone = await withCheckedContinuation { qtContinuation in
            AVAudioSession.sharedInstance().requestRecordPermission { qtGranted in
                qtContinuation.resume(returning: qtGranted)
            }
        }
        return (qtSpeech, qtMicrophone)
    }

    func qtStart(localeIdentifier: String) async throws {
        guard !qtIsRecording, !qtIsStarting else { return }
        qtError = nil
        qtTranscript = ""
        qtHasSpeech = false
        qtStopRequested = false
        qtIsStarting = true
        defer { qtIsStarting = false }

        let qtPermissions = await Self.qtRequestPermissions()
        guard qtPermissions.speech else { throw QTSpeechError.qtNotAuthorized }
        guard qtPermissions.microphone else { throw QTSpeechError.qtNotPermittedToRecord }

        guard let qtRecognizer = SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier)),
              qtRecognizer.isAvailable else {
            throw QTSpeechError.qtNilRecognizer
        }
        self.qtRecognizer = qtRecognizer
        let qtRequest = SFSpeechAudioBufferRecognitionRequest()
        qtRequest.shouldReportPartialResults = true
        qtRequest.taskHint = .dictation
        if qtRecognizer.supportsOnDeviceRecognition {
            qtRequest.requiresOnDeviceRecognition = true
        }
        self.qtRequest = qtRequest

        let qtSession = AVAudioSession.sharedInstance()
        do {
            try qtSession.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowBluetooth])
            try qtSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            throw QTSpeechError.qtAudioSessionFailed
        }

        let qtInput = qtAudioEngine.inputNode
        let qtFormat = qtInput.outputFormat(forBus: 0)
        qtInput.removeTap(onBus: 0)
        qtInput.installTap(onBus: 0, bufferSize: 2048, format: qtFormat) { [weak self] qtBuffer, _ in
            qtRequest.append(qtBuffer)
            let qtLevel = Self.qtLevel(from: qtBuffer)
            Task { @MainActor in
                self?.qtPushLevel(qtLevel)
            }
        }
        qtAudioEngine.prepare()
        try qtAudioEngine.start()

        qtTask = qtRecognizer.recognitionTask(with: qtRequest) { [weak self] qtResult, qtError in
            Task { @MainActor in
                self?.qtHandle(qtResult: qtResult, qtRecognitionError: qtError)
            }
        }
        qtIsRecording = true
    }

    private func qtHandle(qtResult: SFSpeechRecognitionResult?, qtRecognitionError: Error?) {
        if let qtResult {
            qtTranscript = qtResult.bestTranscription.formattedString
            if !qtTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                qtHasSpeech = true
            }
            if qtResult.isFinal {
                qtStopRequested = true
                qtFinishRecording()
            }
        }
        if let qtRecognitionError, qtIsRecording {
            _ = qtRecognitionError
            if qtHasSpeech {
                qtStopRequested = true
                qtFinishRecording()
            } else {
                qtError = QTSpeechError.qtNoSpeechDetected.localizedDescription
                qtFinishRecording()
            }
        }
    }

    func qtClearTranscript() {
        qtTranscript = ""
    }

    func qtStop() {
        guard qtIsRecording else { return }
        qtStopRequested = true
        qtRequest?.endAudio()
        qtFinishRecording()
    }

    private func qtFinishRecording() {
        if qtIsRecording {
            qtAudioEngine.stop()
            qtAudioEngine.inputNode.removeTap(onBus: 0)
            qtTask?.cancel()
            qtTask = nil
            qtRequest = nil
            qtIsRecording = false
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }

    private func qtPushLevel(_ qtLevel: CGFloat) {
        var qtNext = qtLevels
        qtNext.removeFirst()
        qtNext.append(max(0.05, min(1, qtLevel)))
        qtLevels = qtNext
    }

    private static func qtLevel(from qtBuffer: AVAudioPCMBuffer) -> CGFloat {
        guard let qtData = qtBuffer.floatChannelData?[0], qtBuffer.frameLength > 0 else { return 0.1 }
        var qtSum: Float = 0
        let qtCount = Int(qtBuffer.frameLength)
        for qtIndex in 0..<qtCount {
            let qtValue = qtData[qtIndex]
            qtSum += qtValue * qtValue
        }
        let qtRMS = sqrt(qtSum / Float(qtCount))
        return CGFloat(min(1, qtRMS * 12))
    }
}
