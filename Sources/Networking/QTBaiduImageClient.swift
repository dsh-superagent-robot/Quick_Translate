// Architecture: EventDrivenState
// Layer: Infrastructure
import Foundation
import UIKit

struct QTBaiduCredentials: Sendable {
    let qtAppID: String
    let qtSecretKey: String
    let qtAccessToken: String
}

struct QTImageTranslationResult: Sendable {
    let qtSourceText: String
    let qtTargetText: String
    let qtDetectedCode: String
    let qtPasteImageData: Data?
}

enum QTImageTranslationError: Error, LocalizedError, Equatable {
    case qtInvalidImage
    case qtImageTooLarge
    case qtImageDimensions
    case qtNetwork
    case qtCredentials
    case qtServer(String)
    case qtNoResult
    case qtTimeout
    case qtUnsupportedLanguage

    var errorDescription: String? {
        switch self {
        case .qtInvalidImage: "图片格式不支持，请选择 JPG 或 PNG 图片"
        case .qtImageTooLarge: "图片超过 4MB，请压缩后重试"
        case .qtImageDimensions: "图片尺寸不符合要求，请更换图片"
        case .qtNetwork: "网络不可用，请检查连接后重试"
        case .qtCredentials: "图片翻译服务凭据获取失败"
        case .qtServer(let qtMessage): qtMessage
        case .qtNoResult: "没有识别到可翻译的文字"
        case .qtTimeout: "图片翻译超时，请重试"
        case .qtUnsupportedLanguage: "该语言暂不支持图片翻译"
        }
    }
}

struct QTBaiduImageClient: Sendable {
    let qtSession: URLSession

    init(qtSession: URLSession? = nil) {
        let qtConfiguration = URLSessionConfiguration.ephemeral
        qtConfiguration.timeoutIntervalForRequest = 60
        qtConfiguration.timeoutIntervalForResource = 90
        self.qtSession = qtSession ?? URLSession(configuration: qtConfiguration)
    }

    static func qtBaiduCode(for qtLanguage: QTLanguage) -> String? {
        switch qtLanguage.qtId {
        case "zh": "zh"
        case "zh-Hant": "cht"
        case "en": "en"
        case "ja": "jp"
        case "ko": "kor"
        case "ms": "may"
        case "th": "th"
        case "ar": "ara"
        case "vi": "vie"
        case "hi": "hi"
        case "pt": "pt"
        case "fr": "fra"
        case "de": "de"
        case "it": "it"
        case "es": "spa"
        case "ru": "ru"
        case "nl": "nl"
        case "da": "dan"
        case "sv": "swe"
        case "id": "id"
        case "pl": "pl"
        case "ro": "rom"
        case "tr": "tr"
        case "el": "el"
        case "hu": "hu"
        default: nil
        }
    }

