// Architecture: EventDrivenState
// Layer: Infrastructure
import Foundation

enum QTTranslationError: Error, LocalizedError, Equatable {
    case qtNetwork
    case qtParse
    case qtNoResult
    case qtNoLangInformed
    case qtLangNotAvailable
    case qtDownloadError
    case qtTranslationError
    case qtNoTranslation
    case qtLanguageAlreadyAvailable
    case qtNoLanguageIdentified
    case qtNoAPIKey
    case qtRequestResultFailed
    case qtMalformedURL
    case qtSerializationError
    case qtTimeout

    var errorDescription: String? {
        switch self {
        case .qtNetwork: "网络连接失败，请检查网络后重试"
        case .qtParse: "译文解析失败，请稍后重试"
        case .qtNoResult: "没有获取到翻译结果"
        case .qtNoLangInformed: "请选择翻译语言"
        case .qtLangNotAvailable: "当前语言暂不支持翻译"
        case .qtDownloadError: "语言包下载失败"
        case .qtTranslationError: "翻译服务暂时不可用"
        case .qtNoTranslation: "没有可用的译文"
        case .qtLanguageAlreadyAvailable: "该语言包已可用"
        case .qtNoLanguageIdentified: "无法识别源语言，请手动选择"
        case .qtNoAPIKey: "翻译服务凭据缺失"
        case .qtRequestResultFailed: "翻译请求失败"
        case .qtMalformedURL: "翻译请求地址无效"
        case .qtSerializationError: "请求参数处理失败"
        case .qtTimeout: "翻译超时，请稍后重试"
        }
    }
}

struct QTTranslationResponse: Decodable, Sendable {
    struct Payload: Decodable, Sendable {
        let result: String?
    }
    let code: Int
    let data: Payload?
    let msg: String?
}

struct QTTranslationClient: Sendable {
    let qtSession: URLSession

    init(qtSession: URLSession? = nil) {
        if let qtSession {
            self.qtSession = qtSession
        } else {
            let qtConfiguration = URLSessionConfiguration.ephemeral
            qtConfiguration.timeoutIntervalForRequest = QTAppConfig.qtTranslationTimeout
            qtConfiguration.timeoutIntervalForResource = QTAppConfig.qtTranslationTimeout
            self.qtSession = URLSession(configuration: qtConfiguration)
        }
    }

    func qtTranslate(
        qtText: String,
        qtFrom: String,
        qtTo: String,
        qtModel: String
    ) async throws -> String {
        let qtInput = qtText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtInput.isEmpty else { throw QTTranslationError.qtNoTranslation }
        guard !qtTo.isEmpty, qtTo != "auto" else { throw QTTranslationError.qtLangNotAvailable }

        let qtChunks = Self.qtSplit(qtInput)
        var qtResults: [String] = []
        for qtChunk in qtChunks {
            try Task.checkCancellation()
            let qtValue = try await qtRequest(qtChunk, qtFrom: qtFrom, qtTo: qtTo, qtModel: qtModel)
            qtResults.append(qtValue)
        }
        let qtJoined = qtResults.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !qtJoined.isEmpty else { throw QTTranslationError.qtNoResult }
        return qtJoined
    }

