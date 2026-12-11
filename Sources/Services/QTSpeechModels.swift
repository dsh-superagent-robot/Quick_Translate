// Architecture: EventDrivenState
// Layer: Application
import Foundation
import CryptoKit
import AppleArchive
import System
import os

struct QTSpeechModelSpec: Sendable {
    let qtArchiveName: String
    let qtURL: URL
    let qtByteSize: Int64
    let qtSHA256: String
    let qtDirectoryName: String
    let qtFiles: [String: String]

    static let qtMultilingual = QTSpeechModelSpec(
        qtArchiveName: "nemotron-model.tar.bz2",
        qtURL: URL(string: "http://bucket-jdx-large-cn.bubr.net/offline-speech-recognition/nemotron.tar.bz2")!,
        qtByteSize: 473_593_603,
        qtSHA256: "1b66ca9033683f581f0ec1773d94db4354a16b85cc53b350a09eb9d08e473008",
        qtDirectoryName: "multilingual",
        qtFiles: [
            "encoder.int8.onnx": "encoder.int8.onnx",
            "decoder.int8.onnx": "decoder.int8.onnx",
            "joiner.int8.onnx": "joiner.int8.onnx",
            "tokens.txt": "tokens.txt"
        ]
    )

    static let qtThaiIndonesian = QTSpeechModelSpec(
        qtArchiveName: "thai-indonesian-model.tar.bz2",
        qtURL: URL(string: "http://bucket-jdx-large-cn.bubr.net/offline-speech-recognition/zipformer.tar.bz2")!,
        qtByteSize: 258_251_808,
        qtSHA256: "98ce6209b55235fa847fccfb5ea0c44be520978477f39b76817d57a75ce3dffa",
        qtDirectoryName: "thai-indonesian",
        qtFiles: [
            "encoder-epoch-75-avg-11-chunk-16-left-128.int8.onnx": "encoder.int8.onnx",
            "decoder-epoch-75-avg-11-chunk-16-left-128.onnx": "decoder.onnx",
            "joiner-epoch-75-avg-11-chunk-16-left-128.int8.onnx": "joiner.int8.onnx",
            "tokens.txt": "tokens.txt"
        ]
    )

    static let qtAll: [QTSpeechModelSpec] = [.qtMultilingual, .qtThaiIndonesian]
    static let qtTotalBytes: Int64 = qtAll.reduce(0) { $0 + $1.qtByteSize }
}

enum QTSpeechLanguageRoute {
    static let qtGeneralLanguages: Set<String> = [
        "ar", "bg", "cs", "da", "de", "en", "es", "et", "fi", "fr", "hi", "hr",
        "hu", "it", "ja", "ko", "nl", "no", "pl", "pt", "ro", "ru", "sk", "sv",
        "tr", "uk", "vi", "zh"
    ]

    static func qtBaseCode(_ qtLocaleIdentifier: String) -> String {
        let qtLowered = qtLocaleIdentifier.lowercased().replacingOccurrences(of: "_", with: "-")
        return String(qtLowered.split(separator: "-").first ?? Substring(qtLowered))
    }

    static func qtIsSupported(_ qtLanguageID: String) -> Bool {
        let qtBase = qtBaseCode(qtLanguageID)
        return qtGeneralLanguages.contains(qtBase) || qtBase == "th" || qtBase == "id"
    }

    static func qtUsesExtraModel(_ qtLanguageID: String) -> Bool {
        let qtBase = qtBaseCode(qtLanguageID)
        return qtBase == "th" || qtBase == "id"
    }

    static func qtLanguageOption(_ qtLanguageID: String) -> String? {
        let qtBase = qtBaseCode(qtLanguageID)
        guard qtGeneralLanguages.contains(qtBase) else { return nil }
        return qtBase == "no" ? "nb" : qtBase
    }