    func qtTranslateImage(_ qtImage: UIImage, qtTarget: QTLanguage) async throws -> QTImageTranslationResult {
        guard let qtCode = Self.qtBaiduCode(for: qtTarget) else {
            throw QTImageTranslationError.qtUnsupportedLanguage
        }
        guard let qtPrepared = Self.qtPrepareImage(qtImage) else {
            throw QTImageTranslationError.qtImageDimensions
        }
        let qtImageData = qtPrepared.qtData
        guard qtImageData.count <= 4 * 1024 * 1024 else {
            throw QTImageTranslationError.qtImageTooLarge
        }
        let qtCredentials = try await qtFetchCredentials()
        let qtImageMD5 = QTCrypto.qtMD5(qtImageData)
        let qtSalt = String(Int.random(in: 1_000_000_000...9_999_999_999))
        let qtSignSource = qtCredentials.qtAppID + qtImageMD5 + qtSalt + "APICUID" + "mac" + qtCredentials.qtSecretKey
        let qtSign = QTCrypto.qtMD5(qtSignSource)

        var qtComponents = URLComponents(string: "https://fanyi-api.baidu.com/api/trans/sdk/picture")
        qtComponents?.queryItems = [
            URLQueryItem(name: "from", value: "auto"),
            URLQueryItem(name: "to", value: qtCode),
            URLQueryItem(name: "appid", value: qtCredentials.qtAppID),
            URLQueryItem(name: "salt", value: qtSalt),
            URLQueryItem(name: "cuid", value: "APICUID"),
            URLQueryItem(name: "mac", value: "mac"),
            URLQueryItem(name: "version", value: "3"),
            URLQueryItem(name: "sign", value: qtSign),
            URLQueryItem(name: "paste", value: "1"),
            URLQueryItem(name: "needIntervene", value: "0")
        ]
        guard let qtURL = qtComponents?.url else { throw QTImageTranslationError.qtNetwork }
        let qtBoundary = "Boundary-\(UUID().uuidString)"
        var qtRequest = URLRequest(url: qtURL)
        qtRequest.httpMethod = "POST"
        qtRequest.setValue("multipart/form-data; boundary=\(qtBoundary)", forHTTPHeaderField: "Content-Type")
        qtRequest.setValue("apiKey", forHTTPHeaderField: "X-Api-Key")
        var qtBody = Data()
        qtBody.append(Data("--\(qtBoundary)\r\n".utf8))
        qtBody.append(Data("Content-Disposition: form-data; name=\"image\"; filename=\"image.jpg\"\r\n".utf8))
        qtBody.append(Data("Content-Type: image/jpeg\r\n\r\n".utf8))
        qtBody.append(qtImageData)
        qtBody.append(Data("\r\n--\(qtBoundary)--\r\n".utf8))
        qtRequest.httpBody = qtBody
        qtRequest.timeoutInterval = 60

        do {
            let (qtResponseData, qtResponse) = try await qtSession.data(for: qtRequest)
            guard let qtHTTP = qtResponse as? HTTPURLResponse,
                  (200..<300).contains(qtHTTP.statusCode) else {
                throw QTImageTranslationError.qtNetwork
            }
            guard let qtJSON = try JSONSerialization.jsonObject(with: qtResponseData) as? [String: Any],
                  let qtErrorCode = qtJSON["error_code"] as? String else {
                throw QTImageTranslationError.qtServer("图片翻译响应解析失败")
            }
            guard qtErrorCode == "0" else {
                let qtMessage = (qtJSON["error_msg"] as? String) ?? "图片翻译失败"
                throw QTImageTranslationError.qtServer(Self.qtMessage(for: qtErrorCode, qtFallback: qtMessage))
            }
            guard let qtPayload = qtJSON["data"] as? [String: Any],
                  let qtSource = qtPayload["sumSrc"] as? String,
                  let qtTarget = qtPayload["sumDst"] as? String,
                  !qtTarget.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw QTImageTranslationError.qtNoResult
            }
            let qtPaste = (qtPayload["pasteImg"] as? String).flatMap { Data(base64Encoded: $0) }
            return QTImageTranslationResult(
                qtSourceText: qtSource,
                qtTargetText: qtTarget,
                qtDetectedCode: (qtPayload["from"] as? String) ?? "auto",
                qtPasteImageData: qtPaste
            )
        } catch let qtError as QTImageTranslationError {
            throw qtError
        } catch let qtError as URLError {
            if qtError.code == .timedOut { throw QTImageTranslationError.qtTimeout }
            throw QTImageTranslationError.qtNetwork
        } catch {
            throw QTImageTranslationError.qtServer("图片翻译失败，请稍后重试")
        }
    }

    private func qtFetchCredentials() async throws -> QTBaiduCredentials {
        let qtGuid = UUID().uuidString
        let qtTs = String(Int(Date().timeIntervalSince1970))
        let qtSign = QTCrypto.qtMD5(qtGuid + qtTs)
        var qtComponents = URLComponents()
        qtComponents.scheme = "http"
        qtComponents.host = QTAppConfig.qtApiHost
        qtComponents.port = QTAppConfig.qtApiPort
        qtComponents.path = "/baidu/security/token"
        guard let qtURL = qtComponents.url else { throw QTImageTranslationError.qtNetwork }
        var qtRequest = URLRequest(url: qtURL)
        qtRequest.httpMethod = "POST"
        qtRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        qtRequest.httpBody = try JSONSerialization.data(withJSONObject: [
            "guid": qtGuid, "ts": qtTs, "sign": qtSign
        ])
        qtRequest.timeoutInterval = 20
        let (qtData, qtResponse) = try await qtSession.data(for: qtRequest)
        guard let qtHTTP = qtResponse as? HTTPURLResponse,
              (200..<300).contains(qtHTTP.statusCode) else {
            throw QTImageTranslationError.qtCredentials
        }
        let qtPlain = try QTCrypto.qtDecryptGatewayPayload(qtData)
        guard let qtJSON = try JSONSerialization.jsonObject(with: qtPlain) as? [String: Any],
              let qtCode = qtJSON["code"] as? Int, qtCode == 0,
              let qtPayload = qtJSON["data"] as? [String: Any],
              let qtAppID = qtPayload["baidu_translate_appid"] as? String,
              let qtSecret = qtPayload["baidu_translate_secret_key"] as? String,
              let qtToken = qtPayload["baidu_translate_access_token"] as? String else {
            throw QTImageTranslationError.qtCredentials
        }
        return QTBaiduCredentials(qtAppID: qtAppID, qtSecretKey: qtSecret, qtAccessToken: qtToken)
    }

    private static func qtMessage(for qtCode: String, qtFallback: String) -> String {
        switch qtCode {
        case "52001", "52002": "服务 temporarily 不可用，请稍后重试"
        case "52003", "54001", "54004": "图片翻译服务暂不可用，请稍后重试"
        case "54003", "54005": "请求过于频繁，请稍后重试"
        case "58001": "该语言方向不支持"
        case "69001", "69006", "69007": "图片不符合要求，请更换图片"
        case "69002": "图片识别超时，请重试"
        case "69003", "69004": "没有识别到可翻译的文字"
        case "69005": "图片超过 4MB，请压缩后重试"
        default: qtFallback
        }
    }

    struct QTPreparedImage {
        let qtData: Data
    }

    static func qtPrepareImage(_ qtImage: UIImage) -> QTPreparedImage? {
        var qtCGImage = qtImage.cgImage
        if qtCGImage == nil {
            guard let qtData = qtImage.jpegData(compressionQuality: 0.9),
                  let qtSource = UIImage(data: qtData)?.cgImage else { return nil }
            qtCGImage = qtSource
        }
        guard let qtCGImage else { return nil }
        let qtWidth = CGFloat(qtCGImage.width)
        let qtHeight = CGFloat(qtCGImage.height)
        guard qtWidth >= 30, qtHeight >= 30 else { return nil }
        let qtRatio = max(qtWidth, qtHeight) / min(qtWidth, qtHeight)
        guard qtRatio <= 3 else { return nil }
        var qtResult = qtImage
        let qtMaxSide = max(qtWidth, qtHeight)
        if qtMaxSide > 1600 {
            let qtScale = 1600 / qtMaxSide
            let qtSize = CGSize(width: qtWidth * qtScale, height: qtHeight * qtScale)
            let qtRenderer = UIGraphicsImageRenderer(size: qtSize)
            qtResult = qtRenderer.image { _ in
                qtImage.draw(in: CGRect(origin: .zero, size: qtSize))
            }
        }
        guard var qtData = qtResult.jpegData(compressionQuality: 0.8) else { return nil }
        var qtQuality = 0.8
        while qtData.count > 3_800_000, qtQuality > 0.2 {
            qtQuality -= 0.1
            if let qtSmaller = qtResult.jpegData(compressionQuality: qtQuality) {
                qtData = qtSmaller
            } else {
                break
            }
        }
        guard let qtFinal = UIImage(data: qtData), let qtFinalCG = qtFinal.cgImage else { return nil }
        guard min(qtFinalCG.width, qtFinalCG.height) >= 30,
              max(qtFinalCG.width, qtFinalCG.height) <= 4096 else { return nil }
        return QTPreparedImage(qtData: qtData)
    }
}
