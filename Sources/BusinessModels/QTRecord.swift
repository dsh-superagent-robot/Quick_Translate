// Architecture: EventDrivenState
// Layer: Domain
import Foundation

enum QTBatchSource: String, Codable, Equatable, Sendable, CaseIterable {
    case text
    case camera
    case photoLibrary
    case voice
    case conversation

    var qtTitle: String {
        switch self {
        case .text: "文本翻译"
        case .camera: "拍照翻译"
        case .photoLibrary: "图片翻译"
        case .voice: "语音翻译"
        case .conversation: "对话翻译"
        }
    }
}

struct QTTranslationRecord: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    var sourceText: String
    var targetText: String
    var sourceLanguageCode: String
    var targetLanguageCode: String
    var transliteration: String
    var meaning: String
    var isFavorite: Bool
    var source: QTBatchSource
    var createdAt: Date
    var updatedAt: Date

    init(
        id: UUID = UUID(),
        sourceText: String,
        targetText: String,
        sourceLanguageCode: String,
        targetLanguageCode: String,
        transliteration: String = "",
        meaning: String = "",
        isFavorite: Bool = false,
        source: QTBatchSource,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.sourceText = sourceText
        self.targetText = targetText
        self.sourceLanguageCode = sourceLanguageCode
        self.targetLanguageCode = targetLanguageCode
        self.transliteration = transliteration
        self.meaning = meaning
        self.isFavorite = isFavorite
        self.source = source
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var qtLanguagePairTitle: String {
        let source = QTLanguage.qtLanguage(for: sourceLanguageCode)?.qtChineseName ?? "自动检测"
        let target = QTLanguage.qtLanguage(for: targetLanguageCode)?.qtChineseName ?? targetLanguageCode
        return "\(source) → \(target)"
    }
}

enum QTChange: Codable, Equatable, Sendable {
    case qtSave(QTTranslationRecord)
    case qtDelete(UUID)
    case qtSetFavorite(UUID, Bool)
    case qtClearHistory
    case qtClearFavorites

    private enum CodingKeys: String, CodingKey {
        case qtSave = "save"
        case qtDelete = "delete"
        case qtSetFavorite = "setFavorite"
        case qtClearHistory = "clearHistory"
        case qtClearFavorites = "clearFavorites"
    }

    private enum FavoriteKeys: String, CodingKey {
        case id
        case value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let value = try container.decodeIfPresent(QTTranslationRecord.self, forKey: .qtSave) {
            self = .qtSave(value)
        } else if let value = try container.decodeIfPresent(UUID.self, forKey: .qtDelete) {
            self = .qtDelete(value)
        } else if try container.contains(.qtSetFavorite) {
            let nested = try container.nestedContainer(keyedBy: FavoriteKeys.self, forKey: .qtSetFavorite)
            self = .qtSetFavorite(
                try nested.decode(UUID.self, forKey: .id),
                try nested.decode(Bool.self, forKey: .value)
            )
        } else if try container.contains(.qtClearHistory) {
            self = .qtClearHistory
        } else if try container.contains(.qtClearFavorites) {
            self = .qtClearFavorites
        } else {
            throw QTAppError.qtCorruptData
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .qtSave(let record):
            try container.encode(record, forKey: .qtSave)
        case .qtDelete(let id):
            try container.encode(id, forKey: .qtDelete)
        case .qtSetFavorite(let id, let value):
            var nested = container.nestedContainer(keyedBy: FavoriteKeys.self, forKey: .qtSetFavorite)
            try nested.encode(id, forKey: .id)
            try nested.encode(value, forKey: .value)
        case .qtClearHistory:
            try container.encode(true, forKey: .qtClearHistory)
        case .qtClearFavorites:
            try container.encode(true, forKey: .qtClearFavorites)
        }
    }
}
