// Architecture: EventDrivenState
// Layer: Application
import Foundation
import SherpaOnnxC

struct QTOfflineSpeechUpdate: Sendable {
    let qtText: String
    let qtIsFinal: Bool
}

/// sherpa-onnx 纯推理组件：只处理 16 kHz 单声道 Float32 PCM 与流式识别，
/// 不访问麦克风、权限、下载状态或界面。
final class QTSherpaEngine: @unchecked Sendable {
    private var qtRecognizer: OpaquePointer?
    private var qtStream: OpaquePointer?
    private let qtLock = NSLock()
    private var qtLastPartial = ""
    private var qtClosed = false

    init(qtModelDirectory: URL, qtLanguageID: String) throws {
        let qtEncoder = qtModelDirectory.appendingPathComponent("encoder.int8.onnx").path
        let qtDecoder = qtModelDirectory.appendingPathComponent(
            QTSpeechLanguageRoute.qtUsesExtraModel(qtLanguageID) ? "decoder.onnx" : "decoder.int8.onnx"
        ).path
        let qtJoiner = qtModelDirectory.appendingPathComponent("joiner.int8.onnx").path
        let qtTokens = qtModelDirectory.appendingPathComponent("tokens.txt").path
        for qtPath in [qtEncoder, qtDecoder, qtJoiner, qtTokens] {
            guard FileManager.default.fileExists(atPath: qtPath) else {
                throw QTSpeechModelError.qtMissingRequiredFile((qtPath as NSString).lastPathComponent)
            }
        }

        let qtThreadCount = Int32(max(2, min(4, ProcessInfo.processInfo.activeProcessorCount - 2)))
        let qtLanguageOption = QTSpeechLanguageRoute.qtLanguageOption(qtLanguageID)

        let qtCreate: () -> OpaquePointer? = {
            var qtConfig = SherpaOnnxOnlineRecognizerConfig()
            qtConfig.feat_config.sample_rate = 16000
            qtConfig.feat_config.feature_dim = 80
            qtConfig.enable_endpoint = 1
            qtConfig.rule1_min_trailing_silence = 2.4
            qtConfig.rule2_min_trailing_silence = 0.8
            qtConfig.rule3_min_utterance_length = 30
            qtConfig.max_active_paths = 4
            qtConfig.model_config.num_threads = qtThreadCount
            qtConfig.model_config.debug = 0
            qtConfig.blank_penalty = 0

            return qtEncoder.withCString { qtEncoderPointer in
                qtDecoder.withCString { qtDecoderPointer in
                    qtJoiner.withCString { qtJoinerPointer in
                        qtTokens.withCString { qtTokensPointer in
                            "cpu".withCString { qtProviderPointer in
                                "".withCString { qtModelTypePointer in
                                    "greedy_search".withCString { qtDecodingPointer in
                                        qtConfig.model_config.transducer.encoder = qtEncoderPointer
                                        qtConfig.model_config.transducer.decoder = qtDecoderPointer
                                        qtConfig.model_config.transducer.joiner = qtJoinerPointer
                                        qtConfig.model_config.tokens = qtTokensPointer
                                        qtConfig.model_config.provider = qtProviderPointer
                                        qtConfig.model_config.model_type = qtModelTypePointer
                                        qtConfig.decoding_method = qtDecodingPointer
                                        return SherpaOnnxCreateOnlineRecognizer(&qtConfig)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        guard let qtRecognizer = qtCreate() else {
            throw QTSpeechModelError.qtMissingRequiredFile("语音识别模型参数")
        }
        self.qtRecognizer = qtRecognizer
        guard let qtStream = SherpaOnnxCreateOnlineStream(qtRecognizer) else {
            SherpaOnnxDestroyOnlineRecognizer(qtRecognizer)
            self.qtRecognizer = nil
            throw QTSpeechModelError.qtCannotAccessArchive
        }
        self.qtStream = qtStream
        if let qtLanguageOption, !QTSpeechLanguageRoute.qtUsesExtraModel(qtLanguageID) {
            qtLanguageOption.withCString { qtValue in
                "language".withCString { qtKey in
                    SherpaOnnxOnlineStreamSetOption(qtStream, qtKey, qtValue)
                }
            }
        }
    }

    func qtAccept(qtSamples: [Float], qtSampleRate: Int) throws -> [QTOfflineSpeechUpdate] {
        qtLock.lock()
        defer { qtLock.unlock() }
        guard let qtRecognizer, let qtStream, !qtClosed else { return [] }
        qtSamples.withUnsafeBufferPointer { qtBuffer in
            guard let qtPointer = qtBuffer.baseAddress else { return }
            SherpaOnnxOnlineStreamAcceptWaveform(qtStream, Int32(qtSampleRate), qtPointer, Int32(qtBuffer.count))
        }
        while SherpaOnnxIsOnlineStreamReady(qtRecognizer, qtStream) != 0 {
            SherpaOnnxDecodeOnlineStream(qtRecognizer, qtStream)
        }
        guard let qtResult = SherpaOnnxGetOnlineStreamResult(qtRecognizer, qtStream) else { return [] }
        let qtText = QTSpeechLanguageRoute.qtNormalize(String(cString: qtResult.pointee.text))
        SherpaOnnxDestroyOnlineRecognizerResult(qtResult)
        guard !qtText.isEmpty else { return [] }

        let qtIsEndpoint = SherpaOnnxOnlineStreamIsEndpoint(qtRecognizer, qtStream) != 0
        if qtIsEndpoint {
            qtLastPartial = ""
            SherpaOnnxOnlineStreamReset(qtRecognizer, qtStream)
            return [QTOfflineSpeechUpdate(qtText: qtText, qtIsFinal: true)]
        }
        guard qtText != qtLastPartial else { return [] }
        qtLastPartial = qtText
        return [QTOfflineSpeechUpdate(qtText: qtText, qtIsFinal: false)]
    }

    func qtFinish() -> [QTOfflineSpeechUpdate] {
        qtLock.lock()
        defer { qtLock.unlock() }
        guard let qtRecognizer, let qtStream, !qtClosed else { return [] }
        qtClosed = true
        let qtPadding = [Float](repeating: 0, count: 4_800)
        qtPadding.withUnsafeBufferPointer { qtBuffer in
            if let qtPointer = qtBuffer.baseAddress {
                SherpaOnnxOnlineStreamAcceptWaveform(qtStream, 16_000, qtPointer, Int32(qtBuffer.count))
            }
        }
        SherpaOnnxOnlineStreamInputFinished(qtStream)
        while SherpaOnnxIsOnlineStreamReady(qtRecognizer, qtStream) != 0 {
            SherpaOnnxDecodeOnlineStream(qtRecognizer, qtStream)
        }
        guard let qtResult = SherpaOnnxGetOnlineStreamResult(qtRecognizer, qtStream) else { return [] }
        let qtText = QTSpeechLanguageRoute.qtNormalize(String(cString: qtResult.pointee.text))
        SherpaOnnxDestroyOnlineRecognizerResult(qtResult)
        SherpaOnnxOnlineStreamReset(qtRecognizer, qtStream)
        guard !qtText.isEmpty else { return [] }
        return [QTOfflineSpeechUpdate(qtText: qtText, qtIsFinal: true)]
    }

    deinit {
        if let qtStream {
            SherpaOnnxDestroyOnlineStream(qtStream)
        }
        if let qtRecognizer {
            SherpaOnnxDestroyOnlineRecognizer(qtRecognizer)
        }
    }
}
