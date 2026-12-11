// Architecture: EventDrivenState
// Layer: Domain
import Foundation

struct QTSnapshot: Codable, Equatable, Sendable {
    var qtRevision: Int
    var qtRecords: [QTTranslationRecord]
    var qtEvents: [QTDomainEvent]

    private enum CodingKeys: String, CodingKey {
        case qtRevision = "revision"
        case qtRecords = "records"
        case qtEvents = "events"
    }

    init(qtRevision: Int = 0, qtRecords: [QTTranslationRecord] = [], qtEvents: [QTDomainEvent] = []) {
        self.qtRevision = qtRevision
        self.qtRecords = qtRecords
        self.qtEvents = qtEvents
    }

    var qtFavorites: [QTTranslationRecord] {
        qtRecords.filter(\.isFavorite)
    }

    var qtVisibleRecords: [QTTranslationRecord] {
        qtRecords.sorted { $0.updatedAt > $1.updatedAt }
    }
}

enum QTAppError: Error, LocalizedError, Equatable {
    case qtEmptyText
    case qtDuplicateID
    case qtNotFound
    case qtConflict
    case qtCorruptData
    case qtBusy
    case qtNetwork
    case qtTimeout
    case qtLanguageNotAvailable
    case qtEmptyTranslation
    case qtInputTooShort
    case qtQuotaExceeded
    case qtPermissionDenied
    case qtUnsupported

    var errorDescription: String? {
        switch self {
        case .qtEmptyText: "请先输入要翻译的内容"
        case .qtDuplicateID: "数据标识重复"
        case .qtNotFound: "记录已不存在"
        case .qtConflict: "数据已更新，请刷新后重试"
        case .qtCorruptData: "无法读取保存的数据"
        case .qtBusy: "操作进行中，请稍后重试"
        case .qtNetwork: "网络不可用，请检查连接后重试"
        case .qtTimeout: "请求超时，请稍后重试"
        case .qtLanguageNotAvailable: "当前语言暂不支持翻译"
        case .qtEmptyTranslation: "没有获得译文，请调整内容后重试"
        case .qtInputTooShort: "至少需要 2 个词才能进行改写"
        case .qtQuotaExceeded: "今日免费额度已用完"
        case .qtPermissionDenied: "权限未开启，请前往系统设置授权"
        case .qtUnsupported: "当前设备或系统版本不支持该功能"
        }
    }
}
