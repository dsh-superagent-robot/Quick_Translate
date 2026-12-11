// Architecture: EventDrivenState
// Layer: Application
import Foundation
import AVFoundation
import os

/// 麦克风 + sherpa-onnx 离线流式识别。所有推理在独立串行队列执行，
/// 对外返回“已确认片段 + 当前临时片段”的累计字幕。
final class QTSherpaMicrophoneSession: @unchecked Sendable {
    private let qtEngine = AVAudioEngine()
    private let qtQueue = DispatchQueue(label: "qt.sherpa.recognition")
    private let qtStateLock = NSLock()
    private var qtSherpa: QTSherpaEngine?
    private var qtConverter: AVAudioConverter?
    private var qtTargetFormat: AVAudioFormat?
    private var qtSessionID = UUID()
    private var qtRunning = false
    private var qtConfirmed = ""
    private var qtPartial = ""
    private var qtLastEmitted = ""
    private var qtOnUpdate: (@Sendable (String) -> Void)?
    private var qtOnLevel: (@Sendable (CGFloat) -> Void)?
    private var qtOnError: (@Sendable (Error) -> Void)?
    private let qtLogger = Logger(subsystem: "com.acomia.acomous.aconative", category: "sherpa")

    func qtStart(
        qtModelDirectory: URL,
        qtLanguageID: String,
        qtPrefix: String,
        qtOnUpdate: @escaping @Sendable (String) -> Void,
        qtOnLevel: @escaping @Sendable (CGFloat) -> Void,
        qtOnError: @escaping @Sendable (Error) -> Void
    ) throws {
        qtStopInternal()
        let qtSessionID = UUID()
        self.qtSessionID = qtSessionID
        qtConfirmed = qtPrefix
        qtPartial = ""
        qtLastEmitted = qtPrefix
        self.qtOnUpdate = qtOnUpdate
        self.qtOnLevel = qtOnLevel
        self.qtOnError = qtOnError
        qtSherpa = try QTSherpaEngine(qtModelDirectory: qtModelDirectory, qtLanguageID: qtLanguageID)

        let qtAudioSession = AVAudioSession.sharedInstance()
        do {
            try qtAudioSession.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker, .allowBluetoothHFP])
            try qtAudioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            qtSherpa = nil
            throw error
        }

        let qtInput = qtEngine.inputNode
        let qtInputFormat = qtInput.outputFormat(forBus: 0)
        guard let qtTargetFormat = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16_000, channels: 1, interleaved: false),
              let qtConverter = AVAudioConverter(from: qtInputFormat, to: qtTargetFormat) else {
            try? qtAudioSession.setActive(false, options: .notifyOthersOnDeactivation)
            qtSherpa = nil
            throw QTSpeechModelError.qtUnsupportedLanguage
        }
        self.qtTargetFormat = qtTargetFormat
        self.qtConverter = qtConverter
        qtInput.removeTap(onBus: 0)
        qtInput.installTap(onBus: 0, bufferSize: 1_024, format: qtInputFormat) { [weak self] qtBuffer, _ in
            self?.qtHandle(qtBuffer: qtBuffer, qtSessionID: qtSessionID)
        }
        qtEngine.prepare()
        do {
            try qtEngine.start()
        } catch {
            qtInput.removeTap(onBus: 0)
            qtSherpa = nil
            try? qtAudioSession.setActive(false, options: .notifyOthersOnDeactivation)
            throw error
        }
        qtStateLock.lock()
        qtRunning = true
        qtStateLock.unlock()
    }

    /// 停止采集并返回最终累计字幕。调用后会话不可复用。
    func qtStop() -> String {
        qtStopInternal()
        var qtFinal = ""
        qtQueue.sync {
            if let qtUpdates = qtSherpa?.qtFinish() {
                qtApply(qtUpdates, qtEmit: false)
            }
            qtFinal = qtMerge(qtConfirmed, qtPartial)
        }
        qtSherpa = nil
        qtConverter = nil
        qtTargetFormat = nil
        qtOnUpdate = nil
        qtOnLevel = nil
        qtOnError = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        return qtFinal
    }

    func qtCancel() {
        qtStopInternal()
        qtSherpa = nil
        qtConverter = nil
        qtTargetFormat = nil
        qtOnUpdate = nil
        qtOnLevel = nil
        qtOnError = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func qtStopInternal() {
        qtStateLock.lock()
        let qtWasRunning = qtRunning
        qtRunning = false
        qtStateLock.unlock()
        guard qtWasRunning else { return }
        qtEngine.stop()
        qtEngine.inputNode.removeTap(onBus: 0)
    }

    private func qtHandle(qtBuffer: AVAudioPCMBuffer, qtSessionID: UUID) {
        qtStateLock.lock()
        let qtIsCurrent = qtRunning && self.qtSessionID == qtSessionID
        let qtConverter = self.qtConverter
        let qtTargetFormat = self.qtTargetFormat
        qtStateLock.unlock()
        guard qtIsCurrent, let qtConverter, let qtTargetFormat else { return }
        guard let qtSamples = qtConvert(qtBuffer, qtConverter: qtConverter, qtTargetFormat: qtTargetFormat) else { return }
        let qtLevel = qtComputeLevel(from: qtSamples)
        qtQueue.async { [weak self] in
            guard let self else { return }
            self.qtStateLock.lock()
            let qtStillCurrent = self.qtRunning && self.qtSessionID == qtSessionID
            let qtSherpa = self.qtSherpa
            self.qtStateLock.unlock()
            guard qtStillCurrent, let qtSherpa else { return }
            do {
                let qtUpdates = try qtSherpa.qtAccept(qtSamples: qtSamples, qtSampleRate: 16_000)
                self.qtApply(qtUpdates, qtEmit: true)
            } catch {
                let qtError = error
                DispatchQueue.main.async { [weak self] in
                    self?.qtOnError?(qtError)
                }
            }
        }
        let qtLevelHandler = qtOnLevel
        DispatchQueue.main.async {
            qtLevelHandler?(qtLevel)
        }
    }

    private func qtApply(_ qtUpdates: [QTOfflineSpeechUpdate], qtEmit: Bool) {
        guard !qtUpdates.isEmpty else { return }
        for qtUpdate in qtUpdates {
            if qtUpdate.qtIsFinal {
                qtConfirmed = qtMerge(qtConfirmed, qtUpdate.qtText)
                qtPartial = ""
            } else {
                qtPartial = qtUpdate.qtText
            }
        }
        let qtCombined = qtMerge(qtConfirmed, qtPartial)
        guard qtEmit, qtCombined != qtLastEmitted else { return }
        qtLastEmitted = qtCombined
        let qtHandler = qtOnUpdate
        DispatchQueue.main.async {
            qtHandler?(qtCombined)
        }
    }

    private func qtMerge(_ qtPrefix: String, _ qtSuffix: String) -> String {
        let qtLeft = qtPrefix.trimmingCharacters(in: .whitespacesAndNewlines)
        let qtRight = qtSuffix.trimmingCharacters(in: .whitespacesAndNewlines)
        if qtLeft.isEmpty { return qtRight }
        if qtRight.isEmpty { return qtLeft }
        if let qtLast = qtLeft.last, let qtFirst = qtRight.first,
           qtLast.isASCII, qtFirst.isASCII {
            return qtLeft + " " + qtRight
        }
        return qtLeft + qtRight
    }

    private func qtConvert(
        _ qtBuffer: AVAudioPCMBuffer,
        qtConverter: AVAudioConverter,
        qtTargetFormat: AVAudioFormat
    ) -> [Float]? {
        let qtRatio = qtTargetFormat.sampleRate / qtBuffer.format.sampleRate
        let qtCapacity = AVAudioFrameCount(Double(qtBuffer.frameLength) * qtRatio) + 32
        guard qtCapacity > 0,
              let qtOutput = AVAudioPCMBuffer(pcmFormat: qtTargetFormat, frameCapacity: qtCapacity) else {
            return nil
        }
        var qtError: NSError?
        var qtSupplied = false
        let qtStatus = qtConverter.convert(to: qtOutput, error: &qtError) { _, qtOutStatus in
            if qtSupplied {
                qtOutStatus.pointee = .noDataNow
                return nil
            }
            qtSupplied = true
            qtOutStatus.pointee = .haveData
            return qtBuffer
        }
        if qtStatus == .error {
            if let qtError {
                qtLogger.error("[QT] audio convert error: \(qtError.localizedDescription, privacy: .public)")
            }
            return nil
        }
        guard let qtChannel = qtOutput.floatChannelData?[0], qtOutput.frameLength > 0 else { return nil }
        return Array(UnsafeBufferPointer(start: qtChannel, count: Int(qtOutput.frameLength)))
    }

    private func qtComputeLevel(from qtSamples: [Float]) -> CGFloat {
        guard !qtSamples.isEmpty else { return 0.05 }
        var qtSum: Float = 0
        for qtValue in qtSamples { qtSum += qtValue * qtValue }
        let qtRMS = sqrt(qtSum / Float(qtSamples.count))
        return CGFloat(min(1, max(0.05, qtRMS * 12)))
    }
}
