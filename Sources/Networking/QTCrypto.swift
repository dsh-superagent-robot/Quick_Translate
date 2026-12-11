// Architecture: EventDrivenState
// Layer: Infrastructure
import Foundation
import CryptoKit
import CommonCrypto

enum QTCrypto {
    static func qtMD5(_ qtString: String) -> String {
        let qtDigest = Insecure.MD5.hash(data: Data(qtString.utf8))
        return qtDigest.map { String(format: "%02x", $0) }.joined()
    }

    static func qtMD5(_ qtData: Data) -> String {
        let qtDigest = Insecure.MD5.hash(data: qtData)
        return qtDigest.map { String(format: "%02x", $0) }.joined()
    }

    static func qtAES128CBCDecrypt(qtResponse: String) throws -> Data {
        guard qtResponse.count > 16 else { throw QTNetworkError.qtDecryptFailed }
        let qtSplit = qtResponse.index(qtResponse.startIndex, offsetBy: 16)
        let qtKeyString = String(qtResponse[..<qtSplit])
        let qtCipherString = String(qtResponse[qtSplit...])
        let qtKey = Data(qtKeyString.utf8)
        guard qtKey.count == kCCKeySizeAES128,
              let qtCipher = Data(base64Encoded: qtCipherString, options: .ignoreUnknownCharacters),
              qtCipher.count.isMultiple(of: kCCBlockSizeAES128) else {
            throw QTNetworkError.qtDecryptFailed
        }
        return try qtAESDecrypt(qtCipher: qtCipher, qtKey: qtKey, qtKeyLength: kCCKeySizeAES128)
    }

    static func qtDecryptGatewayPayload(_ qtData: Data) throws -> Data {
        if (try? JSONSerialization.jsonObject(with: qtData)) != nil {
            return qtData
        }
        guard let qtText = String(data: qtData, encoding: .utf8) else {
            throw QTNetworkError.qtDecryptFailed
        }
        if let qtPlain = try? qtAES256CBCDecrypt(qtResponse: qtText) {
            return qtPlain
        }
        if let qtPlain = try? qtAES128CBCDecrypt(qtResponse: qtText) {
            return qtPlain
        }
        throw QTNetworkError.qtDecryptFailed
    }

    static func qtAES256CBCDecrypt(qtResponse: String) throws -> Data {
        guard qtResponse.count > 32 else { throw QTNetworkError.qtDecryptFailed }
        let qtSplit = qtResponse.index(qtResponse.startIndex, offsetBy: 32)
        let qtKeyString = String(qtResponse[..<qtSplit])
        let qtCipherString = String(qtResponse[qtSplit...])
        let qtKey = Data(qtKeyString.utf8)
        guard qtKey.count == kCCKeySizeAES256,
              let qtCipher = Data(base64Encoded: qtCipherString),
              qtCipher.count.isMultiple(of: kCCBlockSizeAES128) else {
            throw QTNetworkError.qtDecryptFailed
        }
        return try qtAESDecrypt(qtCipher: qtCipher, qtKey: qtKey, qtKeyLength: kCCKeySizeAES256)
    }

    private static func qtAESDecrypt(qtCipher: Data, qtKey: Data, qtKeyLength: Int) throws -> Data {
        let qtIv = qtKey.prefix(kCCBlockSizeAES128)
        var qtOutput = Data(count: qtCipher.count + kCCBlockSizeAES128)
        let qtCapacity = qtOutput.count
        var qtOutputLength = 0
        let qtStatus = qtOutput.withUnsafeMutableBytes { qtOutputBytes in
            qtCipher.withUnsafeBytes { qtCipherBytes in
                qtKey.withUnsafeBytes { qtKeyBytes in
                    qtIv.withUnsafeBytes { qtIvBytes in
                        CCCrypt(
                            CCOperation(kCCDecrypt),
                            CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(0),
                            qtKeyBytes.baseAddress,
                            qtKey.count,
                            qtIvBytes.baseAddress,
                            qtCipherBytes.baseAddress,
                            qtCipher.count,
                            qtOutputBytes.baseAddress,
                            qtCapacity,
                            &qtOutputLength
                        )
                    }
                }
            }
        }
        guard qtStatus == kCCSuccess else { throw QTNetworkError.qtDecryptFailed }
        let qtPlain = qtOutput.prefix(qtOutputLength)
        guard !qtPlain.isEmpty else { throw QTNetworkError.qtDecryptFailed }
        let qtPadding = Int(qtPlain.last ?? 0)
        guard (1...16).contains(qtPadding), qtPlain.count >= qtPadding else {
            throw QTNetworkError.qtDecryptFailed
        }
        let qtTail = qtPlain.suffix(qtPadding)
        guard qtTail.allSatisfy({ Int($0) == qtPadding }) else {
            throw QTNetworkError.qtDecryptFailed
        }
        return Data(qtPlain.dropLast(qtPadding))
    }
}

enum QTNetworkError: Error, LocalizedError, Equatable {
    case qtBadURL
    case qtBadStatus(Int)
    case qtDecryptFailed
    case qtEmptyResponse
    case qtServer(String)
    case qtCancelled

    var errorDescription: String? {
        switch self {
        case .qtBadURL: "请求地址无效"
        case .qtBadStatus(let qtCode): "服务返回状态码 \(qtCode)"
        case .qtDecryptFailed: "服务响应解析失败"
        case .qtEmptyResponse: "服务返回了空内容"
        case .qtServer(let qtMessage): qtMessage
        case .qtCancelled: "请求已取消"
        }
    }
}