    static func qtNormalize(_ qtText: String) -> String {
        var qtValue = qtText
        for qtTag in ["<ZH>", "<EN>", "<VI>", "<RU>", "<JA>", "<AR>", "<TH>", "<ID>"] {
            qtValue = qtValue.replacingOccurrences(of: qtTag, with: "")
        }
        return qtValue.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

enum QTSpeechModelError: Error, LocalizedError {
    case qtCannotAccessArchive
    case qtTruncatedArchive
    case qtInvalidTarHeader
    case qtInvalidEntrySize
    case qtMissingRequiredFile(String)
    case qtChecksumMismatch
    case qtSizeMismatch
    case qtHTTPStatus(Int)
    case qtChunkMismatch
    case qtUnsupportedLanguage

    var errorDescription: String? {
        switch self {
        case .qtCannotAccessArchive: "无法读取语音模型文件"
        case .qtTruncatedArchive: "语音模型文件不完整"
        case .qtInvalidTarHeader: "语音模型归档格式异常"
        case .qtInvalidEntrySize: "语音模型归档条目异常"
        case .qtMissingRequiredFile(let qtName): "语音模型缺少必要文件：\(qtName)"
        case .qtChecksumMismatch: "语音模型完整性校验失败"
        case .qtSizeMismatch: "语音模型大小校验失败"
        case .qtHTTPStatus(let qtCode): "语音模型下载失败（HTTP \(qtCode)）"
        case .qtChunkMismatch: "语音模型下载数据不完整"
        case .qtUnsupportedLanguage: "当前语言暂不支持语音识别"
        }
    }
}

struct QTTarBzip2Extractor {
    private struct QTEntryHeader {
        let qtPath: String
        let qtSize: Int
        let qtType: Character
    }

    static func qtExtract(
        qtArchiveURL: URL,
        qtModelSpec: QTSpeechModelSpec,
        qtDestination: URL,
        qtCancelled: @escaping @Sendable () -> Bool
    ) throws {
        let qtFileManager = FileManager.default
        try qtFileManager.createDirectory(at: qtDestination.deletingLastPathComponent(), withIntermediateDirectories: true)
        let qtInstalling = qtDestination.deletingLastPathComponent()
            .appendingPathComponent("installing-\(UUID().uuidString)", isDirectory: true)
        try? qtFileManager.removeItem(at: qtInstalling)
        try qtFileManager.createDirectory(at: qtInstalling, withIntermediateDirectories: true)
        defer { try? qtFileManager.removeItem(at: qtInstalling) }

        guard let qtStream = ArchiveByteStream.fileStream(
            path: FilePath(qtArchiveURL.path),
            mode: .readOnly,
            options: [],
            permissions: FilePermissions(rawValue: 0o644)
        ) else {
            throw QTSpeechModelError.qtCannotAccessArchive
        }
        defer { try? qtStream.close() }
        guard let qtDecompressed = ArchiveByteStream.decompressionStream(readingFrom: qtStream) else {
            throw QTSpeechModelError.qtCannotAccessArchive
        }
        defer { try? qtDecompressed.close() }

        var qtWritten: Set<String> = []
        var qtPendingLongName: String?
        var qtPendingPAXPath: String?

        while true {
            if qtCancelled() { throw CancellationError() }
            guard let qtBlock = try qtReadExactly(qtDecompressed, qtCount: 512) else {
                throw QTSpeechModelError.qtTruncatedArchive
            }
            if qtBlock.allSatisfy({ $0 == 0 }) { break }
            guard let qtHeader = qtParseHeader(qtBlock) else {
                throw QTSpeechModelError.qtInvalidTarHeader
            }
            var qtPath = qtHeader.qtPath
            if let qtLongName = qtPendingLongName {
                qtPath = qtLongName
                qtPendingLongName = nil
            }
            if let qtPAXPath = qtPendingPAXPath {
                qtPath = qtPAXPath
                qtPendingPAXPath = nil
            }

            if qtHeader.qtType == "L" || qtHeader.qtType == "x" || qtHeader.qtType == "g" {
                let qtData: [UInt8]
                if qtHeader.qtSize > 0 {
                    qtData = try qtReadExactly(qtDecompressed, qtCount: qtHeader.qtSize) ?? []
                } else {
                    qtData = []
                }
                try qtSkipPadding(qtDecompressed, qtSize: qtHeader.qtSize)
                let qtString = qtData.map { String(UnicodeScalar($0)) }.joined()
                if qtHeader.qtType == "L" {
                    qtPendingLongName = qtString.trimmingCharacters(in: CharacterSet(charactersIn: "\0"))
                } else if qtHeader.qtType == "x", let qtPathValue = qtPAXPath(qtString) {
                    qtPendingPAXPath = qtPathValue
                }
                continue
            }

            let qtBaseName = (qtPath as NSString).lastPathComponent
            let qtDestinationName = qtModelSpec.qtFiles[qtBaseName]
            if qtHeader.qtType == "0" || qtHeader.qtType == "\0" {
                if let qtDestinationName, !qtWritten.contains(qtDestinationName) {
                    let qtFileURL = qtInstalling.appendingPathComponent(qtDestinationName)
                    qtFileManager.createFile(atPath: qtFileURL.path, contents: nil)
                    let qtHandle = try FileHandle(forWritingTo: qtFileURL)
                    defer { try? qtHandle.close() }
                    var qtRemaining = qtHeader.qtSize
                    while qtRemaining > 0 {
                        if qtCancelled() { throw CancellationError() }
                        let qtChunk = min(1_048_576, qtRemaining)
                        guard let qtData = try qtReadExactly(qtDecompressed, qtCount: qtChunk) else {
                            throw QTSpeechModelError.qtTruncatedArchive
                        }
                        try qtHandle.write(contentsOf: Data(qtData))
                        qtRemaining -= qtChunk
                    }
                    qtWritten.insert(qtDestinationName)
                } else {
                    try qtSkip(qtDecompressed, qtCount: qtHeader.qtSize, qtCancelled: qtCancelled)
                }
                try qtSkipPadding(qtDecompressed, qtSize: qtHeader.qtSize)
            } else {
                try qtSkip(qtDecompressed, qtCount: qtHeader.qtSize, qtCancelled: qtCancelled)
                try qtSkipPadding(qtDecompressed, qtSize: qtHeader.qtSize)
            }
        }

        for qtRequired in qtModelSpec.qtFiles.values {
            let qtPath = qtInstalling.appendingPathComponent(qtRequired).path
            let qtAttributes = try qtFileManager.attributesOfItem(atPath: qtPath)
            let qtSize = (qtAttributes[.size] as? NSNumber)?.int64Value ?? 0
            guard qtSize > 0 else {
                throw QTSpeechModelError.qtMissingRequiredFile(qtRequired)
            }
        }

        try? qtFileManager.removeItem(at: qtDestination)
        try qtFileManager.moveItem(at: qtInstalling, to: qtDestination)
    }

    private static func qtParseHeader(_ qtBlock: [UInt8]) -> QTEntryHeader? {
        let qtName = qtCString(qtBlock, qtRange: 0..<100)
        let qtPrefix = qtCString(qtBlock, qtRange: 345..<500)
        let qtSizeText = qtCString(qtBlock, qtRange: 124..<136)
            .trimmingCharacters(in: CharacterSet(charactersIn: " \0"))
        guard let qtSize = Int(qtSizeText, radix: 8), qtSize >= 0 else { return nil }
        let qtTypeByte = qtBlock[156]
        let qtType: Character = qtTypeByte == 0 ? "\0" : Character(UnicodeScalar(qtTypeByte))
        let qtPath = qtPrefix.isEmpty ? qtName : "\(qtPrefix)/\(qtName)"
        guard !qtPath.isEmpty else { return nil }
        return QTEntryHeader(qtPath: qtPath, qtSize: qtSize, qtType: qtType)
    }

    private static func qtCString(_ qtBytes: [UInt8], qtRange: Range<Int>) -> String {
        let qtSlice = qtBytes[qtRange]
        let qtEnd = qtSlice.firstIndex(of: 0) ?? qtSlice.endIndex
        return String(decoding: qtSlice[..<qtEnd], as: UTF8.self)
    }

    private static func qtPAXPath(_ qtText: String) -> String? {
        for qtLine in qtText.split(separator: "\n") {
            guard let qtSpace = qtLine.firstIndex(of: " ") else { continue }
            let qtKey = qtLine[qtLine.startIndex..<qtSpace]
            if qtKey == "path" {
                return String(qtLine[qtLine.index(after: qtSpace)...])
            }
        }
        return nil
    }

    private static func qtReadExactly(_ qtStream: ArchiveByteStream, qtCount: Int) throws -> [UInt8]? {
        guard qtCount > 0 else { return [] }
        var qtData = [UInt8](repeating: 0, count: qtCount)
        var qtOffset = 0
        while qtOffset < qtCount {
            let qtRead = try qtData.withUnsafeMutableBytes { qtBuffer in
                try qtStream.read(into: UnsafeMutableRawBufferPointer(rebasing: qtBuffer[qtOffset...]))
            }
            if qtRead <= 0 { return nil }
            qtOffset += qtRead
        }
        return qtData
    }

    private static func qtSkipPadding(_ qtStream: ArchiveByteStream, qtSize: Int) throws {
        let qtPadding = (512 - (qtSize % 512)) % 512
        guard qtPadding > 0 else { return }
        _ = try qtReadExactly(qtStream, qtCount: qtPadding)
    }

    private static func qtSkip(
        _ qtStream: ArchiveByteStream,
        qtCount: Int,
        qtCancelled: @escaping @Sendable () -> Bool
    ) throws {
        var qtRemaining = qtCount
        while qtRemaining > 0 {
            if qtCancelled() { throw CancellationError() }
            let qtChunk = min(1_048_576, qtRemaining)
            guard try qtReadExactly(qtStream, qtCount: qtChunk) != nil else {
                throw QTSpeechModelError.qtTruncatedArchive
            }
            qtRemaining -= qtChunk
        }
    }
}

enum QTSpeechModelInstaller {
    static func qtSHA256(of qtURL: URL) throws -> String {
        let qtHandle = try FileHandle(forReadingFrom: qtURL)
        defer { try? qtHandle.close() }
        var qtHasher = SHA256()
        while true {
            let qtData = try qtHandle.read(upToCount: 1_048_576) ?? Data()
            if qtData.isEmpty { break }
            qtHasher.update(data: qtData)
        }
        return qtHasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}