    private func qtRequest(
        _ qtWord: String,
        qtFrom: String,
        qtTo: String,
        qtModel: String
    ) async throws -> String {
        let qtGuid = QTKeychain.qtDeviceIdentifier()
        let qtTs = Int(Date().timeIntervalSince1970)
        let qtBundleID = QTAppConfig.qtBundleID
        let qtVersion = QTAppConfig.qtVersion
        let qtLocale = Locale.current.identifier
        let qtSystem = QTAppConfig.qtSystemVersion
        let qtProcessed = qtWord
            .replacingOccurrences(of: "\r", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
        let qtToEncoded = qtTo.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? qtTo
        let qtSignSource = "\(qtGuid)\(qtTs)\(qtToEncoded)\(qtProcessed)\(QTAppConfig.qtTranslationSignKey)"
        let qtSign = QTCrypto.qtMD5(qtSignSource)

        var qtComponents = URLComponents()
        qtComponents.scheme = "http"
        qtComponents.host = QTAppConfig.qtApiHost
        qtComponents.port = QTAppConfig.qtApiPort
        qtComponents.path = "/ai/trans"
        qtComponents.queryItems = [
            URLQueryItem(name: "guid", value: qtGuid),
            URLQueryItem(name: "ts", value: "\(qtTs)"),
            URLQueryItem(name: "bid", value: qtBundleID),
            URLQueryItem(name: "version", value: qtVersion),
            URLQueryItem(name: "from", value: qtFrom),
            URLQueryItem(name: "to", value: qtTo),
            URLQueryItem(name: "word", value: qtWord),
            URLQueryItem(name: "locale", value: qtLocale),
            URLQueryItem(name: "systemVer", value: qtSystem),
            URLQueryItem(name: "device_lang", value: qtFrom),
            URLQueryItem(name: "lang", value: qtTo),
            URLQueryItem(name: "sign", value: qtSign),
            URLQueryItem(name: "model", value: qtModel)
        ]
        guard let qtURL = qtComponents.url else { throw QTTranslationError.qtMalformedURL }
        var qtRequest = URLRequest(url: qtURL)
        qtRequest.httpMethod = "POST"
        qtRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        qtRequest.httpBody = Data(qtWord.utf8)
        qtRequest.timeoutInterval = QTAppConfig.qtTranslationTimeout

        do {
            let (qtData, qtResponse) = try await qtSession.data(for: qtRequest)
            guard let qtHTTP = qtResponse as? HTTPURLResponse else {
                throw QTTranslationError.qtRequestResultFailed
            }
            if qtHTTP.statusCode == 408 || qtHTTP.statusCode == 504 {
                throw QTTranslationError.qtTimeout
            }
            guard (200..<300).contains(qtHTTP.statusCode) else {
                throw QTTranslationError.qtRequestResultFailed
            }
            let qtDecoded: QTTranslationResponse
            do {
                qtDecoded = try JSONDecoder().decode(QTTranslationResponse.self, from: qtData)
            } catch {
                throw QTTranslationError.qtParse
            }
            guard qtDecoded.code == 0 else {
                if qtDecoded.code == 1001 || qtDecoded.code == 1002 {
                    throw QTTranslationError.qtLangNotAvailable
                }
                throw QTTranslationError.qtTranslationError
            }
            guard let qtResult = qtDecoded.data?.result?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !qtResult.isEmpty else {
                throw QTTranslationError.qtNoResult
            }
            return qtResult
        } catch let qtError as QTTranslationError {
            throw qtError
        } catch let qtError as URLError {
            switch qtError.code {
            case .timedOut: throw QTTranslationError.qtTimeout
            case .cancelled: throw QTTranslationError.qtNoResult
            case .notConnectedToInternet, .networkConnectionLost, .cannotConnectToHost,
                 .cannotFindHost, .dnsLookupFailed: throw QTTranslationError.qtNetwork
            default: throw QTTranslationError.qtRequestResultFailed
            }
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw QTTranslationError.qtTranslationError
        }
    }

    static func qtSplit(_ qtText: String) -> [String] {
        guard qtText.count >= QTAppConfig.qtSplitThreshold else { return [qtText] }
        var qtChunks: [String] = []
        var qtCurrent = ""
        let qtSeparators = CharacterSet(charactersIn: "\n。！？.!?;；")
        var qtBuffer = ""
        for qtCharacter in qtText {
            qtBuffer.append(qtCharacter)
            let qtScalar = String(qtCharacter).unicodeScalars.first
            let qtIsSeparator = qtScalar.map { qtSeparators.contains($0) } ?? false
            if qtIsSeparator || qtBuffer.count >= 1200 {
                if qtCurrent.count + qtBuffer.count > 1400, !qtCurrent.isEmpty {
                    qtChunks.append(qtCurrent)
                    qtCurrent = qtBuffer
                } else {
                    qtCurrent += qtBuffer
                }
                qtBuffer = ""
            }
        }
        if !qtBuffer.isEmpty {
            if qtCurrent.count + qtBuffer.count > 1400, !qtCurrent.isEmpty {
                qtChunks.append(qtCurrent)
                qtCurrent = qtBuffer
            } else {
                qtCurrent += qtBuffer
            }
        }
        if !qtCurrent.isEmpty { qtChunks.append(qtCurrent) }
        return qtChunks.isEmpty ? [qtText] : qtChunks
    }
}
