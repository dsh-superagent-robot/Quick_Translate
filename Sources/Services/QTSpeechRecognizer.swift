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
    case qtModelPreparing
    case qtNeedsNetwork
    case qtModelDownloadFailed(String)
    case qtSherpaStartFailed

    var errorDescription: String? {
        switch self {
        case .qtNilRecognizer: "当前语言暂不支持语音识别"
        case .qtNotAuthorized: "需要语音识别权限才能语音输入，请前往系统设置授权"
        case .qtNotPermittedToRecord: "需要麦克风权限才能语音输入，请前往系统设置授权"
        case .qtRecognizerUnavailable: "语音识别服务暂时不可用"
        case .qtNoSpeechDetected: "没有检测到语音，请重试"
        case .qtAudioSessionFailed: "无法启动录音，请检查音频设备"
        case .qtModelPreparing: "离线语音模型正在准备，请稍后再试"
        case .qtNeedsNetwork: "离线语音识别尚未准备完毕，请连接网络后重试"
        case .qtModelDownloadFailed(let qtMessage): "离线语音模型下载失败：\(qtMessage)"
        case .qtSherpaStartFailed: "离线语音识别启动失败，请重试"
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
    private let qtModels = QTSpeechModelManager.shared
    private var qtRecognizer: SFSpeechRecognizer?
    private var qtRequest: SFSpeechAudioBufferRecognitionRequest?
    private var qtTask: SFSpeechRecognitionTask?
    private var qtHasSpeech = false
    private var qtStopRequested = false
    private var qtLanguageID = "en"
    private var qtSherpaSession: QTSherpaMicrophoneSession?
    private var qtStableWorkItem: DispatchWorkItem?

    var qtIsAvailable: Bool {
        qtRecognizer?.isAvailable ?? false
    }

    static func qtRequestPermissions() async -> (speech: Bool, microphone: Bool) {
        let qtMicrophone = await qtRequestMicrophonePermission()
        let qtSpeech = await qtRequestSpeechPermission()
        return (qtSpeech, qtMicrophone)
    }

    private static func qtRequestMicrophonePermission() async -> Bool {
        if AVAudioSession.sharedInstance().recordPermission == .granted { return true }
        return await withCheckedContinuation { qtContinuation in
            AVAudioSession.sharedInstance().requestRecordPermission { qtGranted in
                qtContinuation.resume(returning: qtGranted)
            }
        }
    }

    private static func qtRequestSpeechPermission() async -> Bool {
        switch SFSpeechRecognizer.authorizationStatus() {
        case .authorized: return true
        case .denied, .restricted: return false
        case .notDetermined:
            return await withCheckedContinuation { qtContinuation in
                SFSpeechRecognizer.requestAuthorization { qtStatus in
                    qtContinuation.resume(returning: qtStatus == .authorized)
                }
            }
        @unknown default: return false
        }
    }

    func qtStart(localeIdentifier: String) async throws {
        guard !qtIsRecording, !qtIsStarting else { return }
        qtError = nil
        qtTranscript = ""
        qtHasSpeech = false
        qtStopRequested = false
        qtIsStarting = true
        defer { qtIsStarting = false }

        guard await Self.qtRequestMicrophonePermission() else {
            throw QTSpeechError.qtNotPermittedToRecord
        }
        guard await Self.qtRequestSpeechPermission() else {
            throw QTSpeechError.qtNotAuthorized
        }

        qtLanguageID = QTSpeechLanguageRoute.qtBaseCode(localeIdentifier)
        if let qtRecognizer = SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier)),
           qtRecognizer.isAvailable {
            try qtStartApple(qtRecognizer: qtRecognizer)
        } else {
            try qtStartSherpa(qtPrefix: "")
        }
    }

    private func qtStartApple(qtRecognizer: SFSpeechRecognizer) throws {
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
            try qtSession.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowBluetoothHFP])
            try qtSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            throw QTSpeechError.qtAudioSessionFailed
        }

        let qtInput = qtAudioEngine.inputNode
        let qtFormat = qtInput.outputFormat(forBus: 0)
        qtInput.removeTap(onBus: 0)
        qtInput.installTap(onBus: 0, bufferSize: 1_024, format: qtFormat) { [weak self] qtBuffer, _ in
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
                self?.qtHandleApple(qtResult: qtResult, qtRecognitionError: qtError, qtRequest: qtRequest)
            }
        }
        qtIsRecording = true
    }

    private func qtStartSherpa(qtPrefix: String) throws {
        guard QTSpeechLanguageRoute.qtIsSupported(qtLanguageID) else {
            throw QTSpeechError.qtNilRecognizer
        }
        guard let qtDirectory = qtModels.qtDirectory(for: qtLanguageID),
              qtModels.qtIsInstalled(for: qtLanguageID) else {
            qtModels.qtStartIfNeeded()
            switch qtModels.qtStatus {
            case .qtFailed(let qtMessage):
                throw QTSpeechError.qtModelDownloadFailed(qtMessage)
            case .qtDownloading:
                throw QTSpeechError.qtModelPreparing
            case .qtNotDownloaded, .qtDownloaded:
                throw qtModels.qtNetworkAvailable ? QTSpeechError.qtModelPreparing : QTSpeechError.qtNeedsNetwork
            }
        }

        let qtSession = QTSherpaMicrophoneSession()
        do {
            try qtSession.qtStart(
                qtModelDirectory: qtDirectory,
                qtLanguageID: qtLanguageID,
                qtPrefix: qtPrefix,
                qtOnUpdate: { [weak self] qtText in
                    Task { @MainActor in
                        self?.qtApplySherpa(qtText)
                    }
                },
                qtOnLevel: { [weak self] qtValue in
                    Task { @MainActor in
                        self?.qtPushLevel(qtValue)
                    }
                },
                qtOnError: { [weak self] qtError in
                    Task { @MainActor in
                        self?.qtHandleSherpaError(qtError)
                    }
                }
            )
        } catch {
            throw QTSpeechError.qtSherpaStartFailed
        }
        qtSherpaSession = qtSession
        qtTranscript = qtPrefix
        qtIsRecording = true
    }

    private func qtApplySherpa(_ qtText: String) {
        guard qtIsRecording else { return }
        if qtTranscript != qtText {
            qtTranscript = qtText
            qtHasSpeech = true
            qtResetStableTimer()
        }
    }

    private func qtHandleSherpaError(_ qtError: Error) {
        guard qtIsRecording else { return }
        self.qtError = (qtError as? LocalizedError)?.errorDescription ?? qtError.localizedDescription
        _ = qtSherpaSession?.qtStop()
        qtSherpaSession = nil
        qtCancelStableTimer()
        qtIsRecording = false
    }

    private func qtHandleApple(
        qtResult: SFSpeechRecognitionResult?,
        qtRecognitionError: Error?,
        qtRequest: SFSpeechAudioBufferRecognitionRequest
    ) {
        guard qtIsRecording, self.qtRequest === qtRequest else { return }
        if let qtResult {
            let qtText = qtResult.bestTranscription.formattedString
            if qtText != qtTranscript {
                qtTranscript = qtText
                if !qtText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    qtHasSpeech = true
                    qtResetStableTimer()
                }
            }
            if qtResult.isFinal {
                qtStopRequested = true
                qtFinishApple()
                return
            }
        }
        if let qtRecognitionError, qtIsRecording {
            if qtHasSpeech {
                qtAttemptSherpaFallback()
            } else {
                qtError = QTSpeechError.qtNoSpeechDetected.localizedDescription
                qtFinishApple()
            }
        }
    }

    private func qtAttemptSherpaFallback() {
        let qtPrefix = qtTranscript
        qtTearDownApple()
        do {
            try qtStartSherpa(qtPrefix: qtPrefix)
        } catch {
            qtError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            qtIsRecording = false
            qtCancelStableTimer()
        }
    }

    func qtClearTranscript() {
        qtTranscript = ""
    }

    func qtStop() {
        guard qtIsRecording else { return }
        qtCancelStableTimer()
        if let qtSession = qtSherpaSession {
            let qtFinal = qtSession.qtStop()
            if !qtFinal.isEmpty { qtTranscript = qtFinal }
            qtSherpaSession = nil
            qtIsRecording = false
            return
        }
        qtStopRequested = true
        qtRequest?.endAudio()
        qtFinishApple()
    }

    func qtCancel() {
        qtCancelStableTimer()
        qtTearDownApple()
        if let qtSession = qtSherpaSession {
            qtSession.qtCancel()
        }
        qtSherpaSession = nil
        qtIsRecording = false
    }

    private func qtTearDownApple() {
        guard qtAudioEngine.isRunning || qtRequest != nil || qtTask != nil else { return }
        qtAudioEngine.stop()
        qtAudioEngine.inputNode.removeTap(onBus: 0)
        qtTask?.cancel()
        qtTask = nil
        qtRequest = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func qtFinishApple() {
        qtCancelStableTimer()
        qtTearDownApple()
        qtIsRecording = false
    }

    private func qtResetStableTimer() {
        qtStableWorkItem?.cancel()
        let qtWork = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                self?.qtStop()
            }
        }
        qtStableWorkItem = qtWork
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: qtWork)
    }

    private func qtCancelStableTimer() {
        qtStableWorkItem?.cancel()
        qtStableWorkItem = nil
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
